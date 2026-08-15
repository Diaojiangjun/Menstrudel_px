import 'storage_service.dart';

/// 仅采用数字密码（PIN）解锁，不再使用生物识别。
class AuthService {
  final StorageService _storage = StorageService();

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
    await _storage.saveSettings(settings);
  }
}
