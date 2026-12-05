import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/export_service.dart';

CycleSettings _settings() => CycleSettings()
  ..username = '小知'
  ..avatarId = 'mint'
  ..appMode = 'tryingToConceive'
  ..pinConfigured = true;

List<DailyLog> _logs() => <DailyLog>[
  DailyLog(
    date: DateTime(2026, 12, 5),
    flow: FlowRate.medium,
    symptoms: const <String>{'腹痛'},
    bbt: 36.6,
    lhTest: LhTest.peak,
  ),
];

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('zhixu_enc_backup_');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('加密备份可完整往返，文件内无明文与 PIN 凭据', () async {
    final file = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'backup-pass',
      dir: dir,
    );

    expect(file.path.endsWith('.zhixu'), isTrue);
    final raw = await file.readAsString();
    expect(raw, contains(ExportService.encryptedFormat));
    expect(raw.contains('小知'), isFalse);
    expect(raw.contains('腹痛'), isFalse);
    expect(raw.contains('backup-pass'), isFalse);

    final (settings, logs) = await ExportService.importEncryptedBackup(
      file,
      'backup-pass',
    );
    expect(settings.username, '小知');
    expect(settings.avatarId, 'mint');
    expect(settings.appMode, 'tryingToConceive');
    // PIN 凭据属于设备安全存储，不随备份恢复。
    expect(settings.pinConfigured, isFalse);
    expect(logs, hasLength(1));
    expect(logs.single.bbt, 36.6);
    expect(logs.single.lhTest, LhTest.peak);
    expect(logs.single.symptoms, contains('腹痛'));
    expect(logs.single.date, DateTime(2026, 12, 5));
  });

  test('密码错误时拒绝恢复', () async {
    final file = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'backup-pass',
      dir: dir,
    );

    await expectLater(
      ExportService.importEncryptedBackup(file, 'wrong-pass'),
      throwsA(isA<FormatException>()),
    );
  });

  test('文件被篡改时拒绝恢复', () async {
    final file = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'backup-pass',
      dir: dir,
    );
    final envelope =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final cipher = base64Decode(envelope['cipherText'] as String);
    cipher[cipher.length - 1] = cipher.last ^ 0xFF;
    envelope['cipherText'] = base64Encode(cipher);
    await file.writeAsString(jsonEncode(envelope));

    await expectLater(
      ExportService.importEncryptedBackup(file, 'backup-pass'),
      throwsA(isA<FormatException>()),
    );
  });

  test('明文备份入口拒绝加密文件', () async {
    final file = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'backup-pass',
      dir: dir,
    );

    await expectLater(
      ExportService.importBackup(file),
      throwsA(isA<FormatException>()),
    );
  });

  test('空密码导出被拒绝', () async {
    await expectLater(
      ExportService.exportEncryptedBackup(_logs(), _settings(), '', dir: dir),
      throwsA(isA<ArgumentError>()),
    );
  });
}
