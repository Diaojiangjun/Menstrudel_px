// QA 独立复验：定位「设置整体回落默认值」的潜在触发路径（R6 头像丢失 / R5 个性化被重置）。
//
// 观察到的真机现象（QA 复验期间）：
//   个性化摘要从「强调色 矢车菊蓝 · 字体 大 · 圆角 圆润」变成
//   「强调色 玫瑰 · 字体 标准 · 圆角 标准」——**四项全部回到默认值**，
//   同时头像从「薄荷」回到默认「晨曦」。
//   「四项全部回默认值」正是 `CycleSettings()` 全新默认对象的特征。
//
// 本文件验证两条可能路径：
//   A. `CycleSettings.fromJson` 遇到**类型不符**的字段 → 抛异常 →
//      `StorageService.getSettings()` 的 catch 分支返回**默认对象** →
//      任何一次「读出来再整体写回」都会把用户偏好**全部抹掉**。
//   B. 个性化页用 initState 的**整份快照**整体回写 → 覆盖期间其它入口的写入。
//
// 两条路径都会导致「avatarId 被清空」。本文件给出可复现的最小输入。

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/models/personalization.dart';

void main() {
  group('路径 A · fromJson 对类型不符字段的容错', () {
    test('正常 JSON 往返：avatarId 与 5 个个性化字段完好', () {
      final s = CycleSettings()
        ..avatarId = 'mint'
        ..accentTheme = 'lavender'
        ..fontScale = 'large'
        ..shapeStyle = 'round'
        ..homeModules = HomeModule.defaultMap();
      final back = CycleSettings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(back.avatarId, 'mint');
      expect(back.accentTheme, 'lavender');
      expect(back.fontScale, 'large');
      expect(back.shapeStyle, 'round');
    });

    test('mythFeedback 值类型不是 int → fromJson **不抛**，仅该字段回落默认',
        () {
      // 【D3 成因 A · 已修复 2026-12-04】工程师把 fromJson 改为逐字段容错：
      // 任何单个字段的类型不符 / 越界都只让**该字段**回落默认值，
      // 绝不丢弃整份对象（否则一次坏字段就会清空用户的全部个性化偏好）。
      final hostile = <String, dynamic>{
        'avatarId': 'mint',
        'accentTheme': 'lavender',
        'fontScale': 'large',
        'shapeStyle': 'round',
        'mythFeedback': <String, dynamic>{'k': 'not-an-int'},
      };
      final parsed = CycleSettings.fromJson(hostile);
      expect(parsed.avatarId, 'mint',
          reason: '坏字段不得导致整份对象被丢弃（否则 avatarId/强调色全丢）');
      expect(parsed.accentTheme, 'lavender');
      expect(parsed.fontScale, 'large');
      expect(parsed.shapeStyle, 'round');
      expect(parsed.mythFeedback, isEmpty, reason: '仅该字段回落默认');
    });

    test('homeModules 值类型不是 bool → **不抛**（`v == true` 做了容错）', () {
      // homeModules 用 `v == true` 归一，非 bool 值不会抛 —— 这一项是安全的。
      final hostile = <String, dynamic>{
        'avatarId': 'mint',
        'homeModules': <String, dynamic>{'cycleCard': 'yes'},
      };
      final parsed = CycleSettings.fromJson(hostile);
      expect(parsed.avatarId, 'mint', reason: '不抛异常 → 字段保真');
      expect(HomeModule.normalized(parsed.homeModules)[HomeModule.cycleCard.key],
          isTrue, reason: 'cycleCard 仍被强制为 true');
    });

    test('lastFlowRate 越界 → fromJson **不抛**，仅该字段回落默认', () {
      final hostile = <String, dynamic>{
        'avatarId': 'mint',
        'lastFlowRate': 99, // 超出 FlowRate.values 长度
      };
      final parsed = CycleSettings.fromJson(hostile);
      expect(parsed.avatarId, 'mint', reason: '越界字段不得拖垮整份对象');
      expect(parsed.lastFlowRate, isNull, reason: '仅该字段回落默认值');
    });

    test('【已修复】坏字段不再导致整份设置回落默认 → avatarId 不再被清空', () {
      // 修复前：fromJson 抛异常 → getSettings() catch → 返回全新默认对象
      //          → 后续任何整体写回都会清空 avatarId + 全部个性化偏好。
      // 修复后：逐字段容错 → 坏字段只丢自己，其余字段（含 avatarId）完整保留。
      final raw = <String, dynamic>{
        'avatarId': 'mint',
        'accentTheme': 'lavender',
        'fontScale': 'large',
        'shapeStyle': 'round',
        'mythFeedback': <String, dynamic>{'k': 'not-an-int'},
      };

      final parsed = CycleSettings.fromJson(raw);
      expect(parsed.avatarId, 'mint', reason: 'avatarId 必须保留');
      expect(parsed.accentTheme, 'lavender');
      expect(parsed.fontScale, 'large');
      expect(parsed.shapeStyle, 'round');

      // 再把它整体写回存储 → 偏好仍然完好。
      final writtenBack = jsonEncode(parsed.toJson());
      final after = CycleSettings.fromJson(
        jsonDecode(writtenBack) as Map<String, dynamic>,
      );
      expect(after.avatarId, 'mint');
      expect(after.accentTheme, 'lavender');
      expect(after.fontScale, 'large');
    });
  });

  group('路径 B · 个性化页整份快照整体回写', () {
    test('快照回写会覆盖期间由其它入口写入的 avatarId', () {
      // ① 个性化页 initState 抓快照（此时还没选过头像）
      final draft = CycleSettings();

      // ② 期间头像选择页写入 avatarId
      final other = CycleSettings()..avatarId = 'mint';

      // ③ 个性化页任意一次改动 → 整体回写旧快照
      draft.accentTheme = 'lavender';

      // ④ 头像被旧快照抹掉
      final persisted = jsonDecode(jsonEncode(draft.toJson()))
          as Map<String, dynamic>;
      expect(persisted['avatarId'], isNull,
          reason: '个性化页的整份快照回写会抹掉期间写入的 avatarId');
      expect(other.avatarId, 'mint', reason: '对照：期间写入的值本身是正确的');
    });

    test('建议修法：只写回本页关心的 4 个字段，不覆盖 avatarId', () {
      final stored = CycleSettings()..avatarId = 'mint';

      // 正确做法：重新读存储，只改自己关心的字段。
      final fresh = stored;
      fresh
        ..accentTheme = 'lavender'
        ..fontScale = 'standard'
        ..shapeStyle = 'standard'
        ..homeModules = HomeModule.defaultMap();

      expect(fresh.avatarId, 'mint', reason: '重新读则不丢头像');
      expect(fresh.accentTheme, 'lavender');
    });
  });

  group('回归 · 默认对象的字段清单（用于确认「整体回落默认」的特征）', () {
    test('CycleSettings() 默认值与「个性化四项全默认」一致', () {
      final d = CycleSettings();
      expect(d.accentTheme, 'rose');
      expect(d.fontScale, 'standard');
      expect(d.shapeStyle, 'standard');
      expect(d.avatarId, isNull);
      expect(HomeModule.normalized(d.homeModules).values.every((v) => v), isTrue,
          reason: '默认 homeModules 归一化后全开');
    });
  });
}
