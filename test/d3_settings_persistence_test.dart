// D3 回归：个性化设置**不得被整体回落默认值**。
//
// 对应 QA 报告《知序-UI精修-QA报告-2026-12-04.md》D3 章节。
//
// D3 现象：真机上选好头像 / 调完个性化后，重启或经某些「读-改-写」路径，
// **全部个性化设置被重置为默认值、头像丢失**。
//
// 两条根因与对应修复（本文件逐条守护）：
//   A. `CycleSettings.fromJson` 对字段类型不容错 → 解析抛异常 →
//      `StorageService.getSettings()` 静默返回**全默认**对象 →
//      任何一次「读出来再整体写回」都会把用户偏好清零。
//      修复：逐字段容错（坏字段只坏自己）+ getSettings 解析失败打印警告。
//   B. 个性化页 / 头像页用**整份快照**整体回写 → 覆盖期间其它入口的写入。
//      修复：改用 `CycleService.patchSettings` —— 只写回自己关心的字段，
//      其余字段以存储中的最新值为准。
//
// 注：`test/qa_settings_fallback_test.dart` 已覆盖 A 的解析层容错；
// 本文件专注守护 **B（写入路径）** 与 **A 的端到端效果**，两者不重复。

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/models/personalization.dart';
import 'package:menstrudel/services/cycle_service.dart';
import 'package:menstrudel/services/storage_service.dart';

import 'support/test_hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // 统一走共享 helper：同一 isolate 内 Hive 只初始化一次（QA 报告 Q5）。
    await TestHive.init(prefix: 'zhixu_d3_');
  });

  tearDownAll(() async {
    TestHive.removeSecureStorageMock();
    await TestHive.dispose();
  });

  setUp(() async {
    // 每个用例从干净状态开始。
    TestHive.clearSecureStore();
    await StorageService().saveSettings(CycleSettings());
  });

  group('D3 · 解析层容错（根因 A）', () {
    test('单个坏字段不得拖垮整份设置，其余字段必须保真', () {
      final hostile = <String, dynamic>{
        'avatarId': 'mint',
        'accentTheme': 'lavender',
        'fontScale': 'large',
        'shapeStyle': 'round',
        'mythFeedback': <String, dynamic>{'k': 'not-an-int'},
        'lastFlowRate': 99, // 越界
      };

      final parsed = CycleSettings.fromJson(hostile);

      // 坏字段各自回落默认值。
      expect(parsed.mythFeedback, isEmpty, reason: '坏条目被丢弃');
      expect(parsed.lastFlowRate, isNull, reason: '越界枚举回落 null');
      // **好字段必须保住**（修复前整份对象被丢弃 → 全部回落默认）。
      expect(parsed.avatarId, 'mint');
      expect(parsed.accentTheme, 'lavender');
      expect(parsed.fontScale, 'large');
      expect(parsed.shapeStyle, 'round');
    });

    test('getSettings 遇到坏数据时仍能读回其它字段（不整体回落）', () async {
      // 直接把脏数据写回存储（绕过 toJson），模拟存储被污染。
      await StorageService().debugWriteRawSettings(
        jsonEncode(<String, dynamic>{
          'avatarId': 'mint',
          'accentTheme': 'lavender',
          'mythFeedback': <String, dynamic>{'k': 'not-an-int'},
        }),
      );

      final parsed = StorageService().getSettings();
      expect(parsed.avatarId, 'mint', reason: 'avatarId 必须保住');
      expect(parsed.accentTheme, 'lavender', reason: '强调色必须保住');
    });
  });

  group('D3 · 写入路径：只写回自己关心的字段（根因 B）', () {
    test('patchSettings 只改指定字段，其余字段保持存储中的最新值', () async {
      await StorageService().saveSettings(
        CycleSettings()
          ..avatarId = 'mint'
          ..accentTheme = 'rose'
          ..fontScale = 'standard'
          ..shapeStyle = 'standard'
          ..username = '小夏',
      );

      // 个性化页改强调色（只应写回 accentTheme）。
      await CycleService.instance.patchSettings(
        (stored) => stored.accentTheme = 'lavender',
      );

      final after = StorageService().getSettings();
      expect(after.accentTheme, 'lavender', reason: '强调色已更新');
      expect(after.avatarId, 'mint', reason: '头像不得被个性化页的整体写回抹掉');
      expect(after.username, '小夏', reason: '昵称同样不得被抹掉');
      expect(after.fontScale, 'standard');
      expect(after.shapeStyle, 'standard');
    });

    test('头像页写 avatarId 不得覆盖个性化四项', () async {
      await StorageService().saveSettings(
        CycleSettings()
          ..accentTheme = 'sage'
          ..fontScale = 'large'
          ..shapeStyle = 'round'
          ..homeModules = <String, bool>{'quickLog': false},
      );

      // 头像页只写 avatarId。
      await CycleService.instance.patchSettings(
        (stored) => stored.avatarId = 'forest',
      );

      final after = StorageService().getSettings();
      expect(after.avatarId, 'forest');
      expect(after.accentTheme, 'sage', reason: '强调色不得被覆盖');
      expect(after.fontScale, 'large', reason: '字号不得被覆盖');
      expect(after.shapeStyle, 'round', reason: '圆角不得被覆盖');
      expect(
        HomeModule.normalized(after.homeModules)['quickLog'],
        isFalse,
        reason: '首页模块开关不得被覆盖',
      );
    });

    test('两个入口交替写入互不覆盖（写入顺序无关）', () async {
      // ① 头像页写头像
      await CycleService.instance.patchSettings(
        (stored) => stored.avatarId = 'mint',
      );
      // ② 个性化页改强调色
      await CycleService.instance.patchSettings(
        (stored) => stored.accentTheme = 'periwinkle',
      );
      // ③ 头像页再改头像
      await CycleService.instance.patchSettings(
        (stored) => stored.avatarId = 'coral',
      );
      // ④ 个性化页再改字号
      await CycleService.instance.patchSettings(
        (stored) => stored.fontScale = 'large',
      );

      final after = StorageService().getSettings();
      expect(after.avatarId, 'coral');
      expect(after.accentTheme, 'periwinkle');
      expect(after.fontScale, 'large');
    });

    test('旧版本备份（缺 5 个新键）恢复后不丢 avatarId', () async {
      // 模拟旧备份：只有老字段。
      final legacy = <String, dynamic>{
        'defaultCycleLength': 30,
        'themeMode': 'dark',
        'avatarId': 'mint',
      };
      final restored = CycleSettings.fromJson(legacy);
      expect(restored.avatarId, 'mint');
      expect(restored.defaultCycleLength, 30);
      expect(restored.themeMode, 'dark');
      // 新字段回落默认。
      expect(restored.accentTheme, 'rose');
      expect(restored.fontScale, 'standard');
      expect(restored.shapeStyle, 'standard');
    });
  });
}
