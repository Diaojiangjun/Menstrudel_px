import 'package:local_auth/local_auth.dart';

/// 生物识别能力抽象：便于单元测试注入假实现，避免依赖平台通道。
abstract class BiometricAuthenticator {
  /// 设备是否支持并已录入可用的生物识别（指纹 / 面容）。
  Future<bool> isAvailable();

  /// 拉起系统生物识别弹窗；成功返回 true，取消 / 失败返回 false。
  Future<bool> authenticate({required String reason});
}

/// 基于 local_auth 的实现（Android BiometricPrompt / iOS Face ID · Touch ID）。
///
/// 只使用生物识别本身（`biometricOnly`），不调用系统 PIN 兜底；
/// App 自己的数字密码始终是兜底方案。
class LocalBiometricAuthenticator implements BiometricAuthenticator {
  final LocalAuthentication _auth;

  LocalBiometricAuthenticator([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      if (!await _auth.canCheckBiometrics) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
