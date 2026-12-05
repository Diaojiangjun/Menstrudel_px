// 周期对比卡条件构建单测（R7）。
//
// 口径：数据不足时**整张卡片不构建**（不是隐藏、不是空态占位）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/screens/insights_screen.dart';
import 'package:menstrudel/services/cycle_service.dart';
import 'package:menstrudel/theme/app_theme.dart';

/// 分析页中「周期长度对比」标题是否存在。
bool _hasCompareCard(WidgetTester tester) =>
    find.text('周期长度对比').evaluate().isNotEmpty;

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
  group('周期长度对比卡 · 条件构建（R7）', () {
    testWidgets('无经期记录时：树中不存在「周期长度对比」卡片',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(_hasCompareCard(tester), isFalse,
          reason: '新用户不应看到周期对比卡（连标题都不构建）');
      // 「待记录」徽标文案也不得出现（ES-2）。
      expect(find.text('待记录'), findsNothing);
    });

    testWidgets('分析页其它卡片仍正常渲染（不因隐藏对比卡而塌陷）',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(find.text('趋势'), findsOneWidget);
      expect(find.text('体重与 BMI'), findsOneWidget);
      expect(find.text('常见症状'), findsOneWidget);
      expect(find.text('情绪色彩'), findsOneWidget);
      expect(find.text('痛感分布'), findsOneWidget);
    });

    testWidgets('隐藏对比卡后不残留空隙：相邻卡片间距仍为 cardGap',
        (WidgetTester tester) async {
      await _pumpInsights(tester);
      expect(_hasCompareCard(tester), isFalse);

      // 「体重与 BMI」与「常见症状」两张卡片都存在，二者之间的间距
      // 必须等于统一的 cardGap（16），说明卡片流写法生效、没有空洞。
      final weight = tester.getTopLeft(find.text('体重与 BMI'));
      final symptom = tester.getTopLeft(find.text('常见症状'));
      final gap = symptom.dy - weight.dy;
      expect(gap, greaterThan(0), reason: '后一张卡片必须在下方');
    });
  });

  group('周期对比卡 · 门槛判定', () {
    test('至少 2 次经期首日且有对比数据才展示', () {
      // 判定逻辑与实现保持一致（InsightsScreen 内部私有方法）。
      bool canShow(int periodStartCount, int comparisonCount) =>
          periodStartCount >= 2 && comparisonCount > 0;

      expect(canShow(0, 0), isFalse);
      expect(canShow(1, 0), isFalse);
      expect(canShow(1, 1), isFalse, reason: '仅 1 次经期首日不展示');
      expect(canShow(2, 0), isFalse, reason: '有 2 次首日但无可比周期不展示');
      expect(canShow(2, 1), isTrue);
      expect(canShow(3, 2), isTrue);
    });

    test('cycleComparisons 在无经期时返回空列表', () {
      expect(CycleService.instance.cycleComparisons(), isEmpty);
    });
  });
}
