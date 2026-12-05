import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'l10n/l10n.dart';
import 'models/cycle_models.dart';
import 'screens/lock_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'services/cycle_service.dart';
import 'services/hive_key_store.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'theme/design_tokens.dart';
import 'widgets/app_lock_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _startApp();
}

Future<void> _startApp() async {
  HiveUnlockMode unlockMode = HiveUnlockMode.device;
  try {
    unlockMode = await HiveKeyStore.instance.resolveUnlockMode();
  } catch (e) {
    debugPrint('读取 Hive 密钥状态失败: $e');
  }

  // 配置了 PIN：先显示解锁页，输入正确 PIN 解包数据密钥后再打开 Hive。
  if (unlockMode == HiveUnlockMode.pin) {
    runApp(const ZhixuStartupApp());
    return;
  }

  try {
    await HiveKeyStore.instance.unlockWithDevice();
    await _bootServices();
    runApp(const ZhixuApp());
  } catch (e) {
    // 初始化失败时不能进入主应用：Hive Box 未打开，读写会静默失效。
    debugPrint('启动初始化失败: $e');
    runApp(ZhixuBootErrorApp(error: e));
  }
}

/// 打开 Hive 并同步 PIN 状态。
Future<void> _bootServices() async {
  await CycleService.instance.init();
  try {
    final auth = AuthService();
    await auth.reconcile();
    await auth.reconcileBiometric();
  } catch (e) {
    debugPrint('PIN 状态同步失败: $e');
  }
}

/// 启动解锁页：Hive 尚未打开，getSettings() 安全回落到默认（themeMode=system）。
CycleSettings _startupSettings() {
  try {
    return StorageService().getSettings();
  } catch (_) {
    return CycleSettings();
  }
}

/// 启动解锁页的明暗模式（兼容旧调用点）。
ThemeMode _startupThemeMode() => AppTheme.themeModeOf(_startupSettings());

/// 统一注入字号缩放：最终系数 = max(用户档位, 系统 textScaler@14px)。
///
/// 系统级可访问性优先：用户选「小」但系统已放大时，最终取系统值。
Widget _buildWithTextScale(
  BuildContext context,
  Widget child,
  CycleSettings settings,
) {
  final mq = MediaQuery.of(context);
  final factor = FontScale.effectiveFactor(context, settings.fontScale);
  final scaled = mq.copyWith(textScaler: TextScaler.linear(factor));
  return MediaQuery(data: scaled, child: child);
}

/// 启动解锁页：Hive 尚未打开时先验证 PIN，再初始化服务并进入主界面。
class ZhixuStartupApp extends StatelessWidget {
  const ZhixuStartupApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Hive 尚未打开时 getSettings() 安全回落到默认设置（强调色玫瑰 / 字号标准）。
    final settings = _startupSettings();
    L10n.apply(settings.language);
    Intl.defaultLocale = L10n.localeTag;
    return MaterialApp(
      title: tr('知序'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light, settings),
      darkTheme: AppTheme.build(Brightness.dark, settings),
      themeMode: AppTheme.themeModeOf(settings),
      locale: L10n.localeOf(settings.language),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en'),
      ],
      // 解锁页同样接字号缩放注入，否则解锁页与主界面字号档位不一致。
      builder: (context, child) => _buildWithTextScale(
        context,
        child ?? const SizedBox.shrink(),
        settings,
      ),
      home: LockScreen(
        bootstrap: true,
        onUnlocked: _unlockAndStart,
        onForgotPin: _resetAndStart,
      ),
    );
  }

  static Future<void> _unlockAndStart() async {
    try {
      await _bootServices();
      runApp(const ZhixuApp(startupUnlocked: true));
    } catch (e) {
      debugPrint('启动初始化失败: $e');
      runApp(ZhixuBootErrorApp(error: e));
    }
  }

  /// 忘记 PIN：用户确认后清除本地数据并以全新状态启动。
  static Future<void> _resetAndStart() async {
    try {
      await AuthService().clearCredentials();
      await StorageService().wipe();
      await HiveKeyStore.instance.clearVault();
      await HiveKeyStore.instance.unlockWithDevice();
      await _bootServices();
      runApp(const ZhixuApp());
    } catch (e) {
      debugPrint('重置本地数据失败: $e');
      runApp(ZhixuBootErrorApp(error: e));
    }
  }
}

/// 本地数据初始化失败时的兜底页面。
///
/// 绝不能在 Hive 未打开时进入主应用，否则保存操作会静默失效、
/// 用户会误以为数据丢失。
class ZhixuBootErrorApp extends StatelessWidget {
  final Object error;

  const ZhixuBootErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: tr('知序'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _startupThemeMode(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en'),
      ],
      home: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, size: 52, color: scheme.error),
                      const SizedBox(height: 18),
                      Text(
                        tr('本地数据初始化失败'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr('请重试。若反复失败，请不要清除应用数据，并联系支持。'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$error',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: scheme.outline),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            _startApp();
                          },
                          child: Text(tr('重试')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ZhixuApp extends StatelessWidget {
  /// 是否已在启动解锁页完成 PIN 验证（避免重复显示锁屏）。
  final bool startupUnlocked;

  const ZhixuApp({super.key, this.startupUnlocked = false});

  @override
  Widget build(BuildContext context) {
    // 订阅 CycleService：updateSettings() → notifyListeners() → rebuild，
    // 主题切换即时生效，无需重启 App。
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final settings = StorageService().getSettings();
        // 语言切换后重建 MaterialApp：先刷新全局语言，再决定 locale。
        L10n.apply(settings.language);
        Intl.defaultLocale = L10n.localeTag;
        final needsLock = settings.hasPin && !startupUnlocked;

        Widget home;
        if (!settings.onboardingDone) {
          home = const OnboardingScreen();
        } else if (needsLock) {
          home = const LockScreen();
        } else {
          home = const MainShell();
        }

        return MaterialApp(
          title: tr('知序'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(Brightness.light, settings),
          darkTheme: AppTheme.build(Brightness.dark, settings),
          themeMode: AppTheme.themeModeOf(settings),
          locale: L10n.localeOf(settings.language),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('zh', 'CN'),
            Locale('zh', 'TW'),
            Locale('en'),
          ],
          builder: (context, child) => _buildWithTextScale(
            context,
            AppLockGate(child: child ?? const SizedBox.shrink()),
            settings,
          ),
          home: home,
        );
      },
    );
  }
}
