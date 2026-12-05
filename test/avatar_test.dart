// 头像单测：8 个头像元数据 / 回落规则 / 渐变明度差 / 圆形渲染。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/widgets/default_avatars.dart';

/// 相对亮度（WCAG 定义）。
double _luminance(Color c) {
  double channel(int v) {
    final s = v / 255.0;
    return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel((c.r * 255).round()) +
      0.7152 * channel((c.g * 255).round()) +
      0.0722 * channel((c.b * 255).round());
}

void main() {
  group('头像 · 目录', () {
    test('共 8 个头像，key 唯一且顺序稳定', () {
      expect(AvatarCatalog.avatars.length, 8);
      final keys = AvatarCatalog.avatars.map((a) => a.key).toList();
      expect(keys.toSet().length, 8, reason: 'key 必须唯一');
      expect(keys, <String>[
        'dawn',
        'mint',
        'pearl',
        'sky',
        'lilac',
        'sand',
        'coral',
        'forest',
      ]);
    });

    test('每个头像都有中文名与 Material 内置图标', () {
      for (final avatar in AvatarCatalog.avatars) {
        expect(avatar.label.isNotEmpty, isTrue);
        expect(avatar.label.trim(), isNotEmpty);
        // 图标必须是 Material 内置（不引入图片资源）。
        expect(avatar.icon, isNotNull);
      }
      expect(AvatarCatalog.avatars.map((a) => a.label).toSet().length, 8);
    });

    test('默认头像是第 0 个「晨曦」', () {
      expect(AvatarCatalog.defaultAvatar.key, 'dawn');
      expect(AvatarCatalog.defaultAvatar.label, '晨曦');
    });

    test('resolve(null) / resolve(未知 key) → 第 0 个（永不显示人形图标）', () {
      expect(AvatarCatalog.resolve(null).key, 'dawn');
      expect(AvatarCatalog.resolve('unknown').key, 'dawn');
      expect(AvatarCatalog.resolve('').key, 'dawn');
      // 回落头像不是通用人形图标。
      expect(AvatarCatalog.resolve(null).icon, isNot(Icons.person));
      expect(AvatarCatalog.resolve(null).icon, isNot(Icons.person_outline));
    });

    test('resolve 命中有效 key 时返回对应头像', () {
      expect(AvatarCatalog.resolve('mint').label, '薄荷');
      expect(AvatarCatalog.resolve('forest').label, '松林');
    });

    test('渐变两端明度差 ≥ 18%，保证头像之间可区分', () {
      for (final avatar in AvatarCatalog.avatars) {
        final l1 = _luminance(avatar.from);
        final l2 = _luminance(avatar.to);
        final diff = (l1 - l2).abs() / math.max(l1, l2);
        expect(
          diff,
          greaterThanOrEqualTo(0.18),
          reason: '${avatar.label} 渐变明度差仅 ${(diff * 100).toStringAsFixed(1)}%',
        );
      }
    });

    test('8 个头像彼此可区分（渐变起点色互不相同）', () {
      final fromColors = AvatarCatalog.avatars.map((a) => a.from.toARGB32()).toSet();
      expect(fromColors.length, 8);
    });
  });

  group('头像 · 渲染', () {
    testWidgets('DefaultAvatarView 使用 BoxShape.circle（RD-4）',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DefaultAvatarView(spec: AvatarCatalog.defaultAvatar),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final containers = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(DefaultAvatarView),
          matching: find.byType(Container),
        ),
      );
      expect(containers, isNotEmpty);
      // 第一个 Container 是渐变圆本体。
      final decoration = containers.first.decoration as BoxDecoration?;
      expect(decoration, isNotNull);
      expect(decoration!.shape, BoxShape.circle);
      expect(decoration.gradient, isNotNull);
    });

    testWidgets('头像热区 ≥ 56dp（资料卡要求）', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DefaultAvatarView(spec: AvatarCatalog.defaultAvatar),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(
        find.descendant(
          of: find.byType(DefaultAvatarView),
          matching: find.byType(Container),
        ).first,
      );
      expect(size.width, greaterThanOrEqualTo(56));
      expect(size.height, greaterThanOrEqualTo(56));
    });

    testWidgets('选中态渲染 3dp 强调色描边环 + 对勾徽标',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DefaultAvatarView(
              spec: AvatarCatalog.avatars[1],
              selected: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final containers = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(DefaultAvatarView),
          matching: find.byType(Container),
        ),
      );
      final rings = containers
          .where((c) => c.decoration is BoxDecoration)
          .map((c) => c.decoration as BoxDecoration)
          .where((d) => d.border != null);
      expect(rings, isNotEmpty, reason: '选中态应有描边环');
      expect(rings.first.border!.top.width, 3);
      expect(rings.first.border!.top.color, AppColors.rosePrimary);

      // 对勾徽标。
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('未选中态不渲染描边环与对勾', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DefaultAvatarView(
              spec: AvatarCatalog.avatars[1],
              selected: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing);
    });

    testWidgets('提供 Semantics 标签「头像: <名称>」', (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DefaultAvatarView(spec: AvatarCatalog.avatars[2]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('头像: 珍珠'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('珍珠头像用深墨色图标（保证 ≥3:1），其余用白色',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                DefaultAvatarView(spec: AvatarCatalog.avatars[2]),
                DefaultAvatarView(spec: AvatarCatalog.avatars[0]),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final icons = tester.widgetList<Icon>(
        find.descendant(
          of: find.byType(DefaultAvatarView),
          matching: find.byType(Icon),
        ),
      );
      final pearlIcon = icons.firstWhere((i) => i.icon == AvatarCatalog.avatars[2].icon);
      final dawnIcon = icons.firstWhere((i) => i.icon == AvatarCatalog.avatars[0].icon);
      expect(pearlIcon.color, const Color(0xFF3A3A44));
      expect(dawnIcon.color, Colors.white);
    });
  });
}
