import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'screens/lock_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/cycle_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CycleService.instance.init();
  Intl.defaultLocale = 'zh_CN';
  runApp(const ZhixuApp());
}

class ZhixuApp extends StatelessWidget {
  const ZhixuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = StorageService().getSettings();
    final needsLock = settings.pinCode != null && settings.pinCode!.isNotEmpty ||
        settings.useBiometricLock;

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
      home: home,
    );
  }
}
