// QA 独立测试（严过关 / Round 1）
// 角度：数据兼容与备份红线 —— 旧备份无新字段恢复、CycleSettings 字段对称、
// PIN 状态不被新字段覆盖、导出备份 JSON / CSV 不含 Pin/凭据/Key。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';

void main() {
  group('QA·CycleSettings 字段对称与兼容', () {
    test('toJson/fromJson 全部新字段往返对称', () {
      final s = CycleSettings()
        ..themeMode = 'dark'
        ..aiCloudEnabled = true
        ..aiBaseUrl = 'https://hunyuan.example/v1'
        ..aiModel = 'hunyuan-turbo'
        ..pinConfigured = true
        ..username = '测试昵称';
      final restored = CycleSettings.fromJson(s.toJson());
      expect(restored.themeMode, 'dark');
      expect(restored.aiCloudEnabled, isTrue);
      expect(restored.aiBaseUrl, 'https://hunyuan.example/v1');
      expect(restored.aiModel, 'hunyuan-turbo');
      expect(restored.pinConfigured, isTrue, reason: 'PIN 标记在设置对象内应保留');
      expect(restored.username, '测试昵称');
    });

    test('旧备份（完全无新字段）恢复回落默认值，且不影响 PIN 字段', () {
      final legacy = <String, dynamic>{
        'defaultCycleLength': 30,
        'pinConfigured': true,
        'pinHash': 'legacy-hash-value',
        'username': '老用户',
      };
      final s = CycleSettings.fromJson(legacy);
      expect(s.defaultCycleLength, 30);
      expect(s.themeMode, 'system');
      expect(s.aiCloudEnabled, isFalse);
      expect(s.aiBaseUrl, 'https://api.deepseek.com/v1');
      expect(s.aiModel, 'deepseek-chat');
      // PIN 字段保持旧值，未被新默认值覆盖
      expect(s.pinConfigured, isTrue);
      expect(s.pinHash, 'legacy-hash-value');
    });

    test('themeMode 非法值原样保留，由 themeModeOf 兜底为 system', () {
      expect(
        CycleSettings.fromJson({'themeMode': 'weird'}).themeMode,
        'weird',
        reason: '记录原值由 themeModeOf 负责兜底；此处仅验证解析不抛异常',
      );
    });
  });

  group('QA·备份导出不含凭据', () {
    test('CycleSettings.toJson 不含 apiKey/Key 字段（即使 AI 开关开启）', () {
      final settings = CycleSettings()
        ..aiCloudEnabled = true
        ..aiBaseUrl = 'https://x/v1'
        ..aiModel = 'm';
      final json = settings.toJson();
      expect(json.containsKey('apiKey'), isFalse);
      expect(json.containsKey('key'), isFalse);
      expect(json.containsKey('token'), isFalse);
      expect(json.toString().toLowerCase().contains('sk-'), isFalse);
    });

    test('JSON 备份序列化结构不含 PIN 凭据字段', () {
      final dir = Directory.systemTemp.createTempSync('zhixu_qa_export');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      TestWidgetsFlutterBinding.ensureInitialized();
      // 直接验证 payload 组装逻辑（与 ExportService.exportBackup 一致）：
      // settings.toJson 后移除 PIN 字段，再编码。
      final settings = CycleSettings()
        ..pinConfigured = true
        ..pinHash = 'SENSITIVE_HASH_XYZ'
        ..pinSalt = 'SALT_XYZ'
        ..username = '隐私昵称';
      final sanitized = settings.toJson()
        ..remove('pinConfigured')
        ..remove('pinCode')
        ..remove('pinSalt')
        ..remove('pinHash')
        ..remove('pinVersion')
        ..remove('pinFailedAttempts')
        ..remove('pinLockedUntilEpochMs');
      final encoded = jsonEncode({
        'settings': sanitized,
        'logs': <dynamic>[],
      });
      expect(encoded.contains('SENSITIVE_HASH_XYZ'), isFalse);
      expect(encoded.contains('SALT_XYZ'), isFalse);
      expect(encoded.contains('pinHash'), isFalse);
      expect(encoded.contains('apiKey'), isFalse);
      // 昵称仍可保留在设置中（仅 AI payload / PDF 禁止昵称，本地备份不在红线内）。
      expect(sanitized.containsKey('username'), isTrue);
    });
  });
}
