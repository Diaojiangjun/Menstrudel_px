import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import '../utils/pin_hasher.dart';
import '../utils/pin_lockout.dart';
import 'biometric_service.dart';
import 'hive_key_store.dart';
import 'pin_credential_store.dart';
import 'storage_service.dart';

/// 仅采用数字密码（PIN）解锁，不再使用生物识别。
///
/// PIN 凭据（salt / hash / version）与失败退避状态都保存在系统安全存储中；
/// Hive 只保留 `pinConfigured` 标记。Hive 数据密钥由 PIN 派生的 KEK 包装，
/// 因此启动时需要在打开 Hive 之前完成 PIN 校验。
class AuthService {
  final StorageService _storage;
  final PinCredentialStore _credentials;
  final PinAttemptStore _attempts;
  final BiometricAuthenticator _biometrics;

  /// 最近一次读取/写入的失败状态，供 UI 同步读取。
  int _failedAttempts = 0;
  int? _lockedUntilEpochMs;

  AuthService({
    StorageService? storage,
    PinCredentialStore? credentialStore,
    PinAttemptStore? attemptStore,
    BiometricAuthenticator? biometrics,
  }) : _storage = storage ?? StorageService(),
       _credentials = credentialStore ?? SecurePinCredentialStore(),
       _attempts = attemptStore ?? SecurePinAttemptStore(),
       _biometrics = biometrics ?? LocalBiometricAuthenticator();

  /// 当前连续失败次数（需先调用 [refreshAttempts] 或 [validatePin]）。
  int get failedAttempts => _failedAttempts;

  /// 距离解锁还剩多久；未锁定返回 [Duration.zero]。
  Duration get lockoutRemaining =>
      remainingPinLockout(_lockedUntilEpochMs, DateTime.now());

  bool get isLockedOut => lockoutRemaining > Duration.zero;

  bool get hasPin => _storage.getSettings().hasPin;

  bool get isLockConfigured => hasPin;

  /// 从安全存储刷新失败次数与锁定截止时间。
  Future<void> refreshAttempts() async {
    try {
      final state = await _attempts.read();
      _failedAttempts = state.failedAttempts;
      _lockedUntilEpochMs = state.lockedUntilEpochMs;
    } catch (e) {
      debugPrint('读取 PIN 失败状态失败: $e');
    }
  }

  /// 记录一次失败并写入安全存储。
  Future<void> registerFailure() async {
    _failedAttempts += 1;
    final lock = pinLockoutDuration(_failedAttempts);
    _lockedUntilEpochMs = lock > Duration.zero
        ? DateTime.now().add(lock).millisecondsSinceEpoch
        : null;
    try {
      await _attempts.write(
        PinAttemptState(
          failedAttempts: _failedAttempts,
          lockedUntilEpochMs: _lockedUntilEpochMs,
        ),
      );
    } catch (e) {
      debugPrint('PIN 失败计数写入失败: $e');
    }
  }

  /// 清空失败次数与锁定状态。
  Future<void> resetAttempts() async {
    _failedAttempts = 0;
    _lockedUntilEpochMs = null;
    try {
      await _attempts.reset();
    } catch (e) {
      debugPrint('PIN 失败计数重置失败: $e');
    }
  }

