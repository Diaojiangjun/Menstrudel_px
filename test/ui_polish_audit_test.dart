// UI 精修走查守门单测：
// ① 源码扫描：页面/组件中不得出现裸间距 / 圆角 / 字号字面量（令牌文件除外）
// ② PDF / CSV 层禁止 import 强调色 / 调色板文件（恒浅色恒玫瑰）
// ③ 关键页在大字号（1.15）下无 RenderFlex 溢出
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/screens/home_screen.dart';
import 'package:menstrudel/screens/insights_screen.dart';
import 'package:menstrudel/screens/settings_screen.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/theme/design_tokens.dart';
import 'package:menstrudel/utils/constants.dart';

/// 允许出现字面量的文件（令牌文件 + 未纳入本轮 token 化的静态品牌页）。
const Set<String> _literalExempt = <String>{
  // 令牌自身：字面量的唯一真相源。
  'lib/theme/design_tokens.dart',
  'lib/theme/accent_theme.dart',
  'lib/theme/app_colors.dart',
  'lib/theme/app_theme.dart',
  // 静态内容页 / 引导 / 锁屏 / 关于 / 隐私：本轮不参与强调色切换，
  // 保留品牌色 const（架构 §2.8 规则 4）。
  'lib/screens/about_screen.dart',
  'lib/screens/onboarding_screen.dart',
  'lib/screens/lock_screen.dart',
  'lib/screens/privacy_screen.dart',
  'lib/screens/diet_screen.dart',
  'lib/screens/health_tips_screen.dart',
  'lib/screens/myth_list_screen.dart',
  'lib/screens/myth_detail_screen.dart',
};

/// 参与本轮 token 化的页面 / 组件。
const List<String> _scanned = <String>[
  'lib/screens/home_screen.dart',
  'lib/screens/insights_screen.dart',
  'lib/screens/log_screen.dart',
  'lib/screens/ai_advisor_screen.dart',
  'lib/screens/calendar_screen.dart',
  'lib/screens/care_screen.dart',
  'lib/screens/settings_screen.dart',
  'lib/screens/ai_endpoint_screen.dart',
  'lib/screens/personalization_screen.dart',
  'lib/screens/avatar_picker_screen.dart',
  'lib/widgets/bottom_nav.dart',
  'lib/widgets/ai_glow_fab.dart',
  'lib/widgets/cycle_ring.dart',
  'lib/widgets/default_avatars.dart',
  'lib/widgets/settings_card.dart',
];

/// 读取源文件文本。
String _read(String path) => File(path).readAsStringSync();

