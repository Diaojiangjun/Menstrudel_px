import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 全局设计令牌（间距 / 圆角 / 阴影 / 字号 / 图标 / 热区 / 分隔线 / 空态）。
///
/// **单一真相源**：所有间距、圆角、阴影、字号、图标尺寸、热区数值只允许出现在本文件。
/// 页面中禁止出现裸数字（由 `test/ui_polish_audit_test.dart` 源码扫描兜底）。
class AppSpacing {
  AppSpacing._();

  // —— 刻度 ——
  static const double sp2 = 2;
  static const double sp4 = 4;
  static const double sp6 = 6;
  static const double sp8 = 8;
  static const double sp12 = 12;
  static const double sp16 = 16;
  static const double sp18 = 18;
  static const double sp20 = 20;
  static const double sp22 = 22;
  static const double sp24 = 24;

  // —— 语义别名（页面级引用这些，不写刻度）——
  /// 页面左右安全边距。
  static const double pageH = sp22;

  /// 页面顶部留白。
  static const double pageTop = sp18;

  /// 页面底部留白。
  static const double pageBottom = sp8;

  /// 卡片之间垂直间距。
  static const double cardGap = sp16;

  /// 设置页卡片内边距。
  static const double cardPad = sp18;

  /// 图表 / 大卡内边距。
  static const double chartCardPad = sp20;

  /// 紧凑卡内边距。
  static const double compactPad = sp16;

  /// 36dp 图标底块 ↔ 标题间距。
  static const double leadGap = sp16;

  /// 标题 ↔ 副标题间距。
  static const double titleGap = sp2;
}

/// 圆角档位。
enum AppRadiusToken { xs, sm, md, lg, xl, pill }

/// 形状档位（影响圆角与阴影强度，不影响间距）。
enum ShapeStyle {
  /// 方正：圆角 ×0.70，阴影更弱。
  sharp,

  /// 标准：圆角 ×1.00，阴影现状观感。
  standard,

  /// 圆润：圆角 ×1.25，阴影略强。
  round;

  /// 解析设置里的字符串键；未知值回落 [standard]，不抛异常。
  static ShapeStyle parse(String key) {
    for (final s in ShapeStyle.values) {
      if (s.name == key) return s;
    }
    return ShapeStyle.standard;
  }

  /// 圆角缩放因子。
  static double radiusFactorOf(ShapeStyle s) {
    switch (s) {
      case ShapeStyle.sharp:
        return 0.70;
      case ShapeStyle.standard:
        return 1.00;
      case ShapeStyle.round:
        return 1.25;
    }
  }

  /// 阴影强度缩放因子。
  static double shadowFactorOf(ShapeStyle s) {
    switch (s) {
      case ShapeStyle.sharp:
        return 0.75;
      case ShapeStyle.standard:
        return 1.00;
      case ShapeStyle.round:
        return 1.20;
    }
  }
}

/// 形状令牌：随 [ZhixuTokens] 下发，无扩展时回落标准档。
class ShapeTokens {
  /// 当前形状档位。
  final ShapeStyle style;

  /// 圆角缩放因子。
  final double radiusFactor;

  /// 阴影强度缩放因子。
  final double shadowFactor;

  const ShapeTokens(this.style, this.radiusFactor, this.shadowFactor);

  /// 标准档（默认）。
  static const ShapeTokens standard = ShapeTokens(
    ShapeStyle.standard,
    1.0,
    1.0,
  );

  /// 从上下文解析；无 [ZhixuTokens] 扩展时回落标准档（保证改造前圆角值一致）。
  static ShapeTokens of(BuildContext context) {
    final tokens = Theme.of(context).extension<ZhixuTokens>();
    if (tokens == null) return standard;
    return tokens.shape;
  }
}

/// 圆角令牌表（显式整数表，不做系数取整）。
class AppRadius {
  AppRadius._();

