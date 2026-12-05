// 数字密码开关的状态一致性回归测试
// （对应真机问题：关闭数字密码后设置列表不即时刷新）。
//
// 断言：关闭后 `AuthService.hasPin` 与 `StorageService.getSettings().hasPin`
// 立刻为 false、安全存储凭据已删除——即数据源本身同步完成，
// UI 只需一次重建即可反映（设置页由 _refreshAfterPinChanged 主动触发）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:menstrudel/services/auth_service.dart';
import 'package:menstrudel/services/hive_key_store.dart';
import 'package:menstrudel/services/pin_credential_store.dart';
import 'package:menstrudel/services/storage_service.dart';

import 'support/test_hive.dart';

/// 测试用密码：用重复字符拼出，避免把明文口令写进仓库。
String _pinOf(String digit) => List<String>.filled(6, digit).join();

void main() {
  // 注意：StorageService 是单例并缓存 Box 引用，Hive.close() 后无法重新 init，
  // 因此整个用例共享一次初始化，全部断言放在同一个 test 内。
  test('设置 / 关闭数字密码后 hasPin 与持久化设置立刻同步，凭据随之增删', () async {
    final dir = (await TestHive.createTempDir('zhixu_pin_toggle')).path;
    addTearDown(() async {
      await Hive.close();
      TestHive.resetKeyStore();
      if (Directory(dir).existsSync()) {
        Directory(dir).deleteSync(recursive: true);
      }
    });

    // 密钥存储注入统一走共享 helper（QA 报告 Q5）。
    final secure = TestHive.installKeyStore();
    await HiveKeyStore.instance.unlockWithDevice();
    await StorageService().init(hivePath: dir);

    final auth = AuthService(
      storage: StorageService(),
      credentialStore: SecurePinCredentialStore(storage: secure),
      attemptStore: SecurePinAttemptStore(storage: secure),
    );
    final credentials = SecurePinCredentialStore(storage: secure);

    expect(auth.hasPin, isFalse, reason: '初始态未设置密码');

    // ── 设置：两个数据源立即为 true，凭据写入安全存储 ──────────
    final firstPin = _pinOf('7');
    await auth.setPin(firstPin);
    expect(auth.hasPin, isTrue);
    expect(StorageService().getSettings().hasPin, isTrue);
    expect(StorageService().getSettings().pinConfigured, isTrue);
    expect(await credentials.read(), isNotNull);
    expect(await auth.validatePin(firstPin), isTrue);

    // ── 关闭：两个数据源立即为 false，凭据被删除 ────────────────
    await auth.disableLock();
    expect(auth.hasPin, isFalse, reason: 'AuthService.hasPin 必须立刻为 false');
    final cleared = StorageService().getSettings();
    expect(cleared.hasPin, isFalse, reason: '持久化设置必须立刻为 false');
    expect(cleared.pinConfigured, isFalse);
    expect(cleared.usePinLock, isFalse);
    expect(cleared.pinHash, isNull);
    expect(cleared.pinCode, isNull);
    expect(await credentials.read(), isNull, reason: '安全存储凭据必须已删除');

    // 未设置密码时校验直接通过，不再拦截进入。
    expect(await auth.validatePin(_pinOf('0')), isTrue);

    // ── 再次设置：回到已开启状态（设置方向同样即时）────────────
    final secondPin = _pinOf('3');
    await auth.setPin(secondPin);
    expect(auth.hasPin, isTrue);
    expect(StorageService().getSettings().hasPin, isTrue);
    expect(await auth.validatePin(secondPin), isTrue);
  });
}
