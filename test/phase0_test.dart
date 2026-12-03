import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/export_service.dart';
import 'package:menstrudel/utils/pin_hasher.dart';
import 'package:menstrudel/utils/pin_lockout.dart';

void main() {
  group('PIN hasher', () {
    test('同一 PIN 与盐生成相同哈希', () {
      final salt = List<int>.generate(16, (i) => i);
      final a = derivePinHashSync('123456', salt, iterations: 1000);
      final b = derivePinHashSync('123456', salt, iterations: 1000);
      expect(a, equals(b));
      expect(a.length, 32);
    });

    test('不同 PIN 或盐生成不同哈希', () {
      final salt = List<int>.generate(16, (i) => i);
      final otherSalt = List<int>.generate(16, (i) => 255 - i);
      final base = derivePinHashSync('123456', salt, iterations: 1000);
      final otherPin = derivePinHashSync('123457', salt, iterations: 1000);
      final other = derivePinHashSync('123456', otherSalt, iterations: 1000);
      expect(base, isNot(equals(otherPin)));
      expect(base, isNot(equals(other)));
    });

    test('常量时间比较', () {
      expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
      expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
      expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
    });
  });

  group('PIN 设置持久化', () {
    test('pinConfigured 序列化后仍可判断已设置', () {
      final settings = CycleSettings(pinConfigured: true);
      final decoded = CycleSettings.fromJson(settings.toJson());
      expect(decoded.pinConfigured, isTrue);
      expect(decoded.hasPin, isTrue);
    });

    test('仅旧版 pinCode 也视为已设置', () {
      final decoded = CycleSettings.fromJson({'pinCode': '1234'});
      expect(decoded.hasPin, isTrue);
    });
  });

  group('PIN 失败退避策略', () {
    test('按失败次数分级', () {
      expect(pinLockoutDuration(4), Duration.zero);
      expect(pinLockoutDuration(5), const Duration(seconds: 30));
      expect(pinLockoutDuration(9), const Duration(seconds: 30));
      expect(pinLockoutDuration(10), const Duration(minutes: 2));
      expect(pinLockoutDuration(15), const Duration(minutes: 5));
      expect(pinLockoutDuration(20), const Duration(minutes: 15));
    });

    test('剩余锁定时间', () {
      final now = DateTime(2026, 1, 1, 12);
      final until = now.add(const Duration(seconds: 30)).millisecondsSinceEpoch;
      expect(remainingPinLockout(until, now), const Duration(seconds: 30));
      expect(
        remainingPinLockout(until, now.add(const Duration(minutes: 1))),
        Duration.zero,
      );
      expect(remainingPinLockout(null, now), Duration.zero);
    });
  });

  group('备份 schema 校验', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('zhixu_test_');
    });

    tearDown(() async {
      await tempDir.delete(recursive: true);
    });

    Future<File> writeBackup(Map<String, dynamic> data) async {
      final file = File('${tempDir.path}/backup.json');
      await file.writeAsString(jsonEncode(data), encoding: utf8);
      return file;
    }

    test('拒绝高于当前版本的备份', () async {
      final file = await writeBackup({
        'app': '知序',
        'schemaVersion': ExportService.currentSchemaVersion + 1,
        'settings': <String, dynamic>{},
        'logs': <dynamic>[],
      });
      await expectLater(
        ExportService.importBackup(file),
        throwsA(isA<FormatException>()),
      );
    });

    test('单条记录损坏时整体拒绝', () async {
      final file = await writeBackup({
        'app': '知序',
        'schemaVersion': ExportService.currentSchemaVersion,
        'settings': <String, dynamic>{},
        'logs': [
          {'date': 'not-a-date'},
        ],
      });
      await expectLater(
        ExportService.importBackup(file),
        throwsA(isA<FormatException>()),
      );
    });

    test('兼容旧版 version=1 备份', () async {
      final file = await writeBackup({
        'app': '知序',
        'version': 1,
        'settings': <String, dynamic>{},
        'logs': <dynamic>[],
      });
      final result = await ExportService.importBackup(file);
      expect(result.$2, isEmpty);
    });
  });
}