void main() {
  setUpAll(() async {
    await initializeDateFormatting('zh_CN');
  });

  group('UI 精修 · 源码扫描守门', () {
    test('参与 token 化的文件不使用裸 BorderRadius.circular(<数字>)', () {
      final violations = <String>[];
      final pattern = RegExp(r'BorderRadius\.circular\(\s*\d+\s*\)');
      for (final path in _scanned) {
        final content = _read(path);
        for (final match in pattern.allMatches(content)) {
          final line = content.substring(0, match.start).split('\n').length;
          violations.add('$path:$line → ${match.group(0)}');
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            '圆角必须走 AppRadius.circular(context, AppRadiusToken.x)：\n'
            '${violations.join('\n')}',
      );
    });

    test('参与 token 化的文件不使用裸 fontSize: <数字>', () {
      final violations = <String>[];
      final pattern = RegExp(r'fontSize:\s*(\d+(?:\.\d+)?)\s*[,;]');
      for (final path in _scanned) {
        final content = _read(path);
        for (final match in pattern.allMatches(content)) {
          final line = content.substring(0, match.start).split('\n').length;
          violations.add('$path:$line → fontSize: ${match.group(1)}');
        }
      }
      expect(
        violations,
        isEmpty,
        reason: '字号必须走 AppTypography 档位：\n${violations.join('\n')}',
      );
    });

    test('参与 token 化的文件不使用裸 EdgeInsets.all(<非刻度数字>)', () {
      final violations = <String>[];
      final pattern = RegExp(r'EdgeInsets\.all\(\s*(\d+(?:\.\d+)?)\s*\)');
      // 允许的刻度值（语义别名与刻度）。
      const allowed = <double>[4, 8, 12, 16, 18, 20, 22, 24];
      for (final path in _scanned) {
        final content = _read(path);
        for (final match in pattern.allMatches(content)) {
          final value = double.parse(match.group(1)!);
          if (allowed.contains(value)) continue;
          final line = content.substring(0, match.start).split('\n').length;
          violations.add('$path:$line → EdgeInsets.all($value)');
        }
      }
      expect(
        violations,
        isEmpty,
        reason: '内边距必须走 AppSpacing 刻度：\n${violations.join('\n')}',
      );
    });

    test('参与 token 化的文件不硬编码 AppColors.rosePrimary（应走调色板）', () {
      // 静态品牌页保留 const，但交互 / 装饰处必须走 palette。
      const interactive = <String>[
        'lib/widgets/bottom_nav.dart',
        'lib/widgets/ai_glow_fab.dart',
        'lib/screens/home_screen.dart',
        'lib/screens/insights_screen.dart',
        'lib/screens/settings_screen.dart',
        'lib/screens/calendar_screen.dart',
        'lib/screens/care_screen.dart',
      ];
      final violations = <String>[];
      for (final path in interactive) {
        final content = _read(path);
        for (final match in RegExp(
          r'AppColors\.rosePrimary',
        ).allMatches(content)) {
          final line = content.substring(0, match.start).split('\n').length;
          violations.add('$path:$line');
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            '交互/装饰处必须用 AppColors.of(context).rosePrimary：\n'
            '${violations.join('\n')}',
      );
    });

    test('令牌文件不被豁免清单遗漏（令牌表始终是唯一真相源）', () {
      for (final path in <String>[
        'lib/theme/design_tokens.dart',
        'lib/theme/accent_theme.dart',
      ]) {
        expect(_literalExempt.contains(path), isTrue);
      }
    });
  });

  group('UI 精修 · 悬浮球留白', () {
    test('五个主 Tab 都把悬浮球留白加在滚动内容末尾（不在视口上留空白带）', () {
      const tabs = <String>[
        'lib/screens/home_screen.dart',
        'lib/screens/calendar_screen.dart',
        'lib/screens/insights_screen.dart',
        'lib/screens/care_screen.dart',
        'lib/screens/settings_screen.dart',
      ];
      final violations = <String>[];
      for (final path in tabs) {
        final content = _read(path);
        // 留白必须加在滚动内容末尾：首屏内容可以铺到导航上方，
        // 不出现一条空白带；滚到底时最后一张卡片仍能避开悬浮球。
        if (!content.contains('kFabBottomClearance')) {
          violations.add('$path 未在滚动内容末尾预留悬浮球留白');
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('内容末尾留白覆盖球体 + 与导航间距 + 光晕外扩', () {
      expect(
        kFabBottomClearance,
        greaterThanOrEqualTo(AppHitArea.fab + AppSpacing.sp16 + 24),
        reason: '留白不足时滚到底的最后一张卡片仍会被球体或光晕压住',
      );
    });
  });

  group('UI 精修 · PDF / CSV 红线', () {
    test('report_service 不 import 调色板 / 强调色文件', () {
      final content = _read('lib/services/report_service.dart');
      expect(content.contains("import '../theme/app_colors.dart'"), isFalse);
      expect(content.contains("import '../theme/accent_theme.dart'"), isFalse);
      expect(content.contains("import '../theme/design_tokens.dart'"), isFalse);
      expect(content.contains("import '../theme/app_theme.dart'"), isFalse);
    });

    test('export_service（CSV / 备份）不 import 调色板 / 强调色文件', () {
      final content = _read('lib/services/export_service.dart');
      expect(content.contains("import '../theme/app_colors.dart'"), isFalse);
      expect(content.contains("import '../theme/accent_theme.dart'"), isFalse);
      expect(content.contains("import '../theme/app_theme.dart'"), isFalse);
    });

    test('PDF 报告仍恒浅色恒玫瑰（#E15F86 常量未被替换）', () {
      final content = _read('lib/services/report_service.dart');
      expect(content.contains("PdfColor.fromHex('#E15F86')"), isTrue);
    });
  });

  group('UI 精修 · 大字号无溢出', () {
    Future<void> pumpBig(WidgetTester tester, Widget page) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final settings = CycleSettings()..fontScale = 'large';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(Brightness.light, settings),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.15)),
            child: page,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('首页在 1.15 倍字号下无 RenderFlex 溢出', (WidgetTester tester) async {
      await pumpBig(tester, const HomeScreen());
      expect(tester.takeException(), isNull);
    });

    testWidgets('分析页在 1.15 倍字号下无 RenderFlex 溢出', (WidgetTester tester) async {
      await pumpBig(tester, const InsightsScreen());
      expect(tester.takeException(), isNull);
    });

    testWidgets('设置页在 1.15 倍字号下无 RenderFlex 溢出', (WidgetTester tester) async {
      await pumpBig(tester, const SettingsScreen());
      expect(tester.takeException(), isNull);
    });
  });
}
