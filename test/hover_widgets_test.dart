// 底部导航回归单测：白色胶囊 dock 回归 + AI 悬浮球透明底。
//
// 用户反馈「新增 AI 悬浮球后导航栏与设计稿不一致」，此文件把设计稿
// （screenshots/01-home.png）里的 dock / 选中胶囊固化为可回归的断言，
// 同时守住 5 项、图标 20dp、文字 11dp、热区不缩水（H6）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/theme/design_tokens.dart';
import 'package:menstrudel/widgets/ai_glow_fab.dart';
import 'package:menstrudel/widgets/bottom_nav.dart';

/// 底部导航：断言「存在白色胶囊 dock」。
///
/// 判据：BottomNav 子树内存在**普通 [Container]**，带卡片底色
/// （bgCard / darkBgCard）、圆角与 e3 阴影 —— 即设计稿里的悬浮底板。
bool _hasDock(WidgetTester tester) {
  final containers = find.descendant(
    of: find.byType(BottomNav),
    matching: find.byType(Container),
  );
  for (final element in containers.evaluate()) {
    final container = element.widget as Container;
    final decoration = container.decoration;
    if (decoration is! BoxDecoration) continue;
    final isCardColor =
        decoration.color == AppColors.bgCard ||
        decoration.color == AppColors.darkBgCard;
    if (isCardColor &&
        decoration.borderRadius != null &&
        decoration.boxShadow != null) {
      return true;
    }
  }
  return false;
}

/// 选中项胶囊高亮的填充色。
Color? _selectedHighlightColor(WidgetTester tester) {
  for (final container in tester.widgetList<AnimatedContainer>(
    find.descendant(
      of: find.byType(BottomNav),
      matching: find.byType(AnimatedContainer),
    ),
  )) {
    final decoration = container.decoration as BoxDecoration?;
    final color = decoration?.color;
    if (color != null && color != Colors.transparent) return color;
  }
  return null;
}

/// 选中项胶囊高亮的圆角。
BorderRadius? _selectedHighlightRadius(WidgetTester tester) {
  for (final container in tester.widgetList<AnimatedContainer>(
    find.descendant(
      of: find.byType(BottomNav),
      matching: find.byType(AnimatedContainer),
    ),
  )) {
    final decoration = container.decoration as BoxDecoration?;
    final color = decoration?.color;
    if (color != null && color != Colors.transparent) {
      return decoration!.borderRadius as BorderRadius?;
    }
  }
  return null;
}

/// 选中项胶囊高亮的尺寸。
Size? _selectedHighlightSize(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(BottomNav),
    matching: find.byType(AnimatedContainer),
  );
  for (final element in finder.evaluate()) {
    final container = element.widget as AnimatedContainer;
    final decoration = container.decoration as BoxDecoration?;
    final color = decoration?.color;
    if (color != null && color != Colors.transparent) {
      final size = element.size!;
      return Size(size.width, size.height);
    }
  }
  return null;
}

