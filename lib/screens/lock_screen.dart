import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

/// 锁屏页：同时承担「首次设置锁」与「日常验证解锁」两种角色。
///
/// - 当用户还没有设置过 PIN（pinCode 为空）时，进入【设置模式】：
///   引导选择面容/指纹或数字密码，并允许跳过。
/// - 当用户已有 PIN 时，进入【验证模式】：
///   自动尝试生物识别，失败后可改用数字密码。
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  final _auth = AuthService();
  final _storage = StorageService();

  bool _isLoading = false;
  bool _biometricAvailable = false;
  String? _statusMessage;
  int _bioFailures = 0;

  late final AnimationController _pulseController;

  /// 是否处于首次设置模式（还没有 PIN）。
  bool get _isSetupMode => !_auth.hasPin;

  /// 设置中是否启用了生物识别。
  bool get _biometricEnabled => _storage.getSettings().useBiometricLock;

  /// 是否展示生物识别区域。
  /// 首次设置模式下，只要设备支持就展示；日常验证模式下还需设置中已开启。
  bool get _showBiometric =>
      _biometricAvailable && (_isSetupMode || _biometricEnabled);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _initAvailability();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initAvailability() async {
    final available = await _auth.canCheckBiometrics();
    if (!mounted) return;
    setState(() => _biometricAvailable = available);

    // 验证模式下且支持生物识别，自动触发一次。
    if (!_isSetupMode && _showBiometric) {
      Future.delayed(const Duration(milliseconds: 400), _tryBiometric);
    }
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  Future<void> _tryBiometric() async {
    if (_isLoading || !_showBiometric) return;
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    final ok = await _auth.authenticateWithBiometrics(
      reason: _isSetupMode ? '设置面容 / 指纹解锁' : '解锁知序',
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (ok) {
      if (_isSetupMode) await _auth.enableBiometric();
      _goHome();
      return;
    }

    _bioFailures++;
    if (_bioFailures >= 3 && !_isSetupMode) {
      _setStatus('多次识别失败，请使用数字密码解锁');
    } else {
      _setStatus('验证失败，请重试');
    }
  }

  void _setStatus(String message) {
    setState(() => _statusMessage = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _skipLock() async {
    await _auth.disableLock();
    if (mounted) _goHome();
  }

  void _showPinSetupDialog() {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();
    String? error;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('设置数字密码'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '请设置 4-6 位数字密码，用于解锁知序',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: '输入密码',
                  hintText: '4-6 位数字',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmController,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: '再次确认',
                  hintText: '重复一遍',
                  counterText: '',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!,
                    style: const TextStyle(
                        color: AppColors.rosePrimary, fontSize: 13)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                final pin = pinController.text.trim();
                final confirm = confirmController.text.trim();
                if (pin.length < 4 || pin.length > 6) {
                  setDialogState(() => error = '密码长度需为 4-6 位');
                  return;
                }
                if (pin != confirm) {
                  setDialogState(() => error = '两次输入的密码不一致');
                  return;
                }
                await _auth.setPin(pin);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  _goHome();
                }
              },
              child: const Text('确认'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPinVerifyDialog() {
    final pinController = TextEditingController();
    String? error;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('输入数字密码'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: '密码',
                  hintText: '请输入数字密码',
                  counterText: '',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!,
                    style: const TextStyle(
                        color: AppColors.rosePrimary, fontSize: 13)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final input = pinController.text.trim();
                if (_auth.validatePin(input)) {
                  Navigator.pop(ctx);
                  _goHome();
                } else {
                  setDialogState(() => error = '密码不正确，请重试');
                }
              },
              child: const Text('解锁'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Stack(
        children: [
          Positioned(
            top: -40,
            left: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: const Color(0xFFFBD3E0).withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(110),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: const Color(0xFFE6DEF7).withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(100),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Expanded(
                    flex: 10,
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: isSmallScreen ? 420 : 480,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildAppHeader(),
                            SizedBox(height: isSmallScreen ? 36 : 48),
                            if (_showBiometric) ...[
                              _buildBiometricButton(),
                              const SizedBox(height: 16),
                              _buildBiometricHint(),
                            ],
                            if (!_showBiometric && !_isSetupMode) ...[
                              _buildNoBiometricNotice(),
                              const SizedBox(height: 16),
                            ],
                            if (_isSetupMode && !_showBiometric) ...[
                              _buildSetupIntro(),
                              const SizedBox(height: 24),
                            ],
                            const SizedBox(height: 12),
                            _buildPinButton(),
                            if (_isSetupMode) ...[
                              const SizedBox(height: 16),
                              _buildSkipButton(),
                            ],
                            if (_statusMessage != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _statusMessage!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.rosePrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildPrivacyBadge(),
                  SizedBox(
                      height:
                          MediaQuery.of(context).padding.bottom > 0 ? 12 : 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [Color(0xFFF58CA5), AppColors.rosePrimary, AppColors.roseDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.rosePrimary.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 14),
                spreadRadius: -6,
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.nights_stay, color: Colors.white, size: 38),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _isSetupMode ? '设置解锁方式' : '欢迎回来',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isSetupMode
              ? '选择一种方式保护你的经期日记'
              : '轻触下方按钮，使用面容 / 指纹解锁',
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

  Widget _buildBiometricButton() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = _isLoading ? 1.0 : 1.0 + _pulseController.value * 0.03;
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _isLoading ? null : _tryBiometric,
          splashColor: AppColors.rosePrimary.withValues(alpha: 0.15),
          highlightColor: AppColors.rosePrimary.withValues(alpha: 0.08),
          child: Container(
            width: 124,
            height: 124,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFF58CA5), AppColors.rosePrimary, AppColors.roseDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.rosePrimary.withValues(alpha: 0.28),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.bgCard,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: _isLoading
                    ? const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.rosePrimary,
                        ),
                      )
                    : const Icon(
                        Icons.fingerprint,
                        size: 54,
                        color: AppColors.rosePrimary,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricHint() {
    return Text(
      _isSetupMode ? '点击启用面容 / 指纹解锁' : '点击进行面容 / 指纹验证',
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildNoBiometricNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.textSecondary),
          SizedBox(width: 8),
          Text(
            '当前设备未设置面容 / 指纹',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupIntro() {
    return const Text(
      '为了保护隐私，建议设置一种解锁方式；也可以先跳过，稍后在设置里开启。',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        height: 1.5,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildPinButton() {
    final label = _isSetupMode ? '设置数字密码' : '改用数字密码';
    return SizedBox(
      width: 200,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _isSetupMode ? _showPinSetupDialog : _showPinVerifyDialog,
        icon: const Icon(Icons.pin_outlined, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFE5D0D8)),
          backgroundColor: AppColors.bgCard,
          foregroundColor: AppColors.textSecondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildSkipButton() {
    return TextButton(
      onPressed: _skipLock,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textTertiary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      child: const Text('暂不设置，直接进入'),
    );
  }

  Widget _buildPrivacyBadge() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.roseSoft,
            borderRadius: BorderRadius.circular(100),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user, size: 15, color: AppColors.roseDeep),
              SizedBox(width: 7),
              Text(
                '全程离线 · 数据只留在这台手机',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.roseDeep,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '无账号、无联网权限、无任何数据上传',
          style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
        ),
      ],
    );
  }
}
