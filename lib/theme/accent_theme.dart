import 'package:flutter/material.dart';

/// 强调色预设档位（6 档）。
///
/// 每档显式携带六个色值，便于单测逐一断言：
/// - [primary] 主色（图标 / 选中圆 / 开关 / 光晕）
/// - [soft] 浅底（卡片上的柔和强调底）
/// - [deep] 深变体（深底白字按钮底色、浅色模式下的强调文字色）
/// - [darkText] 深色模式下的强调文字色（深底上需更亮）
/// - [onPrimary] 压在主色上的前景色（**不统一用白**：亮主色白字对比度不足）
///
/// 语义色（周期阶段 / 症状 / 情绪 / 痛感）不在此表内：它们的优先级高于强调色，
/// 永不随强调色切换（见架构 §3.4 P-1 / P-2）。
class AccentOption {
  /// 稳定键（写入 `CycleSettings.accentTheme`）。
  final String key;

  /// 中文名（设置页展示）。
  final String label;

  /// 强调主色。
  final Color primary;

  /// 强调浅底。
  final Color soft;

  /// 强调深变体。
  final Color deep;

  /// 深色模式下的强调文字色。
  final Color darkText;

  /// 压在 [primary] 上的前景色。
  final Color onPrimary;

  const AccentOption({
    required this.key,
    required this.label,
    required this.primary,
    required this.soft,
    required this.deep,
    required this.darkText,
    required this.onPrimary,
  });
}

/// 由 [AccentOption] 派生出的「当前生效」强调色调色板。
class AccentPalette {
  /// 强调主色。
  final Color primary;

  /// 强调浅底（深色模式下由调用方回落为 `bgMuted`）。
  final Color soft;

  /// 强调深变体。
  final Color deep;

  /// 强调文字 / 图标变体（浅色 = [AccentOption.deep]，深色 = [AccentOption.darkText]）。
  final Color text;

  /// 压在主色上的前景色。
  final Color onPrimary;

  /// 光晕色（AI 悬浮球外扩阴影）。
  final Color glow;

  const AccentPalette({
    required this.primary,
    required this.soft,
    required this.deep,
    required this.text,
    required this.onPrimary,
    required this.glow,
  });
}

/// 强调色解析器：纯函数静态表，无 Flutter 上下文依赖，可直接单测。
class AccentTheme {
  AccentTheme._();

  /// 6 档预设（顺序即设置页展示顺序）。
  static const List<AccentOption> options = <AccentOption>[
    AccentOption(
      key: 'rose',
      label: '玫瑰',
      primary: Color(0xFFE15F86),
      soft: Color(0xFFFDEDF1),
      deep: Color(0xFFB23A63),
      darkText: Color(0xFFE15F86),
      onPrimary: Color(0xFFFFFFFF),
    ),
    AccentOption(
      key: 'lavender',
      label: '薰衣草',
      primary: Color(0xFFB896DE),
      soft: Color(0xFFF5F1F8),
      deep: Color(0xFF7E5FA8),
      darkText: Color(0xFFB896DE),
      onPrimary: Color(0xFF2A2130),
    ),
    AccentOption(
      key: 'periwinkle',
      label: '矢车菊蓝',
      primary: Color(0xFF6A7FB5),
      soft: Color(0xFFE8ECFA),
      deep: Color(0xFF4A5C8C),
      darkText: Color(0xFF9DB4E8),
      onPrimary: Color(0xFFFFFFFF),
    ),
    AccentOption(
      key: 'sage',
      label: '鼠尾草绿',
      primary: Color(0xFF5E9C7E),
      soft: Color(0xFFEFF7F2),
      deep: Color(0xFF3F7358),
      darkText: Color(0xFF7FB79A),
      onPrimary: Color(0xFFFFFFFF),
    ),
    AccentOption(
      key: 'peach',
      label: '蜜桃橙',
      primary: Color(0xFFE08A5F),
      soft: Color(0xFFFDF3EC),
      deep: Color(0xFFA5502C),
      darkText: Color(0xFFE0A07F),
      onPrimary: Color(0xFF2A2130),
    ),
    AccentOption(
      key: 'graphite',
      label: '石墨灰',
      primary: Color(0xFF6B6070),
      soft: Color(0xFFF2EFF4),
      deep: Color(0xFF4A4150),
      darkText: Color(0xFFB3A6B6),
      onPrimary: Color(0xFFFFFFFF),
    ),
  ];

  /// 按 key 取档位；未知 key 回落第 0 档（玫瑰），不抛异常。
  static AccentOption optionOf(String key) => options.firstWhere(
    (o) => o.key == key,
    orElse: () => options.first,
  );

  /// key 是否为已知档位。
  static bool isValid(String key) => options.any((o) => o.key == key);

  /// 解析当前生效的强调色调色板。
  ///
  /// [brightness] 只影响「强调文字色」的选择（浅色用深变体保证 5:1，
  /// 深色用亮变体保证深底可读）；主色与浅底保持不变。
  static AccentPalette resolve(String key, Brightness brightness) {
    final option = optionOf(key);
    final dark = brightness == Brightness.dark;
    return AccentPalette(
      primary: option.primary,
      soft: option.soft,
      deep: option.deep,
      text: dark ? option.darkText : option.deep,
      onPrimary: option.onPrimary,
      glow: option.primary,
    );
  }
}