Future<void> _pumpNav(WidgetTester tester, {int index = 0}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        bottomNavigationBar: BottomNav(currentIndex: index, onTap: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('底部导航 · 悬浮 dock（R1）', () {
    testWidgets('存在白色胶囊 dock（卡片色 + 圆角 + e3 阴影）', (WidgetTester tester) async {
      await _pumpNav(tester);
      expect(_hasDock(tester), isTrue, reason: '导航必须坐在白色胶囊底板上，与设计稿一致');
    });

    testWidgets('选中项为强调色胶囊（圆角铺满整格）', (WidgetTester tester) async {
      await _pumpNav(tester, index: 0);
      expect(
        _selectedHighlightRadius(tester),
        isNotNull,
        reason: '选中高亮必须是圆角胶囊，不是无圆角矩形',
      );
      expect(_selectedHighlightColor(tester), AppColors.rosePrimary);
    });

    testWidgets('选中胶囊高度 = 导航项热区 56dp', (WidgetTester tester) async {
      await _pumpNav(tester);
      final size = _selectedHighlightSize(tester);
      expect(size, isNotNull);
      expect(size!.height, AppHitArea.navItemHeight);
      expect(
        size.width,
        greaterThan(size.height),
        reason: '设计稿里选中块是横向胶囊，宽度大于高度',
      );
    });

    testWidgets('切换选中项时高亮跟随', (WidgetTester tester) async {
      await _pumpNav(tester, index: 2);
      expect(_selectedHighlightColor(tester), AppColors.rosePrimary);
      // 第 3 项「分析」被选中：其文字应为白色（落在强调色胶囊上）。
      final richText = tester.widget<RichText>(
        find
            .descendant(of: find.text('分析'), matching: find.byType(RichText))
            .first,
      );
      expect(richText.text.style?.color, Colors.white);
    });

    testWidgets('5 个导航项 + 未选中项文字用 textSecondary', (WidgetTester tester) async {
      await _pumpNav(tester);
      for (final label in <String>['今日', '日历', '分析', '关怀', '我的']) {
        expect(find.text(label), findsOneWidget, reason: '缺少导航项 $label');
      }
      final richText = tester.widget<RichText>(
        find
            .descendant(of: find.text('日历'), matching: find.byType(RichText))
            .first,
      );
      expect(richText.text.style?.color, AppColors.textSecondary);
    });

    testWidgets('导航项图标 20dp + 文字 11dp（TX-1 / i-lg）', (
      WidgetTester tester,
    ) async {
      await _pumpNav(tester);
      final icons = tester.widgetList<Icon>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Icon),
        ),
      );
      expect(icons.length, 5);
      for (final icon in icons) {
        expect(icon.size, AppIconSize.lg);
      }

      final richText = tester.widget<RichText>(
        find
            .descendant(of: find.text('今日'), matching: find.byType(RichText))
            .first,
      );
      expect(richText.text.style?.fontSize, AppTypography.micro);
    });

    testWidgets('每项热区高度 ≥ 56（热区不缩水，H6）', (WidgetTester tester) async {
      await _pumpNav(tester);
      for (final label in <String>['今日', '日历', '分析', '关怀', '我的']) {
        final size = tester.getSize(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(ConstrainedBox),
              )
              .first,
        );
        expect(
          size.height,
          greaterThanOrEqualTo(AppHitArea.navItemHeight),
          reason: '$label 热区高度不足 56',
        );
      }
    });

    testWidgets('提供 Semantics（button + selected）与 Tooltip', (
      WidgetTester tester,
    ) async {
      await _pumpNav(tester, index: 1);

      // 每项都有 Semantics 标签与 selected 标记（TC-8）。
      // 注意：Tooltip 内部也会生成 Semantics 节点，这里只取带 label 的导航项。
      final labelled = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(BottomNav),
              matching: find.byType(Semantics),
            ),
          )
          .where((s) => s.properties.label != null)
          .toList();
      expect(labelled.length, 5);
      expect(labelled.map((s) => s.properties.label).toList(), <String>[
        '今日',
        '日历',
        '分析',
        '关怀',
        '我的',
      ]);
      expect(labelled.first.properties.button, isTrue);
      // 第 2 项（index=1）为选中态。
      expect(labelled.elementAt(1).properties.selected, isTrue);
      expect(labelled.first.properties.selected, isFalse);

      // Tooltip 存在。
      expect(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Tooltip),
        ),
        findsNWidgets(5),
      );
      final tooltips = tester.widgetList<Tooltip>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Tooltip),
        ),
      );
      expect(tooltips.map((t) => t.message).toList(), <String>[
        '今日',
        '日历',
        '分析',
        '关怀',
        '我的',
      ]);
    });

    testWidgets('尊重系统「减少动态」：动效时长降为 0', (WidgetTester tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              bottomNavigationBar: BottomNav(currentIndex: 0, onTap: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final animated = tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(animated, isNotEmpty);
      for (final container in animated) {
        expect(container.duration, Duration.zero);
      }
    });
  });

  group('AI 悬浮球 · 真正悬空（R2）', () {
    testWidgets('FAB 透明底 + elevation 0 + CircleBorder', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(floatingActionButton: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final fab = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.backgroundColor, Colors.transparent);
      expect(fab.elevation, 0);
      expect(fab.focusElevation, 0);
      expect(fab.hoverElevation, 0);
      expect(fab.highlightElevation, 0);
      expect(fab.shape, isA<CircleBorder>());
      expect(fab.tooltip, 'AI 顾问');
    });

    testWidgets('热区 56×56（不缩水）', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(floatingActionButton: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(find.byType(AiGlowFab));
      expect(size.width, AppHitArea.fab);
      expect(size.height, AppHitArea.fab);
      expect(size.width, greaterThanOrEqualTo(56));
      expect(size.height, greaterThanOrEqualTo(56));
    });

    testWidgets('外层光晕为柔和外扩阴影（e-3 级别），球心保持透明', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(floatingActionButton: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AiGlowFab),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      // 球心像素透明：无底色 → 页面背景透出。
      expect(decoration.color, isNull);
      expect(decoration.boxShadow, isNotNull);
      final shadow = decoration.boxShadow!.first;
      expect(shadow.spreadRadius, 4);
      expect(shadow.blurRadius, 20);
      expect(shadow.color.a, closeTo(0.22, 0.001));
    });

    testWidgets('图标为 22px 且用强调色', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(floatingActionButton: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byType(FloatingActionButton),
          matching: find.byType(Icon),
        ),
      );
      expect(icon.icon, Icons.auto_awesome_outlined);
      expect(icon.size, 22);

      // 前景色由 FAB 的 foregroundColor 下发（Icon 本身不写死颜色）。
      final fab = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.foregroundColor, AppColors.rosePrimary);
    });

    testWidgets('深色模式光晕更强（alpha 0.32）', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(floatingActionButton: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AiGlowFab),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.boxShadow!.first.color.a, closeTo(0.32, 0.001));
    });

    testWidgets('点击回调被触发', (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            floatingActionButton: AiGlowFab(onPressed: () => tapped = true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });
  });
}
