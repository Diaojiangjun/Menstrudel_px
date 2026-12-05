// 强调色单测：6 档预设色值 / 非法 key 回落 / ColorScheme 注入 / legacy 兜底 /
// 语义色优先级（阶段四色不随强调色变化）。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/theme/accent_theme.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/theme/design_tokens.dart';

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
  group('强调色 · 预设表', () {
    test('6 档预设的六个色值逐个断言', () {
      expect(AccentTheme.options.length, 6);

      AccentOption option(String key) =>
          AccentTheme.options.firstWhere((o) => o.key == key);

      final rose = option('rose');
      expect(rose.label, '玫瑰');
      expect(rose.primary, const Color(0xFFE15F86));
      expect(rose.soft, const Color(0xFFFDEDF1));
      expect(rose.deep, const Color(0xFFB23A63));
      expect(rose.darkText, const Color(0xFFE15F86));
      expect(rose.onPrimary, const Color(0xFFFFFFFF));

      final lavender = option('lavender');
      expect(lavender.primary, const Color(0xFFB896DE));
      expect(lavender.soft, const Color(0xFFF5F1F8));
      expect(lavender.deep, const Color(0xFF7E5FA8));
      expect(lavender.darkText, const Color(0xFFB896DE));
      expect(lavender.onPrimary, const Color(0xFF2A2130));

      final periwinkle = option('periwinkle');
      expect(periwinkle.primary, const Color(0xFF6A7FB5));
      expect(periwinkle.soft, const Color(0xFFE8ECFA));
      expect(periwinkle.deep, const Color(0xFF4A5C8C));
      expect(periwinkle.darkText, const Color(0xFF9DB4E8));
      expect(periwinkle.onPrimary, const Color(0xFFFFFFFF));

      final sage = option('sage');
      expect(sage.primary, const Color(0xFF5E9C7E));
      expect(sage.soft, const Color(0xFFEFF7F2));
      expect(sage.deep, const Color(0xFF3F7358));
      expect(sage.darkText, const Color(0xFF7FB79A));
      expect(sage.onPrimary, const Color(0xFFFFFFFF));

      final peach = option('peach');
      expect(peach.primary, const Color(0xFFE08A5F));
      expect(peach.soft, const Color(0xFFFDF3EC));
      expect(peach.deep, const Color(0xFFA5502C));
      expect(peach.darkText, const Color(0xFFE0A07F));
      expect(peach.onPrimary, const Color(0xFF2A2130));

      final graphite = option('graphite');
      expect(graphite.primary, const Color(0xFF6B6070));
      expect(graphite.soft, const Color(0xFFF2EFF4));
      expect(graphite.deep, const Color(0xFF4A4150));
      expect(graphite.darkText, const Color(0xFFB3A6B6));
      expect(graphite.onPrimary, const Color(0xFFFFFFFF));
    });

    test('默认档（rose）主色与既有品牌色完全一致 → 零视觉回归', () {
      expect(AccentTheme.options.first.key, 'rose');
      expect(AccentTheme.options.first.primary, AppColors.rosePrimary);
    });

    test('非法 key 回落 rose，不抛异常', () {
      expect(AccentTheme.optionOf('bogus').key, 'rose');
      expect(AccentTheme.optionOf('').key, 'rose');
      expect(AccentTheme.resolve('bogus', Brightness.light).primary,
          AppColors.rosePrimary);
      expect(AccentTheme.isValid('bogus'), isFalse);
      expect(AccentTheme.isValid('rose'), isTrue);
    });

    test('onPrimary 不统一用白：亮主色档改墨色前景（CM-2）', () {
      final lavender = AccentTheme.optionOf('lavender');
      final peach = AccentTheme.optionOf('peach');
      expect(lavender.onPrimary, isNot(Colors.white));
      expect(peach.onPrimary, isNot(Colors.white));
      // 白字对比度不足 3:1，改墨色后达标。
      expect(_contrast(lavender.primary, Colors.white), lessThan(3));
      expect(_contrast(peach.primary, Colors.white), lessThan(3));
      expect(_contrast(lavender.primary, lavender.onPrimary),
          greaterThanOrEqualTo(3));
      expect(_contrast(peach.primary, peach.onPrimary), greaterThanOrEqualTo(3));
    });

    test('全部 6 档：主色与 onPrimary 对比度 ≥ 3:1（图形元素底线）', () {
      for (final option in AccentTheme.options) {
        expect(
          _contrast(option.primary, option.onPrimary),
          greaterThanOrEqualTo(3),
          reason: '${option.label} 主色与前景对比度不足 3:1',
        );
      }
    });

    test('全部 6 档：强调文字色在卡片底上 ≥ 4.5:1（正文底线）', () {
      for (final option in AccentTheme.options) {
        final lightText = option.deep;
        // 规格说明（PRD §5.1 / 架构 §3.1）承诺浅色与深色下文字变体对比度
        // 均 ≥ 4.5:1。peach 的文字变体已按 QA 复算修正为 #A5502C
        // （白卡 5.55:1 / soft 底 5.08:1），6 档现已全部达标。
        expect(
          _contrast(lightText, AppColors.bgCard),
          greaterThanOrEqualTo(4.5),
          reason: '${option.label} 浅色模式强调文字对比度不足 4.5:1',
        );
        expect(
          _contrast(option.darkText, AppColors.darkBgCard),
          greaterThanOrEqualTo(4.5),
          reason: '${option.label} 深色模式强调文字对比度不足',
        );
        // 强调文字也可能落在自身 soft 浅底上（强调色标签 / 选中态底块），
        // 该组合同样必须达到 4.5:1（peach 曾在此处只有 3.93:1，已修正）。
        expect(
          _contrast(lightText, option.soft),
          greaterThanOrEqualTo(4.5),
          reason: '${option.label} 强调文字在自身浅底上对比度不足 4.5:1',
        );
      }
    });

    test('resolve：浅色用 deep 作文字色，深色用 darkText', () {
      final light = AccentTheme.resolve('sage', Brightness.light);
      expect(light.text, const Color(0xFF3F7358));
      final dark = AccentTheme.resolve('sage', Brightness.dark);
      expect(dark.text, const Color(0xFF7FB79A));
      // 主色不随明暗变化。
      expect(light.primary, dark.primary);
    });
  });

  group('强调色 · ColorScheme 注入', () {
    test('AppTheme.build 后 colorScheme.primary == accent.primary', () {
      for (final option in AccentTheme.options) {
        final settings = CycleSettings()..accentTheme = option.key;
        final theme = AppTheme.build(Brightness.light, settings);
        expect(theme.colorScheme.primary, option.primary);
        expect(theme.colorScheme.onPrimary, option.onPrimary);
        expect(theme.colorScheme.onPrimaryContainer, option.deep);
        expect(theme.colorScheme.primaryContainer, option.soft);
      }
    });

    test('深色模式：强调浅底回落 bgMuted（CM-5）', () {
      final settings = CycleSettings()..accentTheme = 'lavender';
      final theme = AppTheme.build(Brightness.dark, settings);
      expect(theme.colorScheme.primaryContainer, AppColors.darkBgMuted);
      expect(theme.colorScheme.onPrimaryContainer, const Color(0xFFB896DE));
    });

    test('ZhixuTokens 扩展随主题下发', () {
      final settings = CycleSettings()
        ..accentTheme = 'sage'
        ..fontScale = 'large'
        ..shapeStyle = 'round';
      final theme = AppTheme.build(Brightness.light, settings);
      final tokens = theme.extension<ZhixuTokens>();
      expect(tokens, isNotNull);
      expect(tokens!.palette.rosePrimary, const Color(0xFF5E9C7E));
      expect(tokens.fontScaleKey, 'large');
      expect(tokens.textScaleFactor, 1.15);
      expect(tokens.shape.style, ShapeStyle.round);
      expect(tokens.shape.radiusFactor, 1.25);
    });

    testWidgets('AppColors.of(context).rosePrimary == scheme.primary',
        (WidgetTester tester) async {
      final settings = CycleSettings()..accentTheme = 'peach';
      final theme = AppTheme.build(Brightness.light, settings);
      Color? resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              resolved = AppColors.of(context).rosePrimary;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, theme.colorScheme.primary);
      expect(resolved, const Color(0xFFE08A5F));
    });
  });

  group('强调色 · legacy 兜底', () {
    test('无 ZhixuTokens 扩展时回落改造前行为（不会拿到 M3 默认紫）', () {
      final legacy = ColorPalette.legacy(Brightness.light);
      expect(legacy.bgPage, AppColors.bgPage);
      expect(legacy.bgCard, AppColors.bgCard);
      expect(legacy.bgMuted, AppColors.bgMuted);
      expect(legacy.textPrimary, AppColors.textPrimary);
      expect(legacy.textSecondary, AppColors.textSecondary);
      expect(legacy.textTertiary, AppColors.textTertiary);
      expect(legacy.borderSubtle, AppColors.borderSubtle);
      expect(legacy.rosePrimary, AppColors.rosePrimary);
      expect(legacy.roseAccent, AppColors.roseDeep);
      expect(legacy.roseSoft, AppColors.roseSoft);
      expect(legacy.accentDeep, AppColors.roseDeep);
      expect(legacy.onPrimary, Colors.white);
      expect(legacy.periwinkle, AppColors.periwinkle);
      expect(legacy.amber, AppColors.amber);
      expect(legacy.sage, AppColors.sage);
      expect(legacy.lavender, AppColors.lavender);
    });

    test('legacy 深色档与改造前等价', () {
      final legacy = ColorPalette.legacy(Brightness.dark);
      expect(legacy.bgPage, AppColors.darkBgPage);
      expect(legacy.bgCard, AppColors.darkBgCard);
      expect(legacy.bgMuted, AppColors.darkBgMuted);
      expect(legacy.textPrimary, AppColors.darkTextPrimary);
      expect(legacy.textSecondary, AppColors.darkTextSecondary);
      expect(legacy.textTertiary, AppColors.darkTextTertiary);
      expect(legacy.borderSubtle, AppColors.darkBorderSubtle);
      expect(legacy.rosePrimary, AppColors.rosePrimary);
      expect(legacy.roseAccent, AppColors.rosePrimary);
      expect(legacy.roseSoft, AppColors.darkBgMuted);
    });

    testWidgets('裸 MaterialApp（不挂 AppTheme）下 AppColors.of 仍取玫瑰色',
        (WidgetTester tester) async {
      Color? primary;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              primary = AppColors.of(context).rosePrimary;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(primary, AppColors.rosePrimary);
      expect(primary, isNot(const Color(0xFF6750A4)));
    });
  });

  group('语义色优先级（P-1 / P-2）', () {
    test('周期阶段四色是模型层常量，不受强调色影响', () {
      // 模型层语义色一行不改：无论强调色如何切换，这四个值恒定。
      expect(CyclePhase.menstruation.color, const Color(0xFFE15F86));
      expect(CyclePhase.follicular.color, const Color(0xFF9DB4E8));
      expect(CyclePhase.fertileWindow.color, const Color(0xFFF5B360));
      expect(CyclePhase.luteal.color, const Color(0xFFB896DE));
    });

    test('切强调色时语义色与阶段色都不变', () {
      // 用不同强调色构建主题，验证语义色常量与阶段色都未被污染。
      for (final option in AccentTheme.options) {
        final settings = CycleSettings()..accentTheme = option.key;
        final theme = AppTheme.build(Brightness.light, settings);
        // 语义色仍是 AppColors 的原值。
        expect(theme.colorScheme.surface, AppColors.bgCard);
        expect(AppColors.periwinkle, const Color(0xFF9DB4E8));
        expect(AppColors.amber, const Color(0xFFF5B360));
        expect(AppColors.sage, const Color(0xFF7FB79A));
        expect(AppColors.lavender, const Color(0xFFB896DE));
        // 阶段色未被强调色注入。
        expect(CyclePhase.follicular.color, const Color(0xFF9DB4E8));
        expect(CyclePhase.luteal.color, const Color(0xFFB896DE));
      }
    });

    test('AccentTheme.periwinkle 不覆盖 AppColors.periwinkle（红线）', () {
      // 两者是不同命名空间：强调色档 periwinkle 的主色是 #6A7FB5，
      // 语义色 AppColors.periwinkle 是 #9DB4E8，**禁止**互相引用。
      expect(AccentTheme.optionOf('periwinkle').primary,
          const Color(0xFF6A7FB5));
      expect(AppColors.periwinkle, const Color(0xFF9DB4E8));
      expect(
        AccentTheme.optionOf('periwinkle').primary ==
            AppColors.periwinkle,
        isFalse,
      );
    });
  });
}
