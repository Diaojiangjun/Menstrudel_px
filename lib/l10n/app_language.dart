/// 支持的语言。
///
/// 设置值使用字符串（与 `CycleSettings.themeMode` 的做法一致）：
/// `'system'` / `'zh'` / `'zh_TW'` / `'en'`。
enum AppLanguage {
  /// 简体中文（默认）。
  zhCN,

  /// 繁體中文。
  zhTW,

  /// English。
  en;

  /// 跟随系统。
  static const String settingSystem = 'system';

  /// 简体中文。
  static const String settingZhCN = 'zh';

  /// 繁體中文。
  static const String settingZhTW = 'zh_TW';

  /// English。
  static const String settingEn = 'en';
}
