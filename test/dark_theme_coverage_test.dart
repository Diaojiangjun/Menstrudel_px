// 深色模式覆盖回归测试（工程师自测）
//
// 覆盖：底部悬浮导航、记录页在深色主题下取到深色背景与浅色文字；
// 状态栏样式随主题翻转（无 AppBar 页面靠它保证可读性）。
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:menstrudel/screens/log_screen.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/widgets/bottom_nav.dart';

/// 以指定主题模式渲染 [home]。
Future<void> _pumpWithMode(
  WidgetTester tester,
  ThemeMode mode,
  Widget home,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

/// 底部导航**有**外层白色胶囊 dock（设计稿 01-home.png 的悬浮底板）。
///
/// 断言方式：BottomNav 子树内存在带 `bgCard` / `darkBgCard` 底色的普通
/// [Container]，返回其颜色；不存在时返回 null。
Color? _dockColor(WidgetTester tester) {
  final containers = find.descendant(
    of: find.byType(BottomNav),
    matching: find.byType(Container),
  );
  for (final element in containers.evaluate()) {
    final container = element.widget as Container;
    final decoration = container.decoration;
    if (decoration is BoxDecoration &&
        (decoration.color == AppColors.bgCard ||
            decoration.color == AppColors.darkBgCard)) {
      return decoration.color;
    }
  }
  return null;
}

/// 取选中项胶囊高亮的填充色（AnimatedContainer 的 decoration）。
Color? _selectedHighlightColor(WidgetTester tester) {
  final animated = tester.widgetList<AnimatedContainer>(
    find.descendant(
      of: find.byType(BottomNav),
      matching: find.byType(AnimatedContainer),
    ),
  );
  for (final container in animated) {
    final decoration = container.decoration as BoxDecoration?;
    final color = decoration?.color;
    if (color != null && color != Colors.transparent) return color;
  }
  return null;
}

/// 取一段文字最终生效的颜色（RichText 里带上了主题解析后的 style）。
Color? _effectiveTextColor(WidgetTester tester, Finder textFinder) {
  final richText = tester.widget<RichText>(
    find.descendant(of: textFinder, matching: find.byType(RichText)).first,
  );
  return richText.text.style?.color;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('zh_CN');
  });

  group('深色模式覆盖回归', () {
    testWidgets('底部导航：浅色白色 / 深色卡片色胶囊 dock，选中胶囊用强调色', (
      WidgetTester tester,
    ) async {
      Widget buildNav() => Scaffold(
        bottomNavigationBar: BottomNav(currentIndex: 0, onTap: (_) {}),
      );

      await _pumpWithMode(tester, ThemeMode.dark, buildNav());
      expect(
        _dockColor(tester),
        AppColors.darkBgCard,
        reason: '深色模式下 dock 用深色卡片色',
      );
      expect(
        _selectedHighlightColor(tester),
        AppColors.rosePrimary,
        reason: '选中胶囊填充强调色',
      );

      await _pumpWithMode(tester, ThemeMode.light, buildNav());
      expect(_dockColor(tester), AppColors.bgCard, reason: '浅色模式下 dock 用白色卡片色');
      expect(
        _selectedHighlightColor(tester),
        AppColors.rosePrimary,
        reason: '选中胶囊填充强调色',
      );
    });

    testWidgets('底部导航：未选中项在深色下使用浅色次要文字', (WidgetTester tester) async {
      await _pumpWithMode(
        tester,
        ThemeMode.dark,
        Scaffold(
          bottomNavigationBar: BottomNav(currentIndex: 0, onTap: (_) {}),
        ),
      );
      // 第 0 项为选中态（白字），第 1 项「日历」为未选中态。
      expect(
        _effectiveTextColor(tester, find.text('日历')),
        AppColors.darkTextSecondary,
      );
    });

    testWidgets('记录页：深色主题下页面背景与顶部日期文字均为深色主题色', (WidgetTester tester) async {
      await _pumpWithMode(tester, ThemeMode.dark, const LogScreen());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.darkBgPage);

      final today = DateFormat('M月d日 EEEE', 'zh_CN').format(DateTime.now());
      final titleFinder = find.text(today);
      expect(titleFinder, findsOneWidget, reason: '顶部日期文案应存在');
      expect(
        _effectiveTextColor(tester, titleFinder),
        AppColors.darkTextPrimary,
      );
    });

    testWidgets('记录页：浅色主题下背景仍为改造前的浅色值（视觉不回退）', (WidgetTester tester) async {
      await _pumpWithMode(tester, ThemeMode.light, const LogScreen());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.bgPage);
    });

    testWidgets('状态栏样式随主题翻转', (WidgetTester tester) async {
      SystemUiOverlayStyle? dark;
      SystemUiOverlayStyle? light;
      await _pumpWithMode(
        tester,
        ThemeMode.dark,
        Builder(
          builder: (context) {
            dark = AppTheme.overlayStyleOf(context);
            return const SizedBox.shrink();
          },
        ),
      );
      await _pumpWithMode(
        tester,
        ThemeMode.light,
        Builder(
          builder: (context) {
            light = AppTheme.overlayStyleOf(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(
        dark?.statusBarIconBrightness,
        Brightness.light,
        reason: '深色主题用浅色状态栏图标',
      );
      expect(
        light?.statusBarIconBrightness,
        Brightness.dark,
        reason: '浅色主题用深色状态栏图标',
      );
    });
  });
}
