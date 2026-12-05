import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/l10n.dart';
import '../services/auth_service.dart';
import '../services/hive_key_store.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/pin_lockout.dart';
import 'main_shell.dart';

/// 锁屏页：数字密码（PIN）为主，可叠加系统生物识别快速解锁。
///
/// 同时承担「首次设置密码」与「日常验证解锁」两种角色：
/// - 用户还没有设置过 PIN（pinCode 为空）时，进入【设置模式】：
///   引导输入并确认 6 位数字密码，并允许跳过。
/// - 用户已有 PIN 时，进入【验证模式】：输入密码解锁；若开启了生物识别，
///   可用指纹 / 面容快速解锁，密码始终可兜底。
///
/// 布局全程响应式，适配小屏手机 / 大屏手机 / 平板等不同机型。
class LockScreen extends StatefulWidget {
  /// 从后台重新锁定时的解锁回调；为空表示启动流程，解锁后进入主界面。
  final VoidCallback? onUnlocked;

  /// 启动前解锁：此时 Hive 尚未打开，需要用 PIN 直接解包数据密钥。
  final bool bootstrap;

  /// 启动解锁页的“忘记密码”处理：由外层执行清除本地数据并重新开始。
  final VoidCallback? onForgotPin;

  const LockScreen({
    super.key,
    this.onUnlocked,
    this.bootstrap = false,
    this.onForgotPin,
  });

  static int _visibleCount = 0;

  /// 当前是否有锁屏可见（启动锁屏或后台锁定遮罩）。
  static bool get isVisible => _visibleCount > 0;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _auth = AuthService();

  String _pinInput = '';
  String? _errorTip;
  bool _confirmMode = false;
  String? _firstPin;
  bool _isSubmitting = false;

  /// 生物识别是否可用（已开启 + 设备支持 + 已录入）。
  bool _biometricAvailable = false;

  /// 冷启动 / 后台锁定后只自动弹一次系统验证，避免反复打扰。
  bool _biometricPrompted = false;

  /// 是否处于首次设置模式（还没有 PIN）。
  bool get _isSetupMode => !widget.bootstrap && !_auth.hasPin;

  @override
  void initState() {
    super.initState();
    LockScreen._visibleCount++;
    _loadLockout();
    _initBiometric();
  }

