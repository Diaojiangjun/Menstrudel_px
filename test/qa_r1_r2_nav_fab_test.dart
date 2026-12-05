// QA 独立复验：R1 底部导航悬浮 dock（还原设计稿）+ R2 悬空 AI 悬浮球。
//
// 设计稿依据（screenshots/01-home.png）：
//   导航条坐在一块白色胶囊 dock 上（近全宽 + 柔和投影），
//   选中项是铺满整格的玫瑰色胶囊，图标与文字都在胶囊内部、均为白色。
//
// 本文件把上述「视觉不变量」转成可回归的 widget 断言。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/theme/design_tokens.dart';
import 'package:menstrudel/widgets/ai_glow_fab.dart';
import 'package:menstrudel/widgets/bottom_nav.dart';

/// 找到某个 Icon 对应的 Icon widget。
Finder iconOf(IconData data) => find.byWidgetPredicate(
  (w) => w is Icon && w.icon == data,
  description: 'Icon($data)',
);

/// 找出**已填充**（颜色非透明）的圆角胶囊高亮容器。
///
/// 5 个高亮格子都会渲染 [AnimatedContainer]（未选中只是颜色 transparent），
/// 因此必须按「颜色非透明」筛选，否则会误判成 5 个选中态。
Finder filledHighlight() => find.byWidgetPredicate(
  (w) =>
      w is AnimatedContainer &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).borderRadius != null &&
      (w.decoration as BoxDecoration).color != null &&
      (w.decoration as BoxDecoration).color != Colors.transparent,
  description: '已填充的胶囊高亮',
);

/// 找出全部胶囊高亮容器（含未选中的透明格）。
Finder allHighlights() => find.byWidgetPredicate(
  (w) =>
      w is AnimatedContainer &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).borderRadius != null,
  description: '胶囊高亮',
);

/// 取 dock 底板颜色（卡片色）；不存在时返回 null。
Color? dockColor(WidgetTester tester) {
  for (final c in tester.widgetList<Container>(
    find.descendant(
      of: find.byType(BottomNav),
      matching: find.byType(Container),
    ),
  )) {
    final d = c.decoration;
    if (d is BoxDecoration &&
        (d.color == AppColors.bgCard || d.color == AppColors.darkBgCard)) {
      return d.color;
    }
  }
  return null;
}

