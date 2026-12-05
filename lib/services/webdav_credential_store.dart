import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// WebDAV 凭据存储抽象，便于测试替换。
///
/// 安全红线：WebDAV 密码与「同步密码」只存系统安全存储，
/// 绝不写入 Hive 设置 / 备份 / CSV / PDF / 日志 / UI 明文。
abstract class WebDavCredentialStore {
  /// WebDAV 服务器密码。
  Future<String?> readPassword();
  Future<void> writePassword(String password);

  /// 云端备份文件的加密密码（用于 AES-GCM 加密 / 解密）。
  Future<String?> readSyncPassword();
  Future<void> writeSyncPassword(String password);

  /// 清除全部 WebDAV 凭据。
  Future<void> clear();
}

/// 使用系统安全存储保存 WebDAV 凭据。
class SecureWebDavCredentialStore implements WebDavCredentialStore {
  /// 存储键前缀 zhixu.webdav.*，与 PIN / AI Key 凭据隔离。
  static const String passwordKey = 'zhixu.webdav.password';
  static const String syncPasswordKey = 'zhixu.webdav.syncPassword';

  final FlutterSecureStorage _storage;

  SecureWebDavCredentialStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          FlutterSecureStorage(
            aOptions: const AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<String?> readPassword() => _read(passwordKey);

  @override
  Future<void> writePassword(String password) => _write(passwordKey, password);

  @override
  Future<String?> readSyncPassword() => _read(syncPasswordKey);

  @override
  Future<void> writeSyncPassword(String password) =>
      _write(syncPasswordKey, password);

  @override
  Future<void> clear() async {
    await _storage.delete(key: passwordKey);
    await _storage.delete(key: syncPasswordKey);
  }

  Future<String?> _read(String key) async {
    final value = await _storage.read(key: key);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<void> _write(String key, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: key);
      return;
    }
    await _storage.write(key: key, value: trimmed);
  }
}
