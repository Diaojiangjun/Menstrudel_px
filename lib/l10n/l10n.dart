import 'package:flutter/widgets.dart';

import 'app_language.dart';
import 'app_strings.dart';

/// 多语言入口。
///
/// 设计要点：
/// - **中文原文即 key**：简体中文直接返回原文，繁体 / 英文查词典，缺词自动回落中文，
///   因此可以逐页迁移而不出现空文案。
/// - 全局 [L10n.current] 在每次 `MaterialApp` 构建前根据设置更新；
///   服务层（通知 / 报告 / 导出错误）无需 `BuildContext` 也能取到当前语言。
/// - 带变量文案使用 `{name}` 占位符，例如
///   `tr('已记录 {n} 天', {'n': 12})`。
class L10n {
  L10n._();

  static AppLanguage _current = AppLanguage.zhCN;

  /// 当前生效语言（默认简体中文，兼容既有测试与老用户）。
  static AppLanguage get current => _current;

  /// 把设置值解析为实际语言；`system` 时读取系统语言列表。
  static AppLanguage resolve(String? setting, {List<Locale>? systemLocales}) {
    switch (setting) {
      case AppLanguage.settingZhCN:
        return AppLanguage.zhCN;
      case AppLanguage.settingZhTW:
        return AppLanguage.zhTW;
      case AppLanguage.settingEn:
        return AppLanguage.en;
      default:
        break;
    }
    final locales =
        systemLocales ?? WidgetsBinding.instance.platformDispatcher.locales;
    for (final locale in locales) {
      if (locale.languageCode == 'zh') {
        final script = locale.scriptCode;
        final country = locale.countryCode;
        if (script == 'Hant' ||
            country == 'TW' ||
            country == 'HK' ||
            country == 'MO') {
          return AppLanguage.zhTW;
        }
        return AppLanguage.zhCN;
      }
      if (locale.languageCode == 'en') return AppLanguage.en;
    }
    return AppLanguage.zhCN;
  }

  /// 根据设置刷新全局语言（在构建 `MaterialApp` 前调用）。
  static void apply(String? setting, {List<Locale>? systemLocales}) {
    _current = resolve(setting, systemLocales: systemLocales);
  }

  /// `MaterialApp.locale`：`system` 返回 null，交给 Flutter 按系统解析。
  static Locale? localeOf(String? setting) {
    switch (setting) {
      case AppLanguage.settingZhCN:
        return const Locale('zh', 'CN');
      case AppLanguage.settingZhTW:
        return const Locale('zh', 'TW');
      case AppLanguage.settingEn:
        return const Locale('en');
      default:
        return null;
    }
  }

  /// `Intl.defaultLocale` 使用的标签（日期 / 数字格式化）。
  static String get localeTag {
    switch (_current) {
      case AppLanguage.zhCN:
        return 'zh_CN';
      case AppLanguage.zhTW:
        return 'zh_TW';
      case AppLanguage.en:
        return 'en_US';
    }
  }

  /// 当前语言是否为英文（用于部分英文语序调整）。
  static bool get isEnglish => _current == AppLanguage.en;
}

/// 取词：中文原文 → 当前语言；`args` 替换 `{name}` 占位符。
String tr(String source, [Map<String, Object?>? args]) =>
    AppStrings.translate(L10n.current, source, args);
