// 设计令牌单测：间距刻度 / 圆角三档表 / 阴影层级 / 字号档位 / 热区常量。
//
// 令牌是全 App 视觉一致性的「单一真相源」，任何数值改动都必须同步本文件。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/theme/design_tokens.dart';

void main() {
  group('设计令牌 · 间距', () {
    test('刻度值与语义别名符合规格', () {
      expect(AppSpacing.sp2, 2);
      expect(AppSpacing.sp4, 4);
      expect(AppSpacing.sp6, 6);
      expect(AppSpacing.sp8, 8);
      expect(AppSpacing.sp12, 12);
      expect(AppSpacing.sp16, 16);
      expect(AppSpacing.sp18, 18);
      expect(AppSpacing.sp20, 20);
      expect(AppSpacing.sp22, 22);
      expect(AppSpacing.sp24, 24);

      // 语义别名（架构 §2.2）。
      expect(AppSpacing.pageH, 22, reason: '页面横向内边距统一 22');
      expect(AppSpacing.cardGap, 16, reason: '卡片之间垂直间距统一 16');
      expect(AppSpacing.cardPad, 18, reason: '设置页卡片内边距 18');
      expect(AppSpacing.chartCardPad, 20, reason: '图表 / 大卡内边距 20');
      expect(AppSpacing.compactPad, 16, reason: '紧凑卡内边距 16');
      expect(AppSpacing.leadGap, 16, reason: '图标底块 ↔ 标题间距 16');
      expect(AppSpacing.titleGap, 2, reason: '标题 ↔ 副标题间距 2');
    });

    test('页面左右边距与卡片间距不重叠（勘误收口）', () {
      // PRD §3.1 勘误：卡间距 = 16，设置页卡片内边距 = 18，两者不冲突。
      expect(AppSpacing.cardGap, isNot(AppSpacing.cardPad));
      expect(AppSpacing.pageH, greaterThan(AppSpacing.cardPad));
    });
  });

  group('设计令牌 · 圆角', () {
    test('三档 × 六 token 逐格值符合规格', () {
      expect(AppRadius.raw(AppRadiusToken.xs, ShapeStyle.sharp), 4);
      expect(AppRadius.raw(AppRadiusToken.sm, ShapeStyle.sharp), 8);
      expect(AppRadius.raw(AppRadiusToken.md, ShapeStyle.sharp), 11);
      expect(AppRadius.raw(AppRadiusToken.lg, ShapeStyle.sharp), 14);
      expect(AppRadius.raw(AppRadiusToken.xl, ShapeStyle.sharp), 17);
      expect(AppRadius.raw(AppRadiusToken.pill, ShapeStyle.sharp), 999);

      expect(AppRadius.raw(AppRadiusToken.xs, ShapeStyle.standard), 4);
      expect(AppRadius.raw(AppRadiusToken.sm, ShapeStyle.standard), 12);
      expect(AppRadius.raw(AppRadiusToken.md, ShapeStyle.standard), 16);
      expect(AppRadius.raw(AppRadiusToken.lg, ShapeStyle.standard), 20);
      expect(AppRadius.raw(AppRadiusToken.xl, ShapeStyle.standard), 24);
      expect(AppRadius.raw(AppRadiusToken.pill, ShapeStyle.standard), 999);

      expect(AppRadius.raw(AppRadiusToken.xs, ShapeStyle.round), 4);
      expect(AppRadius.raw(AppRadiusToken.sm, ShapeStyle.round), 15);
      expect(AppRadius.raw(AppRadiusToken.md, ShapeStyle.round), 20);
      expect(AppRadius.raw(AppRadiusToken.lg, ShapeStyle.round), 25);
      expect(AppRadius.raw(AppRadiusToken.xl, ShapeStyle.round), 30);
      expect(AppRadius.raw(AppRadiusToken.pill, ShapeStyle.round), 999);
    });

    test('r-xs 与 r-pill 不随形状档位缩放', () {
      for (final style in ShapeStyle.values) {
        expect(AppRadius.raw(AppRadiusToken.xs, style), 4);
        expect(AppRadius.raw(AppRadiusToken.pill, style), 999);
      }
    });

    test('圆角值全部为整数（避免 16.8 这类折中值）', () {
      for (final style in ShapeStyle.values) {
        for (final token in AppRadiusToken.values) {
          final value = AppRadius.raw(token, style);
          expect(value, value.roundToDouble());
        }
      }
    });

    test('形状档位解析：未知键回落 standard 且不抛异常', () {
      expect(ShapeStyle.parse('sharp'), ShapeStyle.sharp);
      expect(ShapeStyle.parse('standard'), ShapeStyle.standard);
      expect(ShapeStyle.parse('round'), ShapeStyle.round);
      expect(ShapeStyle.parse('bogus'), ShapeStyle.standard);
      expect(ShapeStyle.parse(''), ShapeStyle.standard);
    });

    test('形状档位缩放因子符合规格', () {
      expect(ShapeStyle.radiusFactorOf(ShapeStyle.sharp), 0.70);
      expect(ShapeStyle.radiusFactorOf(ShapeStyle.standard), 1.00);
      expect(ShapeStyle.radiusFactorOf(ShapeStyle.round), 1.25);
      expect(ShapeStyle.shadowFactorOf(ShapeStyle.sharp), 0.75);
      expect(ShapeStyle.shadowFactorOf(ShapeStyle.standard), 1.00);
      expect(ShapeStyle.shadowFactorOf(ShapeStyle.round), 1.20);
    });
  });

  group('设计令牌 · 阴影', () {
    testWidgets('e0 无阴影；e1/e2/e3 的墨色来源与层级符合规格',
        (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(AppShadow.of(ctx, AppShadowLevel.e0), isEmpty);

      final e1 = AppShadow.of(ctx, AppShadowLevel.e1).single;
      expect(e1.blurRadius, 16);
      expect(e1.offset, const Offset(0, 2));
      expect(e1.color.a, closeTo(0.05, 0.001));

      final e2 = AppShadow.of(ctx, AppShadowLevel.e2).single;
      expect(e2.blurRadius, 24);
      expect(e2.offset, const Offset(0, 6));
      expect(e2.color.a, closeTo(0.08, 0.001));

      final e3 = AppShadow.of(ctx, AppShadowLevel.e3).single;
      expect(e3.blurRadius, 28);
      expect(e3.offset, const Offset(0, 10));
      expect(e3.color.a, closeTo(0.12, 0.001));

      // 浅色墨色取自文字色（EL-3）。
      expect(e3.color.r, closeTo(0x2A / 255, 0.01));
      expect(e3.color.g, closeTo(0x21 / 255, 0.01));
      expect(e3.color.b, closeTo(0x30 / 255, 0.01));
    });

    testWidgets('深色模式阴影一律纯黑（CM-4 / EL-2）', (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      for (final level in <AppShadowLevel>[
        AppShadowLevel.e1,
        AppShadowLevel.e2,
        AppShadowLevel.e3,
      ]) {
        final shadow = AppShadow.of(ctx, level).single;
        expect(shadow.color.r, 0);
        expect(shadow.color.g, 0);
        expect(shadow.color.b, 0);
      }
      expect(
        AppShadow.of(ctx, AppShadowLevel.e1).single.color.a,
        closeTo(0.30, 0.001),
      );
      expect(
        AppShadow.of(ctx, AppShadowLevel.e2).single.color.a,
        closeTo(0.40, 0.001),
      );
      expect(
        AppShadow.of(ctx, AppShadowLevel.e3).single.color.a,
        closeTo(0.50, 0.001),
      );
    });
  });

  group('设计令牌 · 字号', () {
    test('字号档位值符合规格，正文下限 11px', () {
      expect(AppTypography.display, 22);
      expect(AppTypography.h1, 20);
      expect(AppTypography.h2, 16);
      expect(AppTypography.h3, 15);
      expect(AppTypography.body, 14);
      expect(AppTypography.bodySm, 13);
      expect(AppTypography.caption, 12);
      expect(AppTypography.micro, 11);
      expect(AppTypography.nano, 12.5);

      final sizes = <double>[
        AppTypography.display,
        AppTypography.h1,
        AppTypography.h2,
        AppTypography.h3,
        AppTypography.body,
        AppTypography.bodySm,
        AppTypography.caption,
        AppTypography.micro,
      ];
      expect(sizes.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(11));
    });

    test('字号档位系数 0.92 / 1.00 / 1.15', () {
      expect(FontScale.factorOf(FontScale.small), 0.92);
      expect(FontScale.factorOf(FontScale.standard), 1.00);
      expect(FontScale.factorOf(FontScale.large), 1.15);
      expect(FontScale.resolveFactor('small'), 0.92);
      expect(FontScale.resolveFactor('standard'), 1.00);
      expect(FontScale.resolveFactor('large'), 1.15);
    });

    test('字号档位解析：未知键回落 standard', () {
      expect(FontScale.parse('small'), FontScale.small);
      expect(FontScale.parse('bogus'), FontScale.standard);
      expect(FontScale.resolveFactor('bogus'), 1.00);
    });
  });

  group('设计令牌 · 图标 / 热区 / 分隔线 / 空态', () {
    test('图标尺寸档位值符合规格', () {
      expect(AppIconSize.sm, 16);
      expect(AppIconSize.md, 18);
      expect(AppIconSize.lg, 20);
      expect(AppIconSize.xl, 24);
      expect(AppIconSize.x2xl, 28);
      expect(AppIconSize.x3xl, 40);
    });

    test('热区常量满足可访问性下限', () {
      expect(AppHitArea.minTap, greaterThanOrEqualTo(44));
      expect(AppHitArea.navItemHeight, greaterThanOrEqualTo(56));
      expect(AppHitArea.navItemMinWidth, greaterThanOrEqualTo(56));
      expect(AppHitArea.fab, greaterThanOrEqualTo(56));
      expect(AppHitArea.listTileMinHeight, greaterThanOrEqualTo(56));
      expect(AppHitArea.primaryButtonMinHeight, greaterThanOrEqualTo(48));
      expect(AppHitArea.avatarTap, greaterThanOrEqualTo(56));
      expect(AppHitArea.avatarGridItem, greaterThanOrEqualTo(64));
    });

    test('分隔线与空态常量符合规格', () {
      expect(AppDivider.thickness, 1);
      expect(AppEmptyState.iconSize, 40);
      expect(AppEmptyState.textSize, 13);
    });

    test('字号豁免表初始为空（走查结果驱动）', () {
      expect(AppFontScaleExemptions.cap, isEmpty);
    });
  });
}
