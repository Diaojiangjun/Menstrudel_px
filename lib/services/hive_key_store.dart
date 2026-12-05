import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../l10n/l10n.dart';
import '../utils/pin_hasher.dart';
import 'pin_credential_store.dart';

/// Hive 数据密钥的包装方式。
enum HiveKeyMode {
  /// 由系统安全存储中的随机设备密钥（KEK）包装。
  device,

  /// 由 PIN 派生的密钥（KEK）包装。
  pin,
}

/// 启动时需要采用的解锁方式。
enum HiveUnlockMode { device, pin }

/// PIN 不正确（AES-GCM 校验失败或凭据哈希不匹配）。
class WrongPinException implements Exception {
  const WrongPinException();

  @override
  String toString() => tr('PIN 不正确');
}

/// Hive 密钥配置：数据密钥（DEK）被 KEK 包装后持久化在系统安全存储。
class HiveKeyConfig {
  final int version;
  final HiveKeyMode mode;
  final int iterations;

  /// PIN 模式下的 KEK 盐（Base64）。
  final String? salt;
  final String nonce;
  final String cipherText;
  final String mac;

  const HiveKeyConfig({
    required this.version,
    required this.mode,
    required this.iterations,
    required this.salt,
    required this.nonce,
    required this.cipherText,
    required this.mac,
  });
}

/// Hive 数据密钥（DEK）的生成、包装与解包。
///
/// - 数据本身始终由随机 256 位 DEK 加密（`HiveAesCipher`）；
/// - 设置 PIN 时，DEK 由 `PBKDF2(PIN, hiveKeySalt)` 派生的 KEK 通过 AES-GCM 包装；
/// - 未设置 / 关闭 PIN 时，DEK 由安全存储中的随机设备 KEK 包装；
/// - 修改 PIN 只需重新包装 DEK，不需要重新加密全部 Hive 数据。
class HiveKeyStore {
  static final HiveKeyStore _default = HiveKeyStore();

  /// 全局实例。
  static HiveKeyStore get instance => _debugInstance ?? _default;

  /// 仅供测试替换单例，避免依赖平台安全存储。
  static HiveKeyStore? _debugInstance;

  /// 测试用：替换全局实例；传 null 恢复默认。
  @visibleForTesting
  static set debugInstance(HiveKeyStore? value) => _debugInstance = value;

  static const String _configKey = 'zhixu.hive.vault';
  static const String _legacyKeyName = 'zhixu.hive.key';
  static const String _deviceKekKey = 'zhixu.hive.deviceKek';
  static const String _pinPendingKey = 'zhixu.hive.pinPending';

  /// 生物识别解锁用的 DEK 副本（由设备 KEK 包装，系统安全存储保护）。
  static const String _biometricKeyName = 'zhixu.hive.biometric';
  static const int _configVersion = 1;
  static const int _keyLength = 32;
  static const int _nonceLength = 12;

  final FlutterSecureStorage _storage;
  final PinCredentialStore _credentials;
  final int _iterations;
  final AesGcm _aead = AesGcm.with256bits();

  List<int>? _dataKey;

  factory HiveKeyStore({
    FlutterSecureStorage? storage,
    PinCredentialStore? credentials,
    int iterations = pinHashIterations,
  }) {
    final resolvedStorage =
        storage ??
        FlutterSecureStorage(
          aOptions: const AndroidOptions(encryptedSharedPreferences: true),
        );
    return HiveKeyStore._(
      resolvedStorage,
      credentials ?? SecurePinCredentialStore(storage: resolvedStorage),
      iterations,
    );
  }

  HiveKeyStore._(this._storage, this._credentials, this._iterations);

  /// 当前已解包的数据密钥；未解锁时为 null。
  List<int>? get dataKey => _dataKey == null ? null : List<int>.from(_dataKey!);

  bool get isUnlocked => _dataKey != null;