  /// 启动时对齐安全存储、Hive 标记与密钥包装状态。
  ///
  /// - 安全存储有凭据：`pinConfigured = true`，清理旧 Hive 凭据；
  /// - 安全存储为空但 Hive 有 hash/salt：迁移到安全存储；
  /// - 只有旧明文 pinCode：保留，首次验证成功后迁移；
  /// - 标记为已配置但无任何凭据：关闭 PIN；若 Hive 仍为 PIN 包装，
  ///   回退到设备密钥，避免下次启动要求一个无法验证的 PIN。
  Future<void> reconcile() async {
    final settings = _storage.getSettings();
    PinCredential? credential;
    try {
      credential = await _credentials.read();
    } catch (e) {
      // 安全存储暂时不可用时不要关闭 PIN，保留原状态等待下次启动重试。
      debugPrint('读取 PIN 安全存储失败: $e');
      return;
    }

    HiveKeyConfig? keyConfig;
    try {
      keyConfig = await HiveKeyStore.instance.readConfig();
    } catch (e) {
      debugPrint('读取 Hive 密钥配置失败: $e');
    }
    final vaultPinned = keyConfig?.mode == HiveKeyMode.pin;

    if (credential != null) {
      final hasLegacyCredential =
          (settings.pinHash?.isNotEmpty ?? false) ||
          (settings.pinCode?.isNotEmpty ?? false);
      // 安全存储有凭据但本机未标记已配置、没有旧凭据，且 Hive 也不依赖 PIN：
      // 可能是 iOS 卸载重装后 Keychain 残留，删除以避免被旧 PIN 锁住。
      if (!settings.pinConfigured && !hasLegacyCredential && !vaultPinned) {
        try {
          await _credentials.delete();
        } catch (e) {
          debugPrint('清理残留 PIN 凭据失败: $e');
        }
        return;
      }
      if (!settings.pinConfigured ||
          settings.pinCode != null ||
          settings.pinSalt != null ||
          settings.pinHash != null ||
          settings.pinVersion != null) {
        settings
          ..pinConfigured = true
          ..pinCode = null
          ..pinSalt = null
          ..pinHash = null
          ..pinVersion = null;
        await _storage.saveSettings(settings);
      }
      if (!vaultPinned && keyConfig != null) {
        // 已配置 PIN 但数据密钥仍是设备包装：下次启动要求 PIN 并完成迁移。
        try {
          await HiveKeyStore.instance.markPinPending();
        } catch (e) {
          debugPrint('标记 PIN 密钥迁移状态失败: $e');
        }
      }
      return;
    }

    final salt = settings.pinSalt;
    final hash = settings.pinHash;
    if (salt != null && salt.isNotEmpty && hash != null && hash.isNotEmpty) {
      try {
        await _credentials.write(
          PinCredential(
            salt: salt,
            hash: hash,
            version: settings.pinVersion ?? pinHashVersion,
          ),
        );
        settings
          ..pinConfigured = true
          ..pinCode = null
          ..pinSalt = null
          ..pinHash = null
          ..pinVersion = null;
        await _storage.saveSettings(settings);
        if (keyConfig != null && keyConfig.mode == HiveKeyMode.device) {
          // 凭据已就绪但数据密钥仍为设备包装：下次启动要求 PIN 并完成迁移。
          try {
            await HiveKeyStore.instance.markPinPending();
          } catch (e) {
            debugPrint('标记 PIN 密钥迁移状态失败: $e');
          }
        }
      } catch (e) {
        debugPrint('PIN 凭据迁移到安全存储失败: $e');
      }
      return;
    }

    // 旧版明文 PIN：等待首次成功验证后再迁移。
    if (settings.pinCode != null && settings.pinCode!.isNotEmpty) {
      if (!settings.pinConfigured) {
        settings.pinConfigured = true;
        await _storage.saveSettings(settings);
      }
      return;
    }

    if (settings.pinConfigured) {
      settings
        ..pinConfigured = false
        ..pinFailedAttempts = 0
        ..pinLockedUntilEpochMs = null;
      await _storage.saveSettings(settings);
    }
    await resetAttempts();

    // 凭据已丢失但数据仍是 PIN 包装：回退到设备密钥。
    if (vaultPinned) {
      try {
        await HiveKeyStore.instance.wrapWithDevice();
      } catch (e) {
        debugPrint('Hive 密钥回退到设备密钥失败: $e');
      }
    }
  }

  /// 设备是否支持并已录入生物识别。
  Future<bool> isBiometricAvailable() => _biometrics.isAvailable();