  /// 三档 × 六 token 的显式圆角表。
  static const Map<ShapeStyle, Map<AppRadiusToken, double>> table = {
    ShapeStyle.sharp: {
      AppRadiusToken.xs: 4,
      AppRadiusToken.sm: 8,
      AppRadiusToken.md: 11,
      AppRadiusToken.lg: 14,
      AppRadiusToken.xl: 17,
      AppRadiusToken.pill: 999,
    },
    ShapeStyle.standard: {
      AppRadiusToken.xs: 4,
      AppRadiusToken.sm: 12,
      AppRadiusToken.md: 16,
      AppRadiusToken.lg: 20,
      AppRadiusToken.xl: 24,
      AppRadiusToken.pill: 999,
    },
    ShapeStyle.round: {
      AppRadiusToken.xs: 4,
      AppRadiusToken.sm: 15,
      AppRadiusToken.md: 20,
      AppRadiusToken.lg: 25,
      AppRadiusToken.xl: 30,
      AppRadiusToken.pill: 999,
    },
  };

  /// 取当前形状档位下的圆角值。
  static double of(BuildContext context, AppRadiusToken token) =>
      raw(token, ShapeTokens.of(context).style);

  /// 取指定形状档位下的圆角值（纯函数，便于单测）。
  static double raw(AppRadiusToken token, ShapeStyle style) =>
      table[style]![token]!;

  /// 当前形状档位下的 [BorderRadius]。
  static BorderRadius circular(BuildContext context, AppRadiusToken token) =>
      BorderRadius.circular(of(context, token));
}

/// 阴影层级。
enum AppShadowLevel {
  /// 无阴影。
  e0,

  /// 轻卡片。
  e1,

  /// 主卡 / 浮起块。
  e2,

  /// 仅悬浮元素（AI 球、悬浮导航）。
  e3,
}

/// 阴影令牌：墨色取自调色板文字色，深色模式一律纯黑。
class AppShadow {
  AppShadow._();

  /// 取当前形状档位下的阴影列表。
  static List<BoxShadow> of(BuildContext context, AppShadowLevel level) {
    if (level == AppShadowLevel.e0) return const <BoxShadow>[];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final factor = ShapeTokens.of(context).shadowFactor;

    // 深色模式一律用纯黑阴影（EL-2 / CM-4）；浅色墨色取自文字色（EL-3）。
    final ink = dark ? Colors.black : AppColors.of(context).textPrimary;

    final (alpha, blur, offsetY) = switch (level) {
      AppShadowLevel.e0 => (0.0, 0.0, 0.0),
      AppShadowLevel.e1 => (0.05, 16.0, 2.0),
      AppShadowLevel.e2 => (0.08, 24.0, 6.0),
      AppShadowLevel.e3 => (0.12, 28.0, 10.0),
    };
    final darkAlpha = switch (level) {
      AppShadowLevel.e0 => 0.0,
      AppShadowLevel.e1 => 0.30,
      AppShadowLevel.e2 => 0.40,
      AppShadowLevel.e3 => 0.50,
    };
    final effectiveAlpha = math.min(1.0, (dark ? darkAlpha : alpha) * factor);
    return <BoxShadow>[
      BoxShadow(
        color: ink.withValues(alpha: effectiveAlpha),
        blurRadius: blur * factor,
        offset: Offset(0, offsetY * factor),
      ),
    ];
  }
}

/// 字号档位（正文下限 11px）。
class AppTypography {
  AppTypography._();

  /// 页面大标题 / 关键数字。
  static const double display = 22;

  /// 页面标题。
  static const double h1 = 20;

  /// 区块标题 / 卡片主标题。
  static const double h2 = 16;

  /// 设置项标题 / 双行标题。
  static const double h3 = 15;

  /// 正文。
  static const double body = 14;

  /// 次要正文 / 卡片副标题。
  static const double bodySm = 13;

  /// 辅助说明。
  static const double caption = 12;

