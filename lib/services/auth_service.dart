import 'package:local_auth/local_auth.dart';
import 'storage_service.dart';

class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final StorageService _storage = StorageService();

  Future<bool> get isDeviceSupported async {
    return await _localAuth.isDeviceSupported();
  }

  Future<bool> canCheckBiometrics() async {
    return await _localAuth.canCheckBiometrics && await _localAuth.isDeviceSupported();
  }

  Future<List<BiometricType>> get availableBiometrics async {
    return await _localAuth.getAvailableBiometrics();
  }

  Future<bool> authenticateWithBiometrics({String reason = '解锁知序'}) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          useErrorDialogs: true,
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (e) {
      return false;
    }
  }

  bool validatePin(String input) {
    final saved = _storage.getSettings().pinCode;
    if (saved == null || saved.isEmpty) return true;
    return saved == input;
  }

  bool get hasPin {
    final saved = _storage.getSettings().pinCode;
    return saved != null && saved.isNotEmpty;
  }

  bool get isLockConfigured => hasPin;

  Future<void> setPin(String pin) async {
    final settings = _storage.getSettings();
    settings.pinCode = pin;
    settings.usePinLock = true;
    await _storage.saveSettings(settings);
  }

  Future<void> disableLock() async {
    final settings = _storage.getSettings();
    settings.pinCode = null;
    settings.usePinLock = false;
    settings.useBiometricLock = false;
    await _storage.saveSettings(settings);
  }

  Future<void> enableBiometric() async {
    final settings = _storage.getSettings();
    settings.useBiometricLock = true;
    await _storage.saveSettings(settings);
  }
}
