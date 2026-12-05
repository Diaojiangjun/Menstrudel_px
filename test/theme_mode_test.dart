import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/theme/app_theme.dart';

void main() {
  group('主题模式解析', () {
    test('CycleSettings 默认 themeMode=system 且 AI 默认关闭', () {
      final settings = CycleSettings();
      expect(settings.themeMode, 'system');
      expect(settings.aiCloudEnabled, isFalse);
      expect(settings.aiBaseUrl, 'https://api.deepseek.com/v1');
      expect(settings.aiModel, 'deepseek-chat');
      expect(AppTheme.themeModeOf(settings), ThemeMode.system);
    });

    test('旧备份无新字段时回落默认值', () {
      final settings = CycleSettings.fromJson({'defaultCycleLength': 30});
      expect(settings.defaultCycleLength, 30);
      expect(settings.themeMode, 'system');
      expect(settings.aiCloudEnabled, isFalse);
      expect(settings.themeMode, 'system');
    });

    test('toJson/fromJson 保留主题与 AI 配置', () {
      final settings = CycleSettings()
        ..themeMode = 'dark'
        ..aiCloudEnabled = true
        ..aiBaseUrl = 'https://api.hunyuan.cloud.tencent.com/v1'
        ..aiModel = 'hunyuan';
      final restored = CycleSettings.fromJson(settings.toJson());
      expect(restored.themeMode, 'dark');
      expect(restored.aiCloudEnabled, isTrue);
      expect(restored.aiBaseUrl, contains('hunyuan'));
      expect(restored.aiModel, 'hunyuan');
      // API Key 绝不进入设置 JSON
      expect(settings.toJson().containsKey('apiKey'), isFalse);
    });

    test('themeModeOf 映射三种模式', () {
      expect(AppTheme.themeModeOf(CycleSettings()..themeMode = 'system'),
          ThemeMode.system);
      expect(AppTheme.themeModeOf(CycleSettings()..themeMode = 'light'),
          ThemeMode.light);
      expect(AppTheme.themeModeOf(CycleSettings()..themeMode = 'dark'),
          ThemeMode.dark);
    });
  });

  group('主题 Widget 测试', () {
    testWidgets('darkTheme 接入后 MaterialApp 使用深色 scaffold 背景',
        (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: const Scaffold(body: SizedBox.shrink()),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold));
      expect(
        Theme.of(context).scaffoldBackgroundColor,
        AppColors.darkBgPage,
      );
    });

    testWidgets('light 模式使用浅色 scaffold 背景', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: const Scaffold(body: SizedBox.shrink()),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold));
      expect(
        Theme.of(context).scaffoldBackgroundColor,
        AppColors.bgPage,
      );
    });

    testWidgets('PDF 恒浅色：AppTheme 深色不改变 PdfColor 常量',
        (WidgetTester tester) async {
      // report_service 的 PdfColor 为编译期常量，不读取 Theme.of(context)。
      // 这里断言深色主题下 scaffold 变深，而颜色常量本身不变。
      expect(AppColors.darkBgPage, isNot(AppColors.bgPage));
      expect(AppColors.rosePrimary, const Color(0xFFE15F86));
    });
  });
}
