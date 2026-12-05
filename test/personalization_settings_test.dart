// 个性化持久化单测：CycleSettings 5 个新字段 / HomeModule 归一化 /
// 旧备份兼容 / fontScale=max(用户, 系统)。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/models/personalization.dart';
import 'package:menstrudel/theme/design_tokens.dart';

void main() {
  group('CycleSettings · 5 个个性化字段', () {
    test('默认值符合规格', () {
      final settings = CycleSettings();
      expect(settings.accentTheme, 'rose');
      expect(settings.fontScale, 'standard');
      expect(settings.shapeStyle, 'standard');
      expect(settings.homeModules, isEmpty,
          reason: '构造时保持空表，由 normalized 归一化');
      expect(settings.normalizedHomeModules, HomeModule.defaultMap());
      expect(settings.avatarId, isNull);
    });

    test('toJson 含 5 个新键', () {
      final json = CycleSettings().toJson();
      expect(json.containsKey('accentTheme'), isTrue);
      expect(json.containsKey('fontScale'), isTrue);
      expect(json.containsKey('shapeStyle'), isTrue);
      expect(json.containsKey('homeModules'), isTrue);
      expect(json.containsKey('avatarId'), isTrue);
    });

    test('toJson / fromJson 往返一致', () {
      final settings = CycleSettings()
        ..accentTheme = 'lavender'
        ..fontScale = 'large'
        ..shapeStyle = 'round'
        ..homeModules = <String, bool>{'quickLog': false}
        ..avatarId = 'mint';

      final restored = CycleSettings.fromJson(settings.toJson());
      expect(restored.accentTheme, 'lavender');
      expect(restored.fontScale, 'large');
      expect(restored.shapeStyle, 'round');
      expect(restored.normalizedHomeModules['quickLog'], isFalse);
      expect(restored.normalizedHomeModules['cycleCard'], isTrue);
      expect(restored.avatarId, 'mint');
    });

    test('旧备份（缺全部新键）回落默认且不抛异常', () {
      final restored = CycleSettings.fromJson(<String, dynamic>{
        'defaultCycleLength': 30,
        'themeMode': 'dark',
      });
      expect(restored.defaultCycleLength, 30);
      expect(restored.themeMode, 'dark');
      expect(restored.accentTheme, 'rose');
      expect(restored.fontScale, 'standard');
      expect(restored.shapeStyle, 'standard');
      expect(restored.normalizedHomeModules, HomeModule.defaultMap());
      expect(restored.avatarId, isNull);
    });

    test('未知 accentTheme / fontScale / shapeStyle 不抛异常，解析层回落', () {
      final restored = CycleSettings.fromJson(<String, dynamic>{
        'accentTheme': 'bogus',
        'fontScale': 'huge',
        'shapeStyle': 'weird',
      });
      expect(restored.accentTheme, 'bogus');
      expect(FontScale.parse(restored.fontScale), FontScale.standard);
      expect(ShapeStyle.parse(restored.shapeStyle), ShapeStyle.standard);
    });

    test('API Key 绝不进入设置 JSON', () {
      expect(CycleSettings().toJson().containsKey('apiKey'), isFalse);
    });
  });

  group('HomeModule · 归一化', () {
    test('defaultMap 全开，且 cycleCard 不可关闭', () {
      final defaults = HomeModule.defaultMap();
      expect(defaults.length, 5);
      expect(defaults.values.every((v) => v), isTrue);
      expect(HomeModule.cycleCard.closable, isFalse);
      expect(HomeModule.quickLog.closable, isTrue);
    });

    test('缺失键补默认', () {
      final normalized = HomeModule.normalized(<String, bool>{
        'quickLog': false,
      });
      expect(normalized['quickLog'], isFalse);
      expect(normalized['todayStatus'], isTrue);
      expect(normalized['chart'], isTrue);
      expect(normalized['reminder'], isTrue);
    });

    test('多余键丢弃（白名单化）', () {
      final normalized = HomeModule.normalized(<String, bool>{
        'quickLog': false,
        'evilModule': true,
      });
      expect(normalized.containsKey('evilModule'), isFalse);
      expect(normalized.length, 5);
    });

    test('cycleCard 恒为 true（即使显式传 false）', () {
      final normalized = HomeModule.normalized(<String, bool>{
        'cycleCard': false,
      });
      expect(normalized['cycleCard'], isTrue);
    });

    test('null 输入回落全开', () {
      expect(HomeModule.normalized(null), HomeModule.defaultMap());
    });

    test('enabledKeys / isEnabled 过滤结果正确', () {
      final raw = <String, bool>{'quickLog': false, 'chart': true};
      final enabled = HomeModule.enabledKeys(raw);
      expect(enabled.contains('chart'), isTrue);
      expect(enabled.contains('quickLog'), isFalse);
      expect(enabled.contains('cycleCard'), isTrue);
      expect(HomeModule.isEnabled(raw, 'chart'), isTrue);
      expect(HomeModule.isEnabled(raw, 'quickLog'), isFalse);
      expect(HomeModule.isEnabled(raw, 'cycleCard'), isTrue);
    });

    test('CycleSettings.normalizedHomeModules 强制 cycleCard 恒 true', () {
      final settings = CycleSettings()
        ..homeModules = <String, bool>{'cycleCard': false, 'reminder': false};
      expect(settings.normalizedHomeModules['cycleCard'], isTrue);
      expect(settings.normalizedHomeModules['reminder'], isFalse);
    });
  });

  group('fontScale · max(用户档位, 系统缩放)', () {
    testWidgets('系统缩放为 1.0 时，最终系数 = max(用户档位, 1.0)',
        (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.0)),
          child: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      // 系统缩放优先：系统为 1.0 时「小」档不会低于 1.0（可访问性优先）。
      expect(FontScale.effectiveFactor(ctx, 'small'), 1.0);
      expect(FontScale.effectiveFactor(ctx, 'standard'), 1.0);
      expect(FontScale.effectiveFactor(ctx, 'large'), 1.15);
    });

    testWidgets('系统放大 1.3 时，用户选「小」也取 1.3（可访问性优先）',
        (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(FontScale.effectiveFactor(ctx, 'small'), closeTo(1.3, 0.001));
      expect(FontScale.effectiveFactor(ctx, 'standard'), closeTo(1.3, 0.001));
      expect(FontScale.effectiveFactor(ctx, 'large'), 1.3);
    });

    testWidgets('系统缩小时仍取用户档位', (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(0.8)),
          child: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(FontScale.effectiveFactor(ctx, 'small'), 0.92);
      expect(FontScale.effectiveFactor(ctx, 'standard'), 1.0);
      expect(FontScale.effectiveFactor(ctx, 'large'), 1.15);
    });

    testWidgets('effective 返回线性缩放器', (WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.0)),
          child: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final scaler = FontScale.effective(ctx, 'large');
      expect(scaler.scale(14), closeTo(14 * 1.15, 0.001));
    });
  });
}