  /// 图表轴标签 / 底部导航文字（下限）。
  static const double micro = 11;

  /// 需要小数时的中间档。
  static const double nano = 12.5;
}

/// 文字样式集合：按字号档位 + 主题文字色解析。
class AppTextStyles {
  /// 页面大标题。
  final TextStyle display;

  /// 页面标题。
  final TextStyle h1;

  /// 卡片标题。
  final TextStyle h2;

  /// 分组小标题。
  final TextStyle h3;

  /// 正文。
  final TextStyle body;

  /// 次要正文。
  final TextStyle bodySm;

  /// 辅助说明。
  final TextStyle caption;

  /// 徽标 / 导航文字。
  final TextStyle micro;

  const AppTextStyles({
    required this.display,
    required this.h1,
    required this.h2,
    required this.h3,
    required this.body,
    required this.bodySm,
    required this.caption,
    required this.micro,
  });

  /// 从上下文解析（颜色随主题文字色）。
  static AppTextStyles of(BuildContext context) {
    final palette = AppColors.of(context);
    return AppTextStyles(
      display: TextStyle(
        fontSize: AppTypography.display,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
        height: 1.2,
      ),
      h1: TextStyle(
        fontSize: AppTypography.h1,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
        height: 1.2,
      ),
      h2: TextStyle(
        fontSize: AppTypography.h2,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
        height: 1.2,
      ),
      h3: TextStyle(
        fontSize: AppTypography.h3,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
        height: 1.2,
      ),
      body: TextStyle(
        fontSize: AppTypography.body,
        fontWeight: FontWeight.w500,
        color: palette.textPrimary,
        height: 1.45,
      ),
      bodySm: TextStyle(
        fontSize: AppTypography.bodySm,
        fontWeight: FontWeight.w400,
        color: palette.textSecondary,
        height: 1.45,
      ),
      caption: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w500,
        color: palette.textSecondary,
        height: 1.4,
      ),
      micro: TextStyle(
        fontSize: AppTypography.micro,
        fontWeight: FontWeight.w500,
        color: palette.textSecondary,
        height: 1.3,
      ),
    );
  }
}

/// 图标尺寸档位。
class AppIconSize {
  AppIconSize._();

  /// 16：chip 内图标、辅助说明图标。
  static const double sm = 16;

  /// 18：设置条目图标、卡片标题图标。
  static const double md = 18;

  /// 20：底部导航图标、关怀入口图标。
  static const double lg = 20;

  /// 24：入口宫格图标、空态图标。
  static const double xl = 24;

  /// 28：资料卡头像内图形。
  static const double x2xl = 28;

  /// 40：空态插画图标。
  static const double x3xl = 40;
}

/// 触控热区常量（视觉可小于热区，但热区不得缩减）。
class AppHitArea {
  AppHitArea._();

  /// 最小可点尺寸。
  static const double minTap = 44;

  /// 底部导航每项高。
  static const double navItemHeight = 56;

  /// 底部导航每项最小宽。
  static const double navItemMinWidth = 56;

  /// AI 悬浮球热区。
  static const double fab = 56;

  /// 设置条目行高。
  static const double listTileMinHeight = 56;

  /// 主按钮最小高。
  static const double primaryButtonMinHeight = 48;

  /// 资料卡头像热区。
  static const double avatarTap = 56;

  /// 头像网格项热区。
  static const double avatarGridItem = 64;
}

/// 分隔线。
class AppDivider {
  AppDivider._();

  /// 1dp。
  static const double thickness = 1;
}

/// 空态表达。
class AppEmptyState {
  AppEmptyState._();

  /// 空态图标尺寸。
  static const double iconSize = 40;

  /// 空态说明文字尺寸。
  static const double textSize = 13;
}

/// 字号缩放豁免表：页面 key → 局部上限系数。
///
/// 初始为空，由走查结果驱动逐条补入。正文不得 < 11px。
class AppFontScaleExemptions {
  AppFontScaleExemptions._();

