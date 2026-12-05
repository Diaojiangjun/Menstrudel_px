import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/services/hive_key_store.dart';
import 'package:menstrudel/services/pin_credential_store.dart';
import 'package:menstrudel/utils/pin_hasher.dart';

import 'support/fake_secure_storage.dart';

void main() {
  group('Hive 密钥包装', () {
    test('首次启动生成密钥并用设备密钥包装', () async {
      final storage = FakeSecureStorage();
      final keyStore = HiveKeyStore(storage: storage, iterations: 1000);

      expect(await keyStore.resolveUnlockMode(), HiveUnlockMode.device);
      final key = await keyStore.unlockWithDevice();
      expect(key.length, 32);

      final config = await keyStore.readConfig();
      expect(config?.mode, HiveKeyMode.device);
    });

    test('设备模式重启后可解包出相同密钥', () async {
      final storage = FakeSecureStorage();
      final first = HiveKeyStore(storage: storage, iterations: 1000);
      final key = await first.unlockWithDevice();

      final second = HiveKeyStore(storage: storage, iterations: 1000);
      expect(await second.resolveUnlockMode(), HiveUnlockMode.device);
      expect(await second.unlockWithDevice(), equals(key));
    });

    test('设置 PIN 后需要 PIN 解锁，错误 PIN 被拒绝', () async {
      final storage = FakeSecureStorage();
      final first = HiveKeyStore(storage: storage, iterations: 1000);
      final key = await first.unlockWithDevice();
      await first.wrapWithPin('123456');

      final second = HiveKeyStore(storage: storage, iterations: 1000);
      expect(await second.resolveUnlockMode(), HiveUnlockMode.pin);

      await expectLater(
        second.unlockWithPin('654321'),
        throwsA(isA<WrongPinException>()),
      );
      expect(await second.unlockWithPin('123456'), equals(key));
    });

    test('旧版原始密钥 + PIN 凭据会迁移为 PIN 包装', () async {
      final storage = FakeSecureStorage();
      final legacyKey = List<int>.generate(32, (i) => i + 1);
      storage.values['zhixu.hive.key'] = base64Encode(legacyKey);

      final salt = generatePinSalt();
      final credentialStore = SecurePinCredentialStore(storage: storage);
      await credentialStore.write(
        PinCredential(
          salt: base64Encode(salt),
          // 凭据哈希固定使用 pinHashIterations，与包装 KEK 的迭代次数无关。
          hash: base64Encode(derivePinHashSync('246810', salt)),
        ),
      );

      final keyStore = HiveKeyStore(
        storage: storage,
        credentials: credentialStore,
        iterations: 1000,
      );
      expect(await keyStore.resolveUnlockMode(), HiveUnlockMode.pin);
      expect(await keyStore.unlockWithPin('246810'), equals(legacyKey));

      final config = await keyStore.readConfig();
      expect(config?.mode, HiveKeyMode.pin);
      expect(storage.values.containsKey('zhixu.hive.key'), isFalse);
    });

    test('设备包装 + PIN 待迁移标记会让下次启动要求 PIN', () async {
      final storage = FakeSecureStorage();
      final credentialStore = SecurePinCredentialStore(storage: storage);
      final salt = generatePinSalt();
      await credentialStore.write(
        PinCredential(
          salt: base64Encode(salt),
          hash: base64Encode(derivePinHashSync('135790', salt)),
        ),
      );

      final first = HiveKeyStore(
        storage: storage,
        credentials: credentialStore,
        iterations: 1000,
      );
      final key = await first.unlockWithDevice();
      await first.markPinPending();

      final second = HiveKeyStore(
        storage: storage,
        credentials: credentialStore,
        iterations: 1000,
      );
      expect(await second.resolveUnlockMode(), HiveUnlockMode.pin);
      expect(await second.unlockWithPin('135790'), equals(key));
      expect((await second.readConfig())?.mode, HiveKeyMode.pin);
    });

    test('旧版原始密钥无 PIN 时迁移为设备密钥包装', () async {
      final storage = FakeSecureStorage();
      final legacyKey = List<int>.generate(32, (i) => 255 - i);
      storage.values['zhixu.hive.key'] = base64Encode(legacyKey);

      final keyStore = HiveKeyStore(storage: storage, iterations: 1000);
      expect(await keyStore.resolveUnlockMode(), HiveUnlockMode.device);
      expect(await keyStore.unlockWithDevice(), equals(legacyKey));

      final config = await keyStore.readConfig();
      expect(config?.mode, HiveKeyMode.device);
      expect(storage.values.containsKey('zhixu.hive.key'), isFalse);
    });

    test('生物识别副本可在 PIN 模式下解包同一 DEK，关闭后失效', () async {
      final storage = FakeSecureStorage();
      final first = HiveKeyStore(storage: storage, iterations: 1000);
      final key = await first.unlockWithDevice();
      await first.wrapWithPin('123456');
      await first.enableBiometricWrap();
      expect(await first.hasBiometricWrap(), isTrue);

      // 冷启动：仍是 PIN 模式，但生物识别副本可独立解包。
      final second = HiveKeyStore(storage: storage, iterations: 1000);
      expect(await second.resolveUnlockMode(), HiveUnlockMode.pin);
      expect(await second.unlockWithBiometric(), equals(key));

      await second.clearBiometricWrap();
      expect(await second.hasBiometricWrap(), isFalse);
      await expectLater(
        second.unlockWithBiometric(),
        throwsA(isA<StateError>()),
      );
      // 删除副本不影响 PIN 解锁。
      expect(
        await HiveKeyStore(
          storage: storage,
          iterations: 1000,
        ).unlockWithPin('123456'),
        equals(key),
      );
    });

    test('未启用生物识别时 unlockWithBiometric 抛 StateError', () async {
      final storage = FakeSecureStorage();
      final keyStore = HiveKeyStore(storage: storage, iterations: 1000);
      await expectLater(
        keyStore.unlockWithBiometric(),
        throwsA(isA<StateError>()),
      );
    });

    test('clearVault 会同时清除生物识别副本', () async {
      final storage = FakeSecureStorage();
      final keyStore = HiveKeyStore(storage: storage, iterations: 1000);
      await keyStore.unlockWithDevice();
      await keyStore.enableBiometricWrap();
      expect(await keyStore.hasBiometricWrap(), isTrue);

      await keyStore.clearVault();
      expect(await keyStore.hasBiometricWrap(), isFalse);
    });
  });
}
