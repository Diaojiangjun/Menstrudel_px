import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/app_mode_copy.dart';

void main() {
  group('AppMode 解析', () {
    test('合法键解析为对应模式', () {
      expect(AppMode.parse('normal'), AppMode.normal);
      expect(AppMode.parse('tryingToConceive'), AppMode.tryingToConceive);
      expect(AppMode.parse('avoidingPregnancy'), AppMode.avoidingPregnancy);
    });

    test('未知键 / 空值回落普通模式，不抛异常', () {
      expect(AppMode.parse('pregnant'), AppMode.normal);
      expect(AppMode.parse(null), AppMode.normal);
      expect(AppMode.parse(''), AppMode.normal);
    });

    test('三种模式都有中文名与说明', () {
      expect(AppMode.normal.label, '普通');
      expect(AppMode.tryingToConceive.label, '备孕');
      expect(AppMode.avoidingPregnancy.label, '避孕');
      for (final mode in AppMode.values) {
        expect(mode.description, isNotEmpty);
      }
    });

    test('避孕模式免责声明强调不能替代避孕', () {
      expect(avoidingModeDisclaimer, contains('不能替代'));
      expect(avoidingModeDisclaimer, contains('避孕'));
      expect(avoidingModeDisclaimer, contains('失败率'));
    });
  });

  group('AppMode 持久化', () {
    test('设置 JSON 往返保留使用模式', () {
      final settings = CycleSettings()..appMode = 'avoidingPregnancy';
      final back = CycleSettings.fromJson(settings.toJson());
      expect(back.appMode, 'avoidingPregnancy');
      expect(AppMode.parse(back.appMode), AppMode.avoidingPregnancy);
    });

    test('旧备份缺少 appMode 时回落普通模式', () {
      final back = CycleSettings.fromJson({'onboardingDone': true});
      expect(back.appMode, 'normal');
      expect(AppMode.parse(back.appMode), AppMode.normal);
    });
  });

  group('备孕模式文案', () {
    test('无可预测周期时给出记录引导', () {
      expect(fertileWindowText(null), contains('记录两次经期后'));
    });

    test('有周期时展示易孕区间与排卵日', () {
      final cycle = PredictedCycle(
        menstruationStart: DateTime(2026, 12, 5),
        follicularStart: DateTime(2026, 12, 10),
        fertileWindowStart: DateTime(2026, 12, 13),
        ovulationDay: DateTime(2026, 12, 18),
        lutealStart: DateTime(2026, 12, 20),
        nextPeriodStart: DateTime(2027, 1, 2),
      );
      final text = fertileWindowText(cycle);
      expect(text, contains('易孕期 12/13–12/19'));
      expect(text, contains('排卵日 12/18'));
    });

    test('备孕建议提到基础体温与排卵试纸', () {
      expect(tryingModeTip, contains('基础体温'));
      expect(tryingModeTip, contains('排卵试纸'));
    });
  });
}
