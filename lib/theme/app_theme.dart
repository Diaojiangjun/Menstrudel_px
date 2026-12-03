import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color bgPage = Color(0xFFFFF6F4);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color bgMuted = Color(0xFFFDEDF1);

  static const Color textPrimary = Color(0xFF2A2130);
  // 提高次要文字对比度，满足更严格的可读性要求。
  static const Color textSecondary = Color(0xFF6B6070);
  static const Color textTertiary = Color(0xFF746A78);

  static const Color borderSubtle = Color(0xFFF4E8EC);

  static const Color rosePrimary = Color(0xFFE15F86);
  static const Color roseDeep = Color(0xFFB23A63);
  static const Color roseSoft = Color(0xFFFDEDF1);

  static const Color periwinkle = Color(0xFF9DB4E8);
  static const Color periwinkleSoft = Color(0xFFE8ECFA);

  static const Color amber = Color(0xFFF5B360);
  static const Color sage = Color(0xFF7FB79A);
  static const Color lavender = Color(0xFFB896DE);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgPage,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.rosePrimary,
        secondary: AppColors.periwinkle,
        surface: AppColors.bgCard,
        onPrimary: Colors.white,
      ),
      textTheme: _textTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgPage,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        margin: EdgeInsets.zero,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          side: const BorderSide(color: AppColors.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.rosePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    // 全局回退链：CJK 文本里的「·」「—」等标点若主字体缺字形，会回退到
    // Roboto（含 U+00B7 等），避免 Flutter 打印 "Unable to find a font" 警告。
    const fallback = [
      'Roboto',
      'Noto Sans SC',
      'PingFang SC',
      'Microsoft YaHei',
    ];
    return base
        .copyWith(
          titleLarge: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          bodyLarge: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          bodyMedium: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
          labelMedium: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        )
        .apply(fontFamilyFallback: fallback);
  }
}
