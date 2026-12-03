import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// PIN 凭据（盐 + 哈希 + 版本），不写入 Hive / 备份。
class PinCredential {
  final String salt;
  final String hash;
  final int version;

  const PinCredential({
    required this.salt,
    required this.hash,
    this.version = 1,
  });
}

/// PIN 凭据存储抽象，便于测试替换。
abstract class PinCredentialStore {
  Future<PinCredential?> read();
  Future<void> write(PinCredential credential);
  Future<void> delete();
}

/// 使用系统安全存储保存 PIN 凭据：
/// Android EncryptedSharedPreferences / iOS Keychain / Windows Credential Manager 等。
class SecurePinCredentialStore implements PinCredentialStore {
  static const String _saltKey = 'zhixu.pin.salt';
  static const String _hashKey = 'zhixu.pin.hash';
  static const String _versionKey = 'zhixu.pin.version';

  final FlutterSecureStorage _storage;

  SecurePinCredentialStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          FlutterSecureStorage(
            aOptions: const AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<PinCredential?> read() async {
    final salt = await _storage.read(key: _saltKey);
    final hash = await _storage.read(key: _hashKey);
    if (salt == null || salt.isEmpty || hash == null || hash.isEmpty) {
      return null;
    }
    final versionRaw = await _storage.read(key: _versionKey);
    return PinCredential(
      salt: salt,
      hash: hash,
      version: int.tryParse(versionRaw ?? '') ?? 1,
    );
  }

  @override
  Future<void> write(PinCredential credential) async {
    await _storage.write(key: _saltKey, value: credential.salt);
    await _storage.write(key: _hashKey, value: credential.hash);
    await _storage.write(key: _versionKey, value: '${credential.version}');
  }

  @override
  Future<void> delete() async {
    await _storage.delete(key: _saltKey);
    await _storage.delete(key: _hashKey);
    await _storage.delete(key: _versionKey);
  }
}

/// PIN 失败次数与锁定截止时间。
///
/// 必须保存在系统安全存储而不是 Hive：配置 PIN 时，Hive 尚未打开，
/// 启动解锁页仍需要读取并更新退避状态。
class PinAttemptState {
  final int failedAttempts;
  final int? lockedUntilEpochMs;

  const PinAttemptState({
    this.failedAttempts = 0,
    this.lockedUntilEpochMs,
  });
}

/// PIN 失败状态存储抽象，便于测试替换。
abstract class PinAttemptStore {
  Future<PinAttemptState> read();
  Future<void> write(PinAttemptState state);
  Future<void> reset();
}

/// 使用系统安全存储保存 PIN 失败次数与锁定截止时间。
class SecurePinAttemptStore implements PinAttemptStore {
  static const String _attemptsKey = 'zhixu.pin.failedAttempts';
  static const String _lockedUntilKey = 'zhixu.pin.lockedUntil';

  final FlutterSecureStorage _storage;

  SecurePinAttemptStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          FlutterSecureStorage(
            aOptions: const AndroidOptions(encryptedSharedPreferences: true),
          );

  @override
  Future<PinAttemptState> read() async {
    final attemptsRaw = await _storage.read(key: _attemptsKey);
    final lockedRaw = await _storage.read(key: _lockedUntilKey);
    return PinAttemptState(
      failedAttempts: int.tryParse(attemptsRaw ?? '') ?? 0,
      lockedUntilEpochMs: int.tryParse(lockedRaw ?? ''),
    );
  }

  @override
  Future<void> write(PinAttemptState state) async {
    await _storage.write(
      key: _attemptsKey,
      value: '${state.failedAttempts}',
    );
    final until = state.lockedUntilEpochMs;
    if (until == null) {
      await _storage.delete(key: _lockedUntilKey);
    } else {
      await _storage.write(key: _lockedUntilKey, value: '$until');
    }
  }

  @override
  Future<void> reset() async {
    await _storage.delete(key: _attemptsKey);
    await _storage.delete(key: _lockedUntilKey);
  }
}
