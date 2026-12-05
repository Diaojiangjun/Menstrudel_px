import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cycle_models.dart';
import 'accent_theme.dart';
import 'app_colors.dart';
import 'design_tokens.dart';

export 'app_colors.dart';

/// 全局主题构建。
///
/// [AppTheme.build] 是**唯一**的主题构建入口：强调色 / 形状档位 / 字号档位
/// 都由 [CycleSettings] 驱动，改一处即全 App 生效。
class AppTheme {
  AppTheme._();

  /// 是否按深色语义解析（供不依赖 BuildContext 的纯逻辑测试使用）。
  static ThemeMode themeModeOf(CycleSettings settings) {
    switch (settings.themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  /// 类图约定的别名：与 [AppColors.of] 等价。
  static ColorPalette of(BuildContext context) => AppColors.of(context);

  /// 浅色主题下的状态栏样式：深色图标（浅色背景上用）。
  static const SystemUiOverlayStyle lightOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0x00000000),
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// 深色主题下的状态栏样式：浅色图标（深色背景上用）。
  static const SystemUiOverlayStyle darkOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0x00000000),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  /// 按当前主题解析状态栏样式。
  ///
  /// 无 AppBar 的页面（关于 / 隐私 / 锁屏 / 引导）必须用
  /// `AnnotatedRegion<SystemUiOverlayStyle>` 包裹，否则会沿用上一页的样式，
  /// 深色主题下出现「浅底白字」状态栏（真机实测对比度仅 1.24:1）。
  static SystemUiOverlayStyle overlayStyleOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? darkOverlayStyle
      : lightOverlayStyle;

  /// 浅色主题（默认档包装）。
  ///
  /// **getter 签名保持不变**：既有测试（qa_theme_darkmode / dark_theme_coverage /
  /// theme_mode）零改动即可通过；实际构建走 [build] 的默认档。
  static ThemeData get light => build(Brightness.light, CycleSettings());

  /// 深色主题（默认档包装）。
  ///
  /// **getter 签名保持不变**：见 [light]。
  static ThemeData get dark => build(Brightness.dark, CycleSettings());

  /// 按亮度 + 用户偏好构建主题。
  ///
  /// [settings] 决定强调色 / 字号档位 / 形状档位；[brightness] 决定明暗。
  /// 结果注入 [ZhixuTokens] 扩展，页面通过 `AppColors.of(context)` 取色。
  static ThemeData build(Brightness brightness, CycleSettings settings) {
    final dark = brightness == Brightness.dark;
    final base = dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    // 强调色：非法 key 回落玫瑰（默认档与改造前完全一致 → 零视觉回归）。
    final accent = AccentTheme.resolve(settings.accentTheme, brightness);
    final palette = ColorPalette.fromAccent(accent, brightness);

    // 形状档位：非法 key 回落标准档。
    final style = ShapeStyle.parse(settings.shapeStyle);
    final shape = ShapeTokens(
      style,
      ShapeStyle.radiusFactorOf(style),
      ShapeStyle.shadowFactorOf(style),
    );

    // 字号档位：非法 key 回落标准档（系统缩放在 builder 里再取 max）。
    final fontScaleKey = FontScale.parse(settings.fontScale).name;
    final fontFactor = FontScale.resolveFactor(settings.fontScale);

    final scheme = base.colorScheme.copyWith(
      primary: accent.primary,
      onPrimary: accent.onPrimary,
      primaryContainer: palette.roseSoft,
      onPrimaryContainer: accent.text,
      secondary: accent.primary,
      onSecondary: accent.onPrimary,
      secondaryContainer: palette.roseSoft,
      onSecondaryContainer: accent.text,
      surface: palette.bgCard,
      onSurface: palette.textPrimary,
      outline: palette.borderSubtle,
    );

    return base.copyWith(
      scaffoldBackgroundColor: palette.bgPage,
      colorScheme: scheme,
      textTheme: _textTheme(base.textTheme, palette),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bgPage,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: dark ? darkOverlayStyle : lightOverlayStyle,
        titleTextStyle: TextStyle(
          fontSize: AppTypography.h1,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppRadius.raw(AppRadiusToken.xl, style),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textSecondary,
          side: BorderSide(color: palette.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppRadius.raw(AppRadiusToken.pill, style),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: accent.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppRadius.raw(AppRadiusToken.md, style),
            ),
          ),
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(
            fontSize: AppTypography.h2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        ZhixuTokens(
          palette: palette,
          shape: shape,
          fontScaleKey: fontScaleKey,
          textScaleFactor: fontFactor,
        ),
      ],
    );
  }

  static TextTheme _textTheme(TextTheme base, ColorPalette palette) {
    return base.copyWith(
      titleLarge: TextStyle(
        fontSize: AppTypography.h1,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: AppTypography.h2,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: AppTypography.body,
        fontWeight: FontWeight.w500,
        color: palette.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: AppTypography.bodySm,
        fontWeight: FontWeight.w400,
        color: palette.textSecondary,
      ),
      labelMedium: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w500,
        color: palette.textSecondary,
      ),
    ).apply(fontFamilyFallback: _fallback);
  }

  /// CJK 文本里的「·」「—」等标点若主字体缺字形，会回退到 Roboto，
  /// 避免 Flutter 打印 "Unable to find a font" 警告。
  static const List<String> _fallback = [
    'Roboto',
    'Noto Sans SC',
    'PingFang SC',
    'Microsoft YaHei',
  ];
}