  /// 开启生物识别解锁。
  ///
  /// 前提：已设置数字密码（PIN 始终兜底）、当前数据密钥已解锁、
  /// 设备支持并已录入指纹 / 面容；开启时会先验证一次生物识别。
  Future<bool> enableBiometricUnlock() async {
    if (!hasPin) return false;
    if (!await _biometrics.isAvailable()) return false;
    if (!HiveKeyStore.instance.isUnlocked) return false;
    if (!await _biometrics.authenticate(reason: tr('开启生物识别解锁'))) return false;
    try {
      await HiveKeyStore.instance.enableBiometricWrap();
    } catch (e) {
      debugPrint('启用生物识别密钥包装失败: $e');
      return false;
    }
    final settings = _storage.getSettings();
    settings.biometricLockEnabled = true;
    await _storage.saveSettings(settings);
    return true;
  }

  /// 关闭生物识别解锁：删除 DEK 副本，PIN 仍可正常解锁。
  Future<void> disableBiometricUnlock() async {
    await HiveKeyStore.instance.clearBiometricWrap();
    final settings = _storage.getSettings();
    if (settings.biometricLockEnabled) {
      settings.biometricLockEnabled = false;
      await _storage.saveSettings(settings);
    }
  }

  /// 生物识别解锁。
  ///
  /// [bootstrap] 为 true 时处于冷启动锁屏：此时 Hive 尚未打开、读不到设置，
  /// 以安全存储中的「生物识别 DEK 副本」是否存在作为开关依据。
  Future<bool> unlockWithBiometrics({bool bootstrap = false}) async {
    if (!bootstrap) {
      final settings = _storage.getSettings();
      if (!settings.hasPin || !settings.biometricLockEnabled) return false;
      if (!await HiveKeyStore.instance.hasBiometricWrap()) return false;
    } else {
      if (!await HiveKeyStore.instance.hasBiometricWrap()) return false;
    }
    if (!await _biometrics.isAvailable()) return false;
    if (!await _biometrics.authenticate(reason: tr('解锁知序'))) return false;
    try {
      if (!HiveKeyStore.instance.isUnlocked) {
        await HiveKeyStore.instance.unlockWithBiometric();
      }
    } catch (e) {
      debugPrint('生物识别解包数据密钥失败: $e');
      return false;
    }
    await resetAttempts();
    return true;
  }

  /// 启动时对齐生物识别状态，避免「开关开着但密钥副本已丢失」。
  Future<void> reconcileBiometric() async {
    final settings = _storage.getSettings();
    final hasWrap = await HiveKeyStore.instance.hasBiometricWrap();
    final shouldEnable =
        settings.biometricLockEnabled && settings.hasPin && hasWrap;
    if (!shouldEnable && hasWrap) {
      await HiveKeyStore.instance.clearBiometricWrap();
    }
    if (settings.biometricLockEnabled != shouldEnable) {
      settings.biometricLockEnabled = shouldEnable;
      await _storage.saveSettings(settings);
    }
  }