  /// 局部降级上限（1.08）。
  static const Map<String, double> cap = <String, double>{};
}

/// 字号档位。
enum FontScale {
  /// 小：0.92。
  small,

  /// 标准：1.00。
  standard,

  /// 大：1.15。
  large;

  /// 解析设置里的字符串键；未知值回落 [standard]。
  static FontScale parse(String key) {
    for (final s in FontScale.values) {
      if (s.name == key) return s;
    }
    return FontScale.standard;
  }

  /// 档位系数。
  static double factorOf(FontScale s) {
    switch (s) {
      case FontScale.small:
        return 0.92;
      case FontScale.standard:
        return 1.00;
      case FontScale.large:
        return 1.15;
    }
  }

  /// 由设置键解析系数；未知键回落 1.00。
  static double resolveFactor(String key) => factorOf(parse(key));

  /// 最终缩放系数：max(用户档位, 系统 textScaler@14px)。
  ///
  /// 系统级可访问性优先：用户选「小」但系统放大到 1.3 时，最终取 1.3。
  static double effectiveFactor(BuildContext context, String key) {
    final user = resolveFactor(key);
    final system = MediaQuery.textScalerOf(context).scale(14) / 14;
    return math.max(user, system);
  }

  /// 最终缩放器（供 `MaterialApp.builder` 注入）。
  static TextScaler effective(BuildContext context, String key) =>
      TextScaler.linear(effectiveFactor(context, key));
}

/// 主题扩展：把「调色板 + 形状档位 + 字号档位」打包下发。
///
/// 页面通过 `Theme.of(context).extension<ZhixuTokens>()` 一次取全，
/// 避免多处 `InheritedWidget`。
@immutable
class ZhixuTokens extends ThemeExtension<ZhixuTokens> {
  /// 当前调色板。
  final ColorPalette palette;

  /// 当前形状令牌。
  final ShapeTokens shape;

  /// 字号档位键（'small' | 'standard' | 'large'）。
  final String fontScaleKey;

  /// 字号缩放系数（用户档位值；系统缩放在注入时再取 max）。
  final double textScaleFactor;

  const ZhixuTokens({
    required this.palette,
    required this.shape,
    required this.fontScaleKey,
    required this.textScaleFactor,
  });

  @override
  ZhixuTokens copyWith({
    ColorPalette? palette,
    ShapeTokens? shape,
    String? fontScaleKey,
    double? textScaleFactor,
  }) {
    return ZhixuTokens(
      palette: palette ?? this.palette,
      shape: shape ?? this.shape,
      fontScaleKey: fontScaleKey ?? this.fontScaleKey,
      textScaleFactor: textScaleFactor ?? this.textScaleFactor,
    );
  }

  @override
  ZhixuTokens lerp(covariant ZhixuTokens? other, double t) {
    if (other == null) return this;
    return ZhixuTokens(
      palette: t < 0.5 ? palette : other.palette,
      shape: t < 0.5 ? shape : other.shape,
      fontScaleKey: t < 0.5 ? fontScaleKey : other.fontScaleKey,
      textScaleFactor: t < 0.5 ? textScaleFactor : other.textScaleFactor,
    );
  }
}

/// 响应式布局断点与宽屏内容宽度。
///
/// 手机横屏（约 794dp）仍走单列布局；平板横屏（≥ 900dp）启用侧边导航
/// 与两列内容，避免卡片被拉得过宽。
class AppLayout {
  AppLayout._();

  /// 宽屏断点：宽度 ≥ 900dp 视为平板横屏。
  static const double wideBreakpoint = 900;

  /// 宽屏下主内容最大宽度（首页 / 日历两列）。
  static const double wideContentMaxWidth = 1000;

  /// 分析 / 关怀 / 设置等单列页面的阅读宽度上限。
  static const double readingMaxWidth = 720;

  /// 当前是否为宽屏（平板横屏）。
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideBreakpoint;
}
