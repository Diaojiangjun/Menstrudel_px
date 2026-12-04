import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:menstrudel/services/auth_service.dart';
import 'package:menstrudel/services/hive_key_store.dart';
import 'package:menstrudel/services/pin_credential_store.dart';
import 'package:menstrudel/services/storage_service.dart';

import 'support/fake_secure_storage.dart';

/// 复刻 2026-08 版（提交 356f964）的落盘状态：
/// Hive 用**未加密**的 `dailyLogs` / `settings` 两个 Box，
/// PIN 以**明文**存放在 settings 里，Hive 无加密密钥概念。
Future<void> _writeLegacyAugustState(String dir) async {
  Hive.init(dir);
  final logs = await Hive.openBox<String>('dailyLogs');
  final settings = await Hive.openBox<String>('settings');

  await logs.put(
    '2026-11-20',
    jsonEncode({
      'date': '2026-11-20T00:00:00.000',
      'flow': 2,
      'painLevel': 1,
      'moods': ['平静'],
      'symptoms': ['腹痛'],
      'weight': 52.5,
      'note': '旧版写入的记录',
      'createdAt': '2026-11-20T00:00:00.000',
    }),
  );
  await settings.put(
    'settings',
    jsonEncode({
      'defaultCycleLength': 30,
      'defaultPeriodLength': 5,
      'usePinLock': true,
      'pinCode': '1234',
      'username': '小知',
      'onboardingDone': true,
    }),
  );
  await logs.close();
  await settings.close();
}

void main() {
  test('8月明文版升级：旧 Box 迁移进加密 Box，旧 PIN 仍可解锁，数据不丢', () async {
    final dir = Directory.systemTemp.createTempSync('zhixu_upgrade').path;
    addTearDown(() async {
      await Hive.close();
      HiveKeyStore.debugInstance = null;
      if (Directory(dir).existsSync()) {
        Directory(dir).deleteSync(recursive: true);
      }
    });

    // ── 升级前：8 月版明文状态 ───────────────────────────────
    await _writeLegacyAugustState(dir);

    // ── 升级后：12 月版启动流程 ───────────────────────────────
    final secure = FakeSecureStorage();
    HiveKeyStore.debugInstance = HiveKeyStore(
      storage: secure,
      credentials: SecurePinCredentialStore(storage: secure),
      iterations: 1000,
    );
    final auth = AuthService(
      storage: StorageService(),
      credentialStore: SecurePinCredentialStore(storage: secure),
      attemptStore: SecurePinAttemptStore(storage: secure),
    );

    // 设备密钥解锁 → 打开加密 Box → 迁移旧 Box
    await StorageService().init(hivePath: dir);
    final storage = StorageService();

    // 1) 旧数据完整迁移到加密 Box
    final logs = storage.getAllLogs();
    expect(logs.length, 1);
    expect(logs.first.note, '旧版写入的记录');
    expect(logs.first.symptoms, contains('腹痛'));
    expect(storage.getLog(DateTime(2026, 11, 20))?.weight, 52.5);

    // 2) 旧 Box 已删除，避免重复读取与明文残留
    expect(await Hive.boxExists('dailyLogs'), isFalse);
    expect(await Hive.boxExists('settings'), isFalse);

    // 3) 旧偏好设置保留
    final settings = storage.getSettings();
    expect(settings.username, '小知');
    expect(settings.defaultCycleLength, 30);

    // 4) reconcile 识别出旧版明文 PIN 并标记为已配置
    await auth.reconcile();
    expect(storage.getSettings().hasPin, isTrue);
    expect(storage.getSettings().pinConfigured, isTrue);

    // 5) 旧明文 PIN 仍然可以解锁（4 位历史密码兼容）
    expect(await auth.validatePin('1234'), isTrue);
    expect(await auth.validatePin('9999'), isFalse);

    // 6) 校验通过后凭据升级为安全存储中的哈希，Hive 不再保留明文 PIN
    final credential = await SecurePinCredentialStore(storage: secure).read();
    expect(credential, isNotNull);
    expect(credential!.hash, isNot('1234'));
    expect(storage.getSettings().pinCode, isNull);
  });
}
