import 'package:flutter/material.dart';

import '../screens/lock_screen.dart';
import '../services/storage_service.dart';

/// 后台重新锁定闸门。
///
/// 放在 [MaterialApp.builder] 中包裹 Navigator：当 App 从后台返回且离开时间
/// 超过阈值时，在顶层叠加 [LockScreen]，解锁后移除遮罩、保留原导航栈。
class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  static const Duration _lockAfter = Duration(seconds: 30);

  DateTime? _backgroundedAt;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt ??= DateTime.now();
      return;
    }
    if (state != AppLifecycleState.resumed) return;

    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (since == null || _locked) return;
    if (DateTime.now().difference(since) < _lockAfter) return;

    final settings = StorageService().getSettings();
    if (!settings.hasPin || !settings.onboardingDone) return;
    // 启动锁屏 / 已显示的遮罩不需要再叠一层。
    if (LockScreen.isVisible) return;

    setState(() => _locked = true);
  }

  void _unlock() {
    if (!mounted) return;
    setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_locked) Positioned.fill(child: LockScreen(onUnlocked: _unlock)),
      ],
    );
  }
}