  /// 初始化生物识别入口。
  ///
  /// 冷启动（bootstrap）时 Hive 尚未打开，读不到设置，因此以安全存储中
  /// 是否存在「生物识别 DEK 副本」作为开关依据。
  Future<void> _initBiometric() async {
    if (_isSetupMode) return;
    bool enabled;
    if (widget.bootstrap) {
      enabled = await HiveKeyStore.instance.hasBiometricWrap();
    } else {
      enabled =
          _auth.hasPin && StorageService().getSettings().biometricLockEnabled;
    }
    if (!enabled) return;
    final available = await _auth.isBiometricAvailable();
    if (!mounted) return;
    setState(() => _biometricAvailable = available);
    if (available && !_biometricPrompted) {
      _biometricPrompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _unlockWithBiometric();
      });
    }
  }

  /// 生物识别解锁：成功后直接进入主界面（冷启动会继续引导打开 Hive）。
  Future<void> _unlockWithBiometric() async {
    if (_isSubmitting || !_biometricAvailable) return;
    setState(() => _isSubmitting = true);
    try {
      final ok = await _auth.unlockWithBiometrics(bootstrap: widget.bootstrap);
      if (!mounted) return;
      if (ok) _goHome();
    } catch (_) {
      if (mounted) _setError(tr('生物识别解锁失败，请使用密码'));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _loadLockout() async {
    await _auth.refreshAttempts();
    if (!mounted) return;
    final remaining = _auth.lockoutRemaining;
    if (remaining > Duration.zero) {
      setState(() {
        _errorTip = tr('尝试次数过多，请 {n} 秒后再试', {
          'n': remaining.inSeconds + 1,
        });
      });
    }
  }

  @override
  void dispose() {
    if (LockScreen._visibleCount > 0) LockScreen._visibleCount--;
    super.dispose();
  }

  Future<void> _forgotPin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('忘记密码')),
        content: Text(
          tr(
            '知序 的数据密钥由数字密码保护，忘记密码后无法解密并恢复原有记录。\n\n'
            '你可以清除本地数据后重新开始，此操作不可恢复。',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.roseDeep),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('清除并重新开始')),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.onForgotPin?.call();
  }

  void _goHome() {
    final onUnlocked = widget.onUnlocked;
    if (onUnlocked != null) {
      onUnlocked();
      return;
    }
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const MainShell()));
  }

  void _clearError() {
    if (_errorTip != null) setState(() => _errorTip = null);
  }

  void _setError(String message) {
    setState(() => _errorTip = message);
  }

  void _onKey(String key) {
    if (key == 'del') {
      if (_pinInput.isNotEmpty) {
        setState(
          () => _pinInput = _pinInput.substring(0, _pinInput.length - 1),
        );
        _clearError();
      }
      return;
    }
    if (_pinInput.length >= 6) return;
    setState(() => _pinInput = _pinInput + key);
    _clearError();
    if (_pinInput.length == 6) _submitPin();
  }

  Future<void> _submitPin() async {
    if (_isSubmitting) return;
    final pin = _pinInput;
    // 设置新密码必须 6 位；解锁兼容历史 4–5 位密码。
    if (pin.length < (_isSetupMode ? 6 : 4)) {
      _setError(
        _isSetupMode ? tr('请输入 6 位密码') : tr('请输入至少 4 位密码'),
      );
      return;
    }
    _isSubmitting = true;
    try {
      if (widget.bootstrap) {
        await _auth.refreshAttempts();
        if (_auth.isLockedOut) {
          final remaining = _auth.lockoutRemaining;
          if (!mounted) return;
          _setError(
            tr('尝试次数过多，请 {n} 秒后再试', {
              'n': remaining.inSeconds + 1,
            }),
          );
          setState(() => _pinInput = '');
          return;
        }
        try {
          await HiveKeyStore.instance.unlockWithPin(pin);
        } on WrongPinException {
          await _auth.registerFailure();
          if (!mounted) return;
          final remaining = _auth.lockoutRemaining;
          if (remaining > Duration.zero) {
            _setError(
              tr('尝试次数过多，请 {n} 秒后再试', {
                'n': remaining.inSeconds + 1,
              }),
            );
          } else {
            final left = pinMaxAttemptsBeforeLock - _auth.failedAttempts;
            _setError(
              left > 0
                  ? tr('密码不正确，还可尝试 {n} 次', {'n': left})
                  : tr('密码不正确，请重试'),
            );
          }
          setState(() => _pinInput = '');
          return;
        } catch (_) {
          if (!mounted) return;
          _setError(tr('无法解锁本地数据，请重试'));
          setState(() => _pinInput = '');
          return;
        }
        await _auth.resetAttempts();
        if (!mounted) return;
        _goHome();
        return;
      }
      if (_isSetupMode) {
        if (!_confirmMode) {
          _firstPin = pin;
          setState(() {
            _confirmMode = true;
            _pinInput = '';
            _errorTip = null;
          });
          return;
        }
        if (pin == _firstPin) {
          await _auth.setPin(pin);
          if (!mounted) return;
          _goHome();
        } else {
          if (!mounted) return;
          _setError(tr('两次输入的密码不一致'));
          setState(() {
            _confirmMode = false;
            _firstPin = null;
            _pinInput = '';
          });
        }
        return;
      }
      final ok = await _auth.validatePin(pin);
      if (!mounted) return;
      if (ok) {
        _goHome();
      } else {
        final remaining = _auth.lockoutRemaining;
        if (remaining > Duration.zero) {
          _setError(
            tr('尝试次数过多，请 {n} 秒后再试', {
              'n': remaining.inSeconds + 1,
            }),
          );
        } else {
          final left = pinMaxAttemptsBeforeLock - _auth.failedAttempts;
          _setError(
            left > 0
                ? tr('密码不正确，还可尝试 {n} 次', {'n': left})
                : tr('密码不正确，请重试'),
          );
        }
        setState(() => _pinInput = '');
      }
    } catch (_) {
      if (mounted) _setError(tr('操作失败，请重试'));
    } finally {
      _isSubmitting = false;
    }
  }

  Future<void> _skipLock() async {
    try {
      await _auth.disableLock();
    } catch (e) {
      if (!mounted) return;
      _setError(tr('关闭密码锁失败，请重试'));
      return;
    }
    if (mounted) _goHome();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final palette = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // 按屏幕高度缩放标题/圆点，保证小屏机型不溢出、大屏不空旷。
    final scale = screenHeight < 640
        ? 0.82
        : screenHeight > 880
        ? 1.0
        : 0.92;

    // 渐变与装饰圆点提供深色变体：深色模式沿用同一构图，仅整体压暗，
    // 保证圆点、提示文字、数字键盘在深色下依然可读。
    final gradientColors = dark
        ? const [Color(0xFF221A28), Color(0xFF1A1420), Color(0xFF18131C)]
        : const [Color(0xFFFFF0F3), Color(0xFFFDF8FF), Color(0xFFF5F1FC)];

    return Scaffold(
      backgroundColor: palette.bgPage,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyleOf(context),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradientColors,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: screenHeight * -0.08,
                left: screenHeight * -0.08,
                child: Container(
                  width: screenHeight * 0.38,
                  height: screenHeight * 0.38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(
                      0xFFFBC8D7,
                    ).withValues(alpha: dark ? 0.10 : 0.42),
                  ),
                ),
              ),
              Positioned(
                top: screenHeight * 0.06,
                right: screenHeight * -0.06,
                child: Container(
                  width: screenHeight * 0.22,
                  height: screenHeight * 0.22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.lavender.withValues(
                      alpha: dark ? 0.12 : 0.16,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: screenHeight * -0.12,
                right: screenHeight * -0.08,
                child: Container(
                  width: screenHeight * 0.45,
                  height: screenHeight * 0.45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(
                      0xFFD8D4F7,
                    ).withValues(alpha: dark ? 0.10 : 0.38),
                  ),
                ),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // 键盘区宽度：不超过可用宽度，且不超过 360（平板/折叠屏居中而非铺满）。
                    //
                    // 注意：num.clamp 要求 lower <= upper，否则直接抛 ArgumentError。
                    // 旧实现把下限写死 260、上限写死 available，在窄屏机型
                    // （折叠屏外屏 280dp、分屏小窗、分屏态可用宽度 < 308dp）
                    // 会得到 upper < lower，锁屏直接崩溃、App 无法进入。
                    // 这里只做上限收敛，永远满足 lower(0) <= upper(360)。
                    final available = math.max(0.0, constraints.maxWidth - 48);
                    final keypadWidth = available.clamp(0.0, 360.0);
                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildAppHeader(scale),
                                SizedBox(
                                  height: (screenHeight * 0.04).clamp(
                                    20.0,
                                    44.0,
                                  ),
                                ),
                                _buildPinDots(scale),
                                if (_errorTip != null) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    _errorTip!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.rosePrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ] else
                                  const SizedBox(height: 14),
                                if (_biometricAvailable) ...<Widget>[
                                  const SizedBox(height: 4),
                                  IconButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _unlockWithBiometric,
                                    tooltip: tr('使用生物识别解锁'),
                                    icon: Icon(
                                      Icons.fingerprint,
                                      size: 40,
                                      color: AppColors.of(context).rosePrimary,
                                    ),
                                  ),
                                  Text(
                                    tr('点击使用指纹 / 面容解锁'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.of(
                                        context,
                                      ).textSecondary,
                                    ),
                                  ),
                                ],
                                SizedBox(
                                  height: (screenHeight * 0.03).clamp(
                                    16.0,
                                    32.0,
                                  ),
                                ),
                                _buildKeypad(keypadWidth),
                                const SizedBox(height: 18),
                                // 未满 6 位时保留确认入口：
                                // 设置模式要求 6 位，验证模式兼容历史 4-5 位密码；
                                // 缺了它，用户在输入不足时得不到任何反馈。
                                if (_pinInput.isNotEmpty &&
                                    _pinInput.length < 6)
                                  _buildConfirmButton(),
                                if (_isSetupMode) ...[
                                  const SizedBox(height: 14),
                                  TextButton(
                                    onPressed: _skipLock,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.of(
                                        context,
                                      ).textTertiary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Text(tr('暂不设置，直接进入')),
                                  ),
                                ],
                                if (widget.bootstrap &&
                                    widget.onForgotPin != null) ...[
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: _forgotPin,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.of(
                                        context,
                                      ).textSecondary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Text(tr('忘记密码？')),
                                  ),
                                ],
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).padding.bottom > 0
                                      ? 12
                                      : 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppHeader(double scale) {
    final logoSize = (76 * scale).clamp(60.0, 80.0);
    final iconSize = (36 * scale).clamp(28.0, 38.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(logoSize * 0.34),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFF58CA5),
                AppColors.rosePrimary,
                AppColors.roseDeep,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.rosePrimary.withValues(alpha: 0.32),
                blurRadius: 28,
                offset: const Offset(0, 12),
                spreadRadius: -4,
              ),
            ],
          ),
          child: Center(
            child: Icon(Icons.nights_stay, color: Colors.white, size: iconSize),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          _isSetupMode ? tr('设置解锁密码') : tr('欢迎回来'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: (30 * scale).clamp(24.0, 30.0),
            fontWeight: FontWeight.w600,
            color: AppColors.of(context).textPrimary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isSetupMode
              ? (_confirmMode ? tr('再次输入以确认') : tr('设置一个 6 位数字密码，保护你的经期日记'))
              : tr('请输入密码解锁知序'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPinDots(double scale) {
    final dotSize = (14 * scale).clamp(11.0, 14.0);
    final maxLen = 6;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(maxLen, (i) {
        final filled = i < _pinInput.length;
        return Container(
          margin: EdgeInsets.symmetric(horizontal: (7 * scale).clamp(5.0, 7.0)),
          width: dotSize,
          height: dotSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled
                ? AppColors.rosePrimary
                : AppColors.of(context).bgCard,
            border: Border.all(
              color: filled
                  ? AppColors.rosePrimary
                  : AppColors.rosePrimary.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildKeypad(double width) {
    const gap = 14.0;
    final btn = (width - gap * 2) / 3;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'del'];
    return SizedBox(
      width: width,
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
        childAspectRatio: 1,
        children: keys.map((k) => _buildKey(k, btn)).toList(),
      ),
    );
  }

  Widget _buildKey(String key, double size) {
    if (key.isEmpty) return const SizedBox.shrink();
    final isDel = key == 'del';
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _onKey(key),
        splashColor: AppColors.rosePrimary.withValues(alpha: 0.1),
        highlightColor: AppColors.rosePrimary.withValues(alpha: 0.06),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: isDel
                ? Icon(
                    Icons.backspace_outlined,
                    size: size * 0.34,
                    color: AppColors.of(context).textSecondary,
                  )
                : Text(
                    key,
                    style: TextStyle(
                      fontSize: size * 0.36,
                      fontWeight: FontWeight.w500,
                      color: AppColors.of(context).textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  /// 历史 4–5 位密码无法自动提交时，提供手动解锁按钮。
  Widget _buildConfirmButton() {
    return SizedBox(
      width: 200,
      height: 50,
      child: FilledButton(
        onPressed: _submitPin,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.rosePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(_isSetupMode ? tr('确定') : tr('解锁')),
      ),
    );
  }
}
