import 'app_language.dart';
import 'strings_common.dart';
import 'strings_content.dart';
import 'strings_insights.dart';
import 'strings_log_calendar.dart';
import 'strings_onboarding_lock.dart';
import 'strings_services.dart';
import 'strings_settings.dart';

/// 多语言词典（以中文原文为 key）。
///
/// 各功能域的词典分散在 `strings_*.dart`，此处统一合并；
/// 缺词时回落中文原文，保证任何页面都不会出现空白文案。
class AppStrings {
  AppStrings._();

  static final Map<String, String> _en = <String, String>{
    ...enCommon,
    ...enContent,
    ...enLogCalendar,
    ...enInsights,
    ...enSettings,
    ...enOnboardingLock,
    ...enServices,
  };

  static final Map<String, String> _tw = <String, String>{
    ...twCommon,
    ...twContent,
    ...twLogCalendar,
    ...twInsights,
    ...twSettings,
    ...twOnboardingLock,
    ...twServices,
  };

  /// 当前已收录词条数（测试用）。
  static int get enCount => _en.length;
  static int get twCount => _tw.length;

  static String translate(
    AppLanguage language,
    String source, [
    Map<String, Object?>? args,
  ]) {
    var template = switch (language) {
      AppLanguage.zhCN => source,
      AppLanguage.zhTW => _tw[source] ?? source,
      AppLanguage.en => _en[source] ?? source,
    };
    if (args == null || args.isEmpty) return template;
    args.forEach((key, value) {
      template = template.replaceAll('{$key}', value == null ? '' : '$value');
    });
    return template;
  }
}