  /// 读取包装配置；未初始化时返回 null。
  Future<HiveKeyConfig?> readConfig() async {
    final raw = await _storage.read(key: _configKey);
    if (raw == null || raw.isEmpty) return null;
    return _configFromJson(raw);
  }

  HiveKeyConfig _configFromJson(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final salt = map['salt'] as String?;
    return HiveKeyConfig(
      version: (map['version'] as num?)?.toInt() ?? _configVersion,
      mode: (map['mode'] as String?) == 'pin'
          ? HiveKeyMode.pin
          : HiveKeyMode.device,
      iterations: (map['iterations'] as num?)?.toInt() ?? pinHashIterations,
      salt: salt,
      nonce: map['nonce'] as String,
      cipherText: map['cipherText'] as String,
      mac: map['mac'] as String,
    );
  }

  /// 是否已启用生物识别解锁（存在 DEK 副本）。
  Future<bool> hasBiometricWrap() async {
    final raw = await _storage.read(key: _biometricKeyName);
    return raw != null && raw.isNotEmpty;
  }

  /// 启用生物识别解锁：把当前 DEK 用设备 KEK 再包一份。
  ///
  /// 生物识别成功后可直接解包，无需 PIN；PIN 仍可随时兜底。
  /// 必须在数据密钥已解锁时调用。
  Future<void> enableBiometricWrap() async {
    final dek = _requireDataKey();
    final box = await _aead.encrypt(
      dek,
      secretKey: await _deviceKek(),
      nonce: _randomBytes(_nonceLength),
    );
    final payload = <String, dynamic>{
      'version': _configVersion,
      'mode': HiveKeyMode.device.name,
      'iterations': _iterations,
      'salt': null,
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    await _storage.write(key: _biometricKeyName, value: jsonEncode(payload));
  }

  /// 删除生物识别解锁用的 DEK 副本。
  Future<void> clearBiometricWrap() => _deleteQuietly(_biometricKeyName);

  /// 使用生物识别解锁：解包生物识别副本并写入内存数据密钥。
  ///
  /// 副本不存在时抛 [StateError]；密钥损坏时抛 [SecretBoxAuthenticationError]。
  Future<List<int>> unlockWithBiometric() async {
    final raw = await _storage.read(key: _biometricKeyName);
    if (raw == null || raw.isEmpty) {
      throw StateError(tr('未启用生物识别解锁'));
    }
    final config = _configFromJson(raw);
    final dek = await _unwrap(config, await _deviceKek());
    _dataKey = dek;
    return dek;
  }

  /// 清除全部密钥配置（仅用于用户确认后的本地数据重置）。
  Future<void> clearVault() async {
    _dataKey = null;
    await _deleteQuietly(_configKey);
    await _deleteQuietly(_deviceKekKey);
    await _deleteQuietly(_legacyKeyName);
    await _deleteQuietly(_pinPendingKey);
    await _deleteQuietly(_biometricKeyName);
  }

  /// 标记「已配置 PIN，但数据密钥尚未改为 PIN 包装」。
  ///
  /// 用于旧版本升级：下次启动先要求输入 PIN，并在解锁时完成迁移。
  Future<void> markPinPending() async {
    await _storage.write(key: _pinPendingKey, value: '1');
  }

  Future<void> _clearPinPending() => _deleteQuietly(_pinPendingKey);

  Future<bool> _hasPinPending() async {
    final raw = await _storage.read(key: _pinPendingKey);
    return raw == '1';
  }

  /// 判断本次启动是否需要先输入 PIN 才能打开 Hive。
  ///
  /// - 已存在 PIN 包装配置：需要 PIN；
  /// - 旧版原始密钥 + 已设置 PIN：需要 PIN，并在解锁时迁移为 PIN 包装；
  /// - 其他情况：使用设备密钥直接打开。
  Future<HiveUnlockMode> resolveUnlockMode() async {
    final config = await readConfig();
    if (config != null) {
      if (config.mode == HiveKeyMode.pin) return HiveUnlockMode.pin;
      // 已有 PIN 凭据但数据仍是设备密钥包装（旧版本升级）：
      // 下次启动先要求 PIN，并在解锁时迁移为 PIN 包装。
      return await _hasPinPending()
          ? HiveUnlockMode.pin
          : HiveUnlockMode.device;
    }
    final legacy = await _readLegacyKey();
    if (legacy == null) return HiveUnlockMode.device;
    final credential = await _credentials.read();
    return credential != null ? HiveUnlockMode.pin : HiveUnlockMode.device;
  }

  /// 使用设备密钥解锁（无 PIN / 关闭 PIN 时）。
  ///
  /// 首次使用时生成随机 DEK；若存在旧版明文密钥，则沿用旧密钥并迁移。
  Future<List<int>> unlockWithDevice() async {
    final config = await readConfig();
    if (config != null) {
      if (config.mode != HiveKeyMode.device) {
        throw StateError(tr('Hive 数据已使用 PIN 加密，需要先输入密码'));
      }
      final dek = await _unwrap(config, await _deviceKek());
      _dataKey = dek;
      return dek;
    }

    final legacy = await _readLegacyKey();
    final dek = legacy ?? _randomBytes(_keyLength);
    await _writeWrapped(dek, mode: HiveKeyMode.device, kek: await _deviceKek());
    if (legacy != null) await _deleteQuietly(_legacyKeyName);
    _dataKey = dek;
    return dek;
  }

  /// 使用 PIN 解锁；成功后可继续打开 Hive。
  ///
  /// - 已有 PIN 包装配置：直接用 PIN 派生 KEK 解包，AES-GCM 校验失败视为密码错误；
  /// - 旧版明文密钥 + PIN 凭据：先校验 PIN 哈希，再把旧密钥迁移为 PIN 包装。
  Future<List<int>> unlockWithPin(String pin) async {
    final config = await readConfig();
    if (config != null) {
      // 旧版本升级：数据仍为设备密钥包装，但已配置 PIN。
      // 校验 PIN 后用本次 PIN 重新包装，不再重新加密 Hive 数据。
      if (config.mode == HiveKeyMode.device) {
        if (!await _hasPinPending()) {
          throw StateError(tr('Hive 数据未使用 PIN 加密'));
        }
        final credential = await _credentials.read();
        if (credential == null || !await _verifyCredential(pin, credential)) {
          throw const WrongPinException();
        }
        final dek = await _unwrap(config, await _deviceKek());
        final salt = generatePinSalt();
        await _writeWrapped(
          dek,
          mode: HiveKeyMode.pin,
          kek: await _deriveKek(pin, salt, _iterations),
          salt: salt,
        );
        await _clearPinPending();
        _dataKey = dek;
        return dek;
      }
      final saltRaw = config.salt;
      if (saltRaw == null || saltRaw.isEmpty) {
        throw StateError(tr('缺少 Hive 密钥盐，无法解锁'));
      }
      final kek = await _deriveKek(
        pin,
        base64Decode(saltRaw),
        config.iterations,
      );
      final dek = await _unwrapAsPin(config, kek);
      _dataKey = dek;
      await _deleteQuietly(_legacyKeyName);
      return dek;
    }

    final legacy = await _readLegacyKey();
    if (legacy == null) {
      throw StateError(tr('没有可解锁的 Hive 数据密钥'));
    }
    final credential = await _credentials.read();
    if (credential == null) {
      throw StateError(tr('缺少 PIN 凭据，无法解锁'));
    }
    if (!await _verifyCredential(pin, credential)) {
      throw const WrongPinException();
    }

    final salt = generatePinSalt();
    await _writeWrapped(
      legacy,
      mode: HiveKeyMode.pin,
      kek: await _deriveKek(pin, salt, _iterations),
      salt: salt,
    );
    await _deleteQuietly(_legacyKeyName);
    _dataKey = legacy;
    return legacy;
  }

  /// 用当前 PIN 重新包装已解锁的 DEK（设置 / 修改 PIN）。
  Future<void> wrapWithPin(String pin) async {
    final dek = _requireDataKey();
    final salt = generatePinSalt();
    await _writeWrapped(
      dek,
      mode: HiveKeyMode.pin,
      kek: await _deriveKek(pin, salt, _iterations),
      salt: salt,
    );
    await _deleteQuietly(_legacyKeyName);
    await _clearPinPending();
  }

  /// 用设备密钥重新包装已解锁的 DEK（关闭 PIN / 清空数据）。
  Future<void> wrapWithDevice() async {
    final dek = _requireDataKey();
    await _writeWrapped(dek, mode: HiveKeyMode.device, kek: await _deviceKek());
    await _deleteQuietly(_legacyKeyName);
    await _clearPinPending();
  }

  Future<List<int>?> _readLegacyKey() async {
    final raw = await _storage.read(key: _legacyKeyName);
    if (raw == null || raw.isEmpty) return null;
    final decoded = base64Decode(raw);
    if (decoded.length != _keyLength) {
      throw StateError(tr('Hive 加密密钥长度异常（期望 {n} 字节）', {'n': _keyLength}));
    }
    return decoded;
  }

  Future<SecretKey> _deviceKek() async {
    final raw = await _storage.read(key: _deviceKekKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = base64Decode(raw);
      if (decoded.length != _keyLength) {
        throw StateError(tr('Hive 设备密钥长度异常（期望 {n} 字节）', {'n': _keyLength}));
      }
      return SecretKey(decoded);
    }
    final key = _randomBytes(_keyLength);
    await _storage.write(key: _deviceKekKey, value: base64Encode(key));
    return SecretKey(key);
  }

  Future<SecretKey> _deriveKek(
    String pin,
    List<int> salt,
    int iterations,
  ) async {
    final bytes = await derivePinHash(pin, salt, iterations: iterations);
    return SecretKey(bytes);
  }

  Future<void> _writeWrapped(
    List<int> dek, {
    required HiveKeyMode mode,
    required SecretKey kek,
    List<int>? salt,
  }) async {
    final box = await _aead.encrypt(
      dek,
      secretKey: kek,
      nonce: _randomBytes(_nonceLength),
    );
    final payload = <String, dynamic>{
      'version': _configVersion,
      'mode': mode.name,
      'iterations': _iterations,
      'salt': salt == null ? null : base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    await _storage.write(key: _configKey, value: jsonEncode(payload));
  }

  Future<List<int>> _unwrap(HiveKeyConfig config, SecretKey kek) {
    return _decrypt(config, kek);
  }

  Future<List<int>> _unwrapAsPin(HiveKeyConfig config, SecretKey kek) async {
    try {
      return await _decrypt(config, kek);
    } on SecretBoxAuthenticationError {
      throw const WrongPinException();
    }
  }

  Future<List<int>> _decrypt(HiveKeyConfig config, SecretKey kek) {
    return _aead.decrypt(
      SecretBox(
        base64Decode(config.cipherText),
        nonce: base64Decode(config.nonce),
        mac: Mac(base64Decode(config.mac)),
      ),
      secretKey: kek,
    );
  }

  Future<bool> _verifyCredential(String pin, PinCredential credential) async {
    if (credential.version != pinHashVersion) return false;
    try {
      final derived = await derivePinHash(pin, base64Decode(credential.salt));
      return constantTimeEquals(derived, base64Decode(credential.hash));
    } catch (_) {
      return false;
    }
  }

  List<int> _requireDataKey() {
    final key = _dataKey;
    if (key == null) {
      throw StateError(tr('Hive 密钥尚未解锁'));
    }
    return key;
  }

  List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  Future<void> _deleteQuietly(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // 旧密钥清理失败不影响当前会话，下次启动仍会尝试。
    }
  }
}
