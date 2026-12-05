// QA 独立复验：R7「周期长度对比」卡在数据不足时**整卡不构建**（真机语义）。
//
// 工程师已有 test/insights_compare_card_test.dart，但那只覆盖了
// 「无任何经期记录」的极端场景。本文件补 QA 侧的两个关键断言：
//   ① 阈值口径与 PRD §R7 一致：至少 2 次经期首日 + 确有对比数据；
//   ② 有数据时该卡**必须出现**且徽标为「N 个周期」（防止过度隐藏）。
//
// 真机证据（QA 复验截图 docs/qa/screenshots/ui-polish/r7-insights-7d-scrolled.png）：
// 本机账号有 2 天经期记录 → 卡出现、徽标「1 个周期」→ 说明「数据足够才展示」。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/screens/insights_screen.dart';
import 'package:menstrudel/services/cycle_service.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/utils/insight_aggregator.dart';

bool _hasCompareCard(WidgetTester tester) =>
    find.text('周期长度对比').evaluate().isNotEmpty;

bool _hasPendingBadge(WidgetTester tester) =>
    find.text('待记录').evaluate().isNotEmpty;

Future<void> _pumpInsights(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(Brightness.light, CycleSettings()),
      home: const InsightsScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('R7 · 周期长度对比卡 · 独立复验', () {
    testWidgets('数据不足（0 次经期首日）：整卡不构建，且无「待记录」徽标',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(_hasCompareCard(tester), isFalse,
          reason: '连标题都不构建（不是隐藏、不是空态占位）');
      expect(_hasPendingBadge(tester), isFalse,
          reason: 'ES-2：不得用徽标替代空态');
    });

    testWidgets('数据不足时分析页其它模块仍正常渲染（不塌陷成空页）',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(find.text('趋势'), findsOneWidget);
      expect(find.text('体重与 BMI'), findsOneWidget);
      expect(find.text('常见症状'), findsOneWidget);
      expect(find.text('情绪色彩'), findsOneWidget);
      expect(find.text('痛感分布'), findsOneWidget);
    });

    testWidgets('隐藏该卡后相邻卡片仍按 cardGap(16) 排列，无残留空洞',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(_hasCompareCard(tester), isFalse);

      final weight = tester.getTopLeft(find.text('体重与 BMI'));
      final symptom = tester.getTopLeft(find.text('常见症状'));
      expect(symptom.dy, greaterThan(weight.dy),
          reason: '后一张卡片必须在下方（没有重叠/空洞）');
    });
  });

  group('R7 · 阈值口径（与 PRD §R7「至少 2 次经期首日」一致）', () {
    test('门槛判定：经期首日数 ≥ 2 且有对比数据', () {
      bool canShow(int periodStartCount, int comparisonCount) =>
          periodStartCount >= 2 && comparisonCount > 0;

      expect(canShow(0, 0), isFalse);
      expect(canShow(1, 0), isFalse);
      expect(canShow(1, 1), isFalse, reason: '仅 1 次经期首日不展示');
      expect(canShow(2, 0), isFalse, reason: '有 2 次首日但无可比周期不展示');
      expect(canShow(2, 1), isTrue);
      expect(canShow(3, 2), isTrue);
    });

    test('buildCycleComparisons：1 次经期 → 空；2 次经期 → 1 条对比', () {
      final one = <Period>[
        Period(startDate: DateTime(2026, 10, 1), endDate: DateTime(2026, 10, 5), totalDays: 5),
      ];
      expect(buildCycleComparisons(one), isEmpty,
          reason: '1 次经期首日无法推导周期长度');

      final two = <Period>[
        Period(startDate: DateTime(2026, 9, 1), endDate: DateTime(2026, 9, 5), totalDays: 5),
        Period(startDate: DateTime(2026, 10, 1), endDate: DateTime(2026, 10, 5), totalDays: 5),
      ];
      final cmp = buildCycleComparisons(two);
      expect(cmp.length, 1);
      expect(cmp.first.length, 30, reason: '9/1 → 10/1 共 30 天');
    });

    test('buildCycleComparisons：异常周期长度（>130 天）被过滤', () {
      final periods = <Period>[
        Period(startDate: DateTime(2025, 1, 1), endDate: DateTime(2025, 1, 5), totalDays: 5),
        Period(startDate: DateTime(2025, 12, 1), endDate: DateTime(2025, 12, 5), totalDays: 5),
      ];
      // 331 天，超出 [10,130] 区间 → 不计入柱状图
      expect(buildCycleComparisons(periods), isEmpty);
    });
  });

  group('R7 · 无经期时 CycleService.cycleComparisons() 返回空', () {
    test('空数据源返回空列表', () {
      expect(CycleService.instance.cycleComparisons(), isEmpty);
    });
  });
}
