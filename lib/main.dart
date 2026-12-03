import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'screens/lock_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'services/cycle_service.dart';
import 'services/hive_key_store.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_lock_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'zh_CN';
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
    await AuthService().reconcile();
  } catch (e) {
    debugPrint('PIN 状态同步失败: $e');
  }
}

/// 启动解锁：Hive 尚未打开时先验证 PIN，再初始化服务并进入主界面。
class ZhixuStartupApp extends StatelessWidget {
  const ZhixuStartupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '知序',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh', 'CN')],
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
      title: '知序',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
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
                      const Text(
                        '本地数据初始化失败',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '请重试。若反复失败，请不要清除应用数据，并联系支持。',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.5),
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
                          child: const Text('重试'),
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
    final settings = StorageService().getSettings();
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
      title: '知序',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh', 'CN')],
      builder: (context, child) =>
          AppLockGate(child: child ?? const SizedBox.shrink()),
      home: home,
    );
  }
}
