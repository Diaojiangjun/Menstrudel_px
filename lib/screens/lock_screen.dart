import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

/// 锁屏页：仅采用数字密码（PIN）解锁，不再使用生物识别。
///
/// 同时承担「首次设置密码」与「日常验证解锁」两种角色：
/// - 用户还没有设置过 PIN（pinCode 为空）时，进入【设置模式】：
///   引导输入并确认 4-6 位数字密码，并允许跳过。
/// - 用户已有 PIN 时，进入【验证模式】：输入密码解锁。
///
/// 布局全程响应式，适配小屏手机 / 大屏手机 / 平板等不同机型。
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _auth = AuthService();

  String _pinInput = '';
  String? _errorTip;
  bool _confirmMode = false;
  String? _firstPin;

  /// 是否处于首次设置模式（还没有 PIN）。
  bool get _isSetupMode => !_auth.hasPin;

  @override
  void dispose() {
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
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
        setState(() => _pinInput = _pinInput.substring(0, _pinInput.length - 1));
        _clearError();
      }
      return;
    }
    if (_pinInput.length >= 6) return;
    setState(() => _pinInput = _pinInput + key);
    _clearError();
    if (_pinInput.length == 6) _submitPin();
  }

  void _submitPin() {
    if (_pinInput.length < 4) {
      _setError('请输入至少 4 位密码');
      return;
    }
    if (_isSetupMode) {
      if (!_confirmMode) {
        _firstPin = _pinInput;
        setState(() {
          _confirmMode = true;
          _pinInput = '';
          _errorTip = null;
        });
        return;
      }
      if (_pinInput == _firstPin) {
        _auth.setPin(_pinInput);
        _goHome();
      } else {
        _setError('两次输入的密码不一致');
        setState(() {
          _confirmMode = false;
          _firstPin = null;
          _pinInput = '';
        });
      }
      return;
    }
    if (_auth.validatePin(_pinInput)) {
      _goHome();
    } else {
      _setError('密码不正确，请重试');
      setState(() => _pinInput = '');
    }
  }

  Future<void> _skipLock() async {
    await _auth.disableLock();
    if (mounted) _goHome();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    // 按屏幕高度缩放标题/圆点，保证小屏机型不溢出、大屏不空旷。
    final scale = screenHeight < 640
        ? 0.82
        : screenHeight > 880
            ? 1.0
            : 0.92;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF0F3),
              Color(0xFFFDF8FF),
              Color(0xFFF5F1FC),
            ],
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
                  color: const Color(0xFFFBC8D7).withValues(alpha: 0.42),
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
                  color: AppColors.lavender.withValues(alpha: 0.16),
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
                  color: const Color(0xFFD8D4F7).withValues(alpha: 0.38),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 键盘区最大宽度，平板/折叠屏时居中而非铺满。
                  final keypadWidth = (constraints.maxWidth - 48).clamp(
                    260.0,
                    (screenWidth > 600 ? 360.0 : constraints.maxWidth - 48),
                  );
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
                              SizedBox(height: (screenHeight * 0.04).clamp(20.0, 44.0)),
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
                              SizedBox(height: (screenHeight * 0.03).clamp(16.0, 32.0)),
                              _buildKeypad(keypadWidth),
                              const SizedBox(height: 18),
                              if (_pinInput.length >= 4 && _pinInput.length < 6)
                                _buildConfirmButton(),
                              if (_isSetupMode) ...[
                                const SizedBox(height: 14),
                                TextButton(
                                  onPressed: _skipLock,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.textTertiary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                  ),
                                  child: const Text('暂不设置，直接进入'),
                                ),
                              ],
                              SizedBox(
                                height: MediaQuery.of(context).padding.bottom > 0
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
              colors: [Color(0xFFF58CA5), AppColors.rosePrimary, AppColors.roseDeep],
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
          _isSetupMode ? '设置解锁密码' : '欢迎回来',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: (30 * scale).clamp(24.0, 30.0),
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isSetupMode
              ? (_confirmMode
                  ? '再次输入以确认'
                  : '设置一个 4-6 位数字密码，保护你的经期日记')
              : '请输入密码解锁知序',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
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
            color: filled ? AppColors.rosePrimary : Colors.white,
            border: Border.all(
              color: filled ? AppColors.rosePrimary : AppColors.rosePrimary.withValues(alpha: 0.35),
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
    const keys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      '', '0', 'del',
    ];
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
                ? Icon(Icons.backspace_outlined,
                    size: size * 0.34, color: AppColors.textSecondary)
                : Text(
                    key,
                    style: TextStyle(
                      fontSize: size * 0.36,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    return SizedBox(
      width: 200,
      height: 50,
      child: FilledButton(
        onPressed: _submitPin,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.rosePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(_isSetupMode ? '下一步' : '解锁'),
      ),
    );
  }
}
