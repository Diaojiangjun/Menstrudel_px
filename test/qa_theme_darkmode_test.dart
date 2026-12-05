// QA 独立测试（严过关 / Round 1）
// 角度：深色模式与动效 —— 独立核对深色配色对比度、AppColors.of 语义、
// 主题即时 rebuild、减少动态时动效降级、启动解锁页 Hive 未开不报错。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/storage_service.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/widgets/animations.dart';

/// 计算两个颜色的 WCAG 对比度（1..21）。
double _contrast(Color a, Color b) {
  double lumOf(Color c) {
    double ch(int v) {
      final s = v / 255.0;
      return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * ch((c.r * 255).round()) +
        0.7152 * ch((c.g * 255).round()) +
        0.0722 * ch((c.b * 255).round());
  }

  final l1 = lumOf(a);
  final l2 = lumOf(b);
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('QA·深色配色对比度', () {
    test('深色正文/次要文字在深色背景与卡片上对比度 >= 4.5', () {
      final onPage = _contrast(AppColors.darkTextPrimary, AppColors.darkBgPage);
      final onCard = _contrast(AppColors.darkTextPrimary, AppColors.darkBgCard);
      final secondaryOnCard =
          _contrast(AppColors.darkTextSecondary, AppColors.darkBgCard);
      expect(onPage, greaterThanOrEqualTo(4.5), reason: '正文/页面对比度 $onPage');
      expect(onCard, greaterThanOrEqualTo(4.5), reason: '正文/卡片对比度 $onCard');
      expect(secondaryOnCard, greaterThanOrEqualTo(4.5),
          reason: '次要文字/卡片对比度 $secondaryOnCard');
    });

    test('浅色正文/次要文字在浅色卡片上对比度 >= 4.5', () {
      expect(_contrast(AppColors.textPrimary, AppColors.bgCard),
          greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.textSecondary, AppColors.bgCard),
          greaterThanOrEqualTo(4.5));
    });

    test('AppTheme.dark 关键 ThemeData 均取深色值', () {
      expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.darkBgPage);
      // M3 下 Card 组件读 cardTheme.color，colorScheme.surface 为语义表面色；
      // 二者都应解析为深色卡片色（ThemeData.cardColor 是遗留 getter，不作为渲染依据）。
      expect(AppTheme.dark.cardTheme.color, AppColors.darkBgCard);
      expect(AppTheme.dark.appBarTheme.backgroundColor, AppColors.darkBgPage);
      expect(AppTheme.dark.colorScheme.surface, AppColors.darkBgCard);
      expect(
        AppTheme.dark.textTheme.bodyLarge?.color,
        AppColors.darkTextPrimary,
      );
    });

    testWidgets('AppColors.of 在深色/浅色 Theme 下返回对应调色板',
        (WidgetTester tester) async {
      Color? darkPrimary;
      Color? lightPrimary;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: Builder(builder: (context) {
          darkPrimary = AppColors.of(context).textPrimary;
          return const SizedBox.shrink();
        }),
      ));
      await tester.pumpAndSettle();
      expect(darkPrimary, AppColors.darkTextPrimary);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: Builder(builder: (context) {
          lightPrimary = AppColors.of(context).textPrimary;
          return const SizedBox.shrink();
        }),
      ));
      await tester.pumpAndSettle();
      expect(lightPrimary, AppColors.textPrimary);
    });
  });

  group('QA·主题即时生效与动效降级', () {
    testWidgets('themeMode 由 system 切 dark 后 scaffold 立即变深，无需重启',
        (WidgetTester tester) async {
      final settings = CycleSettings(); // system
      Color? bg;
      Widget buildApp() => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: AppTheme.themeModeOf(settings),
            home: Builder(builder: (context) {
              bg = Theme.of(context).scaffoldBackgroundColor;
              return const Scaffold(body: SizedBox.shrink());
            }),
          );
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      // system 在测试环境默认亮色
      expect(bg, AppColors.bgPage);

      settings.themeMode = 'dark';
      await tester.pumpWidget(buildApp()); // 模拟 rebuild
      await tester.pumpAndSettle();
      expect(bg, AppColors.darkBgPage);
    });

    testWidgets('disableAnimations 时 entrance 直接返回 child（无 Tween）',
        (WidgetTester tester) async {
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AppAnimations.entrance(child: const Text('hi')),
        ),
      ));
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
      expect(find.text('hi'), findsOneWidget);
    });

    testWidgets('正常动效时 entrance 使用 TweenAnimationBuilder',
        (WidgetTester tester) async {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: AppAnimations.entrance(child: const Text('ok')),
      ));
      expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
    });
  });

  group('QA·启动期 Hive 未开不报错', () {
    test('未初始化 StorageService 时 getSettings 返回默认，themeMode=system', () {
      // 本测试文件内没有调用 StorageService.init，getSettings 必须安全回落。
      final s = StorageService().getSettings();
      expect(s.themeMode, 'system');
      expect(s.aiCloudEnabled, isFalse);
      expect(
        [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
        contains(AppTheme.themeModeOf(s)),
      );
    });
  });
}
