import 'package:flutter/material.dart';

import 'accent_theme.dart';
import 'design_tokens.dart';

/// App 颜色常量。
///
/// 语义色（rose / periwinkle / amber / sage / lavender）保留为 const，
/// 供图表、标签、图标使用；中性背景/文字色提供深色变体，UI 优先走
/// [AppColors.of] 或 `Theme.of(context)`，避免为深色模式全量重写模型层。
///
/// **注意**：本文件被 PDF / CSV 导出层禁止 import（报告恒浅色恒玫瑰）。
class AppColors {
  AppColors._();

  // —— 浅色中性色 ——
  static const Color bgPage = Color(0xFFFFF6F4);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color bgMuted = Color(0xFFFDEDF1);

  static const Color textPrimary = Color(0xFF2A2130);
  // 提高次要文字对比度，满足更严格的可读性要求。
  static const Color textSecondary = Color(0xFF6B6070);
  static const Color textTertiary = Color(0xFF746A78);

  static const Color borderSubtle = Color(0xFFF4E8EC);

  // —— 深色中性色（深色模式对比度达标）——
  static const Color darkBgPage = Color(0xFF18131C);
  static const Color darkBgCard = Color(0xFF26202C);
  static const Color darkBgMuted = Color(0xFF332B39);
  static const Color darkTextPrimary = Color(0xFFF7F0F4);
  static const Color darkTextSecondary = Color(0xFFD3C7D4);
  static const Color darkTextTertiary = Color(0xFFB3A6B6);
  static const Color darkBorderSubtle = Color(0xFF3B3241);

  // —— 语义色（保留，不随主题改变）——
  static const Color rosePrimary = Color(0xFFE15F86);
  static const Color roseDeep = Color(0xFFB23A63);
  static const Color roseSoft = Color(0xFFFDEDF1);

  static const Color periwinkle = Color(0xFF9DB4E8);
  static const Color periwinkleSoft = Color(0xFFE8ECFA);

  static const Color amber = Color(0xFFF5B360);
  static const Color sage = Color(0xFF7FB79A);
  static const Color lavender = Color(0xFFB896DE);

  /// 语义浅色底的深色替身。
  ///
  /// 浅色模式原样返回 [lightTint]（保证改造前后浅色视觉零差异），
  /// 深色模式回落到深色 muted 底，避免硬编码的浅粉/米色色块在深色页面上
  /// 过亮（真机表现为首页「快捷记录」4 个圆形像 4 个亮色块）。
  static Color softBackground(BuildContext context, Color lightTint) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkBgMuted
      : lightTint;

  /// context 感知的一组颜色：UI 迁移只需把 `AppColors.bgPage` 换成
  /// `AppColors.of(context).bgPage`（或直接读 Theme.of(context)）。
  ///
  /// 正常路径读 [ZhixuTokens] 扩展（随强调色 / 深浅色变化）；
  /// 无扩展时（例如裸 `MaterialApp` 的单测、未来的独立页面）回落
  /// [ColorPalette.legacy]，**完全等价于改造前**的行为，不会拿到 M3 默认紫。
  static ColorPalette of(BuildContext context) {
    final tokens = Theme.of(context).extension<ZhixuTokens>();
    if (tokens != null) return tokens.palette;
    return ColorPalette.legacy(Theme.of(context).brightness);
  }
}

/// 一组按当前主题解析后的颜色。
class ColorPalette {
  /// 页面底色。
  final Color bgPage;

  /// 卡片底色。
  final Color bgCard;

  /// 柔和底（图标块 / chip）。
  final Color bgMuted;

  /// 标题 / 正文色。
  final Color textPrimary;

  /// 副标题 / 说明文字色。
  final Color textSecondary;

  /// 弱提示 / 空态图标色。
  final Color textTertiary;

  /// 分隔线 / 细边色。
  final Color borderSubtle;

  /// 强调主色（跟随个性化设置）。
  final Color rosePrimary;

  /// 强调深变体（深底白字按钮底色）。
  final Color accentDeep;

  /// 卡片 / 柔和底色上的强调文字与图标色。
  ///
  /// 浅色模式沿用强调深变体（与改造前一致）；
  /// 深色模式改用亮强调色，否则深色卡片 / 深色浅底上对比度不足 3:1，文字发闷。
  final Color roseAccent;