Future<void> _pumpNav(
  WidgetTester tester, {
  required Brightness brightness,
  required int index,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(brightness, CycleSettings()),
      home: Scaffold(
        body: BottomNav(currentIndex: index, onTap: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('R1 · 底部导航悬浮 dock', () {
    testWidgets('存在唯一白色胶囊 dock（卡片色 + 圆角 + 阴影），选中胶囊坐在其上', (
      WidgetTester tester,
    ) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);

      // 关键不变量：存在唯一一块卡片色底板，且是圆角 + 带投影的胶囊。
      final plates = <Container>[];
      for (final c in tester.widgetList<Container>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Container),
        ),
      )) {
        final d = c.decoration;
        if (d is BoxDecoration && d.color == AppColors.bgCard) plates.add(c);
      }
      expect(plates, hasLength(1), reason: '必须有且只有一块白色 dock 底板');

      final d = plates.single.decoration as BoxDecoration;
      expect(d.borderRadius, isNotNull, reason: 'dock 必须是圆角胶囊');
      expect(d.boxShadow, isNotNull, reason: 'dock 必须带柔和投影');
      expect(d.boxShadow, isNotEmpty);

      // 选中胶囊必须落在 dock 内部。
      final dockRect = tester.getRect(find.byWidget(plates.single));
      final hlRect = tester.getRect(filledHighlight());
      expect(
        dockRect.contains(hlRect.center),
        isTrue,
        reason: '选中胶囊必须坐在 dock 上',
      );
    });

    testWidgets('选中项高亮为圆角胶囊且填充 = 强调色', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);

      final highlight = filledHighlight();
      expect(highlight, findsOneWidget, reason: '必须且只有一个胶囊高亮');

      final deco =
          (tester.widget<AnimatedContainer>(highlight).decoration)
              as BoxDecoration;
      expect(deco.borderRadius, isNotNull, reason: '高亮必须是圆角胶囊');
      expect(
        deco.color,
        AppColors.of(tester.element(highlight)).rosePrimary,
        reason: '填充色必须是当前强调色',
      );
    });

    testWidgets('未选中项不构建任何填充块', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);

      expect(
        filledHighlight(),
        findsOneWidget,
        reason: '只有选中项有填充胶囊，未选中项无任何填充块',
      );
      expect(
        allHighlights(),
        findsNWidgets(5),
        reason: '5 个项各有一个胶囊格子，未选中项颜色必须是 transparent',
      );
    });

    testWidgets('选中胶囊铺满整格：高 56dp、宽 > 高（设计稿横向胶囊）', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);
      final size = tester.getSize(filledHighlight());
      expect(size.height, AppHitArea.navItemHeight, reason: '胶囊高度与导航项热区一致');
      expect(size.width, greaterThan(size.height), reason: '设计稿里选中块是横向胶囊');
    });

    testWidgets('导航图标 20dp（AppIconSize.lg）、文字 11dp（AppTypography.micro）', (
      WidgetTester tester,
    ) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);

      final icons = tester.widgetList<Icon>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Icon),
        ),
      );
      expect(icons, hasLength(5));
      for (final i in icons) {
        expect(i.size, AppIconSize.lg, reason: '导航图标必须是 20dp');
      }

      final texts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(Text),
        ),
      );
      expect(texts, hasLength(5));
      for (final t in texts) {
        expect(t.style?.fontSize, AppTypography.micro, reason: '导航文字必须是 11dp');
      }
    });

    testWidgets('热区不缩水：每项高度 ≥ 56dp，宽度 = 屏宽/5', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);

      // 通过导航项的命中测试盒反推热区（对应真机 uiautomator 242×238px）。
      final items = find.byType(GestureDetector);
      expect(items, findsNWidgets(5), reason: '5 个导航项各一个手势层');
      for (final item in items.evaluate()) {
        final rect = tester.getRect(find.byElementPredicate((e) => e == item));
        expect(
          rect.height,
          greaterThanOrEqualTo(56),
          reason: 'TC-3：底部导航每项热区高度 ≥ 56dp',
        );
        expect(
          rect.width,
          greaterThanOrEqualTo(56),
          reason: 'TC-3：每项热区宽度 ≥ 56dp（屏宽/5）',
        );
      }
    });

    testWidgets('每项暴露 Semantics(selected) 且保留 Tooltip', (
      WidgetTester tester,
    ) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 2);

      // 直接读取 Semantics widget 的属性（比语义树更稳定）。
      final sems = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(BottomNav),
              matching: find.byType(Semantics),
            ),
          )
          .where((s) => s.properties.label == '分析')
          .toList();
      expect(sems, isNotEmpty, reason: '导航项必须提供 Semantics label');
      expect(
        sems.first.properties.selected,
        isTrue,
        reason: '选中项必须暴露 selected: true',
      );
      expect(
        sems.first.properties.button,
        isTrue,
        reason: '导航项必须暴露 button: true',
      );

      expect(find.byTooltip('分析'), findsOneWidget, reason: '必须保留 Tooltip');
    });

    testWidgets('文字位于选中胶囊内部（设计稿：图标在上、文字在下）', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.light, index: 0);
      final highlightRect = tester.getRect(filledHighlight());
      final textRect = tester.getRect(find.text('今日'));
      expect(
        highlightRect.contains(textRect.center),
        isTrue,
        reason: '文字必须落在选中胶囊内部',
      );
    });

    testWidgets('深色模式 dock 使用深色卡片色（选中胶囊仍为强调色）', (WidgetTester tester) async {
      await _pumpNav(tester, brightness: Brightness.dark, index: 0);
      expect(
        dockColor(tester),
        AppColors.darkBgCard,
        reason: '深色模式 dock 不得再用纯白底板',
      );
      final deco =
          (tester.widget<AnimatedContainer>(filledHighlight()).decoration)
              as BoxDecoration;
      expect(
        deco.color,
        AppColors.of(tester.element(filledHighlight())).rosePrimary,
      );
    });
  });

  group('R2 · AI 悬浮球悬空', () {
    testWidgets('FAB 背景透明、elevation 全 0、shape 为 CircleBorder', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light, CycleSettings()),
          home: Scaffold(body: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final fab = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.backgroundColor, Colors.transparent, reason: '不得有实心底色');
      expect(fab.elevation, 0);
      expect(fab.focusElevation, 0);
      expect(fab.hoverElevation, 0);
      expect(fab.highlightElevation, 0);
      expect(fab.shape, isA<CircleBorder>(), reason: '必须是真圆，不是圆角方块');
    });

    testWidgets('热区 56×56dp 不缩水（视觉仅图标 + 光晕）', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light, CycleSettings()),
          home: Scaffold(body: AiGlowFab(onPressed: () {})),
        ),
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(find.byType(AiGlowFab));
      expect(size.width, AppHitArea.fab);
      expect(size.height, AppHitArea.fab);
      expect(size.width, 56, reason: 'TC-4：FAB 热区 56×56');
    });

    testWidgets('保留 tooltip「AI 顾问」与点击回调', (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light, CycleSettings()),
          home: Scaffold(body: AiGlowFab(onPressed: () => tapped = true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('AI 顾问'), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      expect(tapped, isTrue, reason: '点击必须仍能进入 AI 顾问页');
    });

    testWidgets('光晕在球体外侧（BoxShadow），球心本身无实心填充', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light, CycleSettings()),
          home: Scaffold(body: AiGlowFab(onPressed: () {})),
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
      final deco = container.decoration as BoxDecoration;
      expect(deco.boxShadow, isNotNull, reason: '必须有外扩光晕');
      expect(
        deco.color,
        anyOf(isNull, Colors.transparent),
        reason: '装饰层不得有实心底色（光晕之外无色块）',
      );
      expect(deco.shape, BoxShape.circle);
    });
  });
}