  /// 验证 PIN。未设置 PIN 时直接通过（用于“跳过设置”场景）。
  ///
  /// 连续失败达到阈值后会按 `pin_lockout.dart` 的策略退避；
  /// 锁定期间直接返回 `false`，不执行哈希计算。
  Future<bool> validatePin(String input) async {
    final settings = _storage.getSettings();
    if (!settings.hasPin) return true;
    await refreshAttempts();
    if (isLockedOut) return false;

    PinCredential? credential;
    try {
      credential = await _credentials.read();
    } catch (e) {
      debugPrint('读取 PIN 安全存储失败: $e');
    }

    if (credential == null) {
      // 未迁移的 Hive hash：尽力迁移，但即使迁移失败也允许本次校验。
      final salt = settings.pinSalt;
      final hash = settings.pinHash;
      if (salt != null && salt.isNotEmpty && hash != null && hash.isNotEmpty) {
        credential = PinCredential(
          salt: salt,
          hash: hash,
          version: settings.pinVersion ?? pinHashVersion,
        );
        try {
          await _credentials.write(credential);
          settings
            ..pinConfigured = true
            ..pinCode = null
            ..pinSalt = null
            ..pinHash = null
            ..pinVersion = null;
          await _storage.saveSettings(settings);
        } catch (e) {
          debugPrint('PIN 凭据迁移失败: $e');
        }
      }
    }

    var ok = false;
    var usedLegacy = false;
    if (credential != null) {
      if (credential.version == pinHashVersion) {
        try {
          final derived = await derivePinHash(
            input,
            base64Decode(credential.salt),
          );
          ok = constantTimeEquals(derived, base64Decode(credential.hash));
        } catch (_) {
          ok = false;
        }
      }
    } else {
      final legacy = settings.pinCode;
      if (legacy != null && legacy.isNotEmpty) {
        usedLegacy = true;
        ok = legacy == input;
      }
    }

    if (!ok) {
      await registerFailure();
      return false;
    }

    await resetAttempts();

    // 校验通过后，如果 Hive 仍是设备密钥包装，则用本次 PIN 重新包装（迁移/修复）。
    if (credential != null) {
      try {
        final config = await HiveKeyStore.instance.readConfig();
        if (config != null && config.mode == HiveKeyMode.device) {
          await HiveKeyStore.instance.wrapWithPin(input);
        }
      } catch (e) {
        debugPrint('Hive 密钥重新包装失败: $e');
      }
    }

    if (usedLegacy) {
      // 迁移失败不应阻断本次登录，下次验证时会再次尝试。
      try {
        await setPin(input);
      } catch (e) {
        debugPrint('PIN 迁移失败: $e');
      }
    }
    return true;
  }

  Future<void> setPin(String pin) async {
    final salt = generatePinSalt();
    final hash = await derivePinHash(pin, salt);

    PinCredential? previous;
    try {
      previous = await _credentials.read();
    } catch (_) {
      previous = null;
    }

    await _credentials.write(
      PinCredential(
        salt: base64Encode(salt),
        hash: base64Encode(hash),
        version: pinHashVersion,
      ),
    );

    try {
      await HiveKeyStore.instance.wrapWithPin(pin);
    } catch (e) {
      // 重新包装失败时恢复原凭据，避免凭据与数据密钥包装方式不一致。
      try {
        if (previous != null) {
          await _credentials.write(previous);
        } else {
          await _credentials.delete();
        }
      } catch (rollbackError) {
        debugPrint('PIN 凭据回滚失败: $rollbackError');
      }
      rethrow;
    }

    final settings = _storage.getSettings();
    settings
      ..pinConfigured = true
      ..pinSalt = null
      ..pinHash = null
      ..pinVersion = null
      ..pinCode = null
      ..pinFailedAttempts = 0
      ..pinLockedUntilEpochMs = null
      ..usePinLock = true;
    await _storage.saveSettings(settings);
    await resetAttempts();
  }

  Future<void> disableLock() async {
    // 先把 DEK 改回设备密钥包装，成功后再删除 PIN 凭据。
    await HiveKeyStore.instance.wrapWithDevice();
    await HiveKeyStore.instance.clearBiometricWrap();
    await _credentials.delete();

    final settings = _storage.getSettings();
    settings
      ..pinConfigured = false
      ..biometricLockEnabled = false
      ..pinCode = null
      ..pinSalt = null
      ..pinHash = null
      ..pinVersion = null
      ..pinFailedAttempts = 0
      ..pinLockedUntilEpochMs = null
      ..usePinLock = false;
    await _storage.saveSettings(settings);
    await resetAttempts();
  }

  /// 仅删除安全存储中的凭据与失败状态（清空全部数据时使用）。
  Future<void> clearCredentials() async {
    try {
      await _credentials.delete();
    } catch (e) {
      debugPrint('删除 PIN 凭据失败: $e');
    }
    try {
      await HiveKeyStore.instance.clearBiometricWrap();
    } catch (e) {
      debugPrint('删除生物识别密钥副本失败: $e');
    }
    await resetAttempts();
  }
}