  /// 强调浅底（深色模式回落 [bgMuted]）。
  final Color roseSoft;

  /// 压在强调主色上的前景色（逐档校验，不统一用白）。
  final Color onPrimary;

  /// 强调色光晕（AI 悬浮球）。
  final Color accentGlow;

  /// 语义色：矢车菊蓝（永不随强调色变化）。
  final Color periwinkle;

  /// 语义色：矢车菊蓝浅底。
  final Color periwinkleSoft;

  /// 语义色：琥珀。
  final Color amber;

  /// 语义色：鼠尾草绿。
  final Color sage;

  /// 语义色：薰衣草。
  final Color lavender;

  const ColorPalette({
    required this.bgPage,
    required this.bgCard,
    required this.bgMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.borderSubtle,
    required this.rosePrimary,
    required this.accentDeep,
    required this.roseAccent,
    required this.roseSoft,
    required this.onPrimary,
    required this.accentGlow,
    required this.periwinkle,
    required this.periwinkleSoft,
    required this.amber,
    required this.sage,
    required this.lavender,
  });

  /// 改造前的等价调色板：无 [ZhixuTokens] 扩展时的兜底路径。
  ///
  /// 必须与改造前 [AppColors.of] 的返回值**逐字段等价**，
  /// 否则任何未挂 AppTheme 的测试 / 预览会拿到 M3 默认紫色。
  static ColorPalette legacy(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorPalette(
      bgPage: dark ? AppColors.darkBgPage : AppColors.bgPage,
      bgCard: dark ? AppColors.darkBgCard : AppColors.bgCard,
      bgMuted: dark ? AppColors.darkBgMuted : AppColors.bgMuted,
      textPrimary: dark ? AppColors.darkTextPrimary : AppColors.textPrimary,
      textSecondary: dark
          ? AppColors.darkTextSecondary
          : AppColors.textSecondary,
      textTertiary: dark ? AppColors.darkTextTertiary : AppColors.textTertiary,
      borderSubtle: dark
          ? AppColors.darkBorderSubtle
          : AppColors.borderSubtle,
      rosePrimary: AppColors.rosePrimary,
      accentDeep: AppColors.roseDeep,
      roseAccent: dark ? AppColors.rosePrimary : AppColors.roseDeep,
      roseSoft: dark ? AppColors.darkBgMuted : AppColors.roseSoft,
      onPrimary: Colors.white,
      accentGlow: AppColors.rosePrimary,
      periwinkle: AppColors.periwinkle,
      periwinkleSoft: dark
          ? AppColors.darkBgMuted
          : AppColors.periwinkleSoft,
      amber: AppColors.amber,
      sage: AppColors.sage,
      lavender: AppColors.lavender,
    );
  }

  /// 按强调色调色板 + 深浅构造完整调色板。
  static ColorPalette fromAccent(
    AccentPalette accent,
    Brightness brightness,
  ) {
    final dark = brightness == Brightness.dark;
    return ColorPalette(
      bgPage: dark ? AppColors.darkBgPage : AppColors.bgPage,
      bgCard: dark ? AppColors.darkBgCard : AppColors.bgCard,
      bgMuted: dark ? AppColors.darkBgMuted : AppColors.bgMuted,
      textPrimary: dark ? AppColors.darkTextPrimary : AppColors.textPrimary,
      textSecondary: dark
          ? AppColors.darkTextSecondary
          : AppColors.textSecondary,
      textTertiary: dark ? AppColors.darkTextTertiary : AppColors.textTertiary,
      borderSubtle: dark
          ? AppColors.darkBorderSubtle
          : AppColors.borderSubtle,
      rosePrimary: accent.primary,
      accentDeep: accent.deep,
      roseAccent: accent.text,
      // 深色模式「强调色浅底」不带强调色调，统一回落 bgMuted（CM-5）。
      roseSoft: dark ? AppColors.darkBgMuted : accent.soft,
      onPrimary: accent.onPrimary,
      accentGlow: accent.glow,
      periwinkle: AppColors.periwinkle,
      periwinkleSoft: dark
          ? AppColors.darkBgMuted
          : AppColors.periwinkleSoft,
      amber: AppColors.amber,
      sage: AppColors.sage,
      lavender: AppColors.lavender,
    );
  }
}
