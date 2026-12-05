import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// AI 服务商 API Key（BYOK）存储抽象，便于测试替换。
///
/// 安全红线：Key 只存系统安全存储，绝不写 Hive / 备份 / CSV / PDF / 日志 / UI 明文。
abstract class AiCredentialStore {
  Future<String?> readKey();
  Future<void> writeKey(String key);
  Future<void> deleteKey();
}

/// 使用系统安全存储保存 API Key：
/// Android EncryptedSharedPreferences / iOS Keychain / Windows Credential Manager。
class SecureAiCredentialStore implements AiCredentialStore {
  /// 唯一存储键，前缀 zhixu.ai.* 与 PIN 凭据隔离。
  static const String apiKeyKey = 'zhixu.ai.apiKey';

  final FlutterSecureStorage _storage;

  SecureAiCredentialStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          FlutterSecureStorage(
            aOptions: const AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<String?> readKey() async {
    final key = await _storage.read(key: apiKeyKey);
    if (key == null || key.trim().isEmpty) return null;
    return key.trim();
  }

  @override
  Future<void> writeKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await deleteKey();
      return;
    }
    await _storage.write(key: apiKeyKey, value: trimmed);
  }

  @override
  Future<void> deleteKey() async {
    await _storage.delete(key: apiKeyKey);
  }
}
