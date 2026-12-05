import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/notification_service.dart';

void main() {
  group('提醒设置持久化', () {
    test('记录提醒 / 静默时段 / 忽略的异常 id 可完整往返', () {
      final settings = CycleSettings()
        ..logReminderEnabled = true
        ..logReminderHour = 20
        ..logReminderMinute = 30
        ..quietHoursEnabled = false
        ..quietStartHour = 23
        ..quietEndHour = 7
        ..dismissedAnomalyIds = ['cycle-short', 'long-gap'];

      final back = CycleSettings.fromJson(settings.toJson());

      expect(back.logReminderEnabled, isTrue);
      expect(back.logReminderHour, 20);
      expect(back.logReminderMinute, 30);
      expect(back.quietHoursEnabled, isFalse);
      expect(back.quietStartHour, 23);
      expect(back.quietEndHour, 7);
      expect(back.dismissedAnomalyIds, ['cycle-short', 'long-gap']);
    });

    test('旧备份缺少新字段时回落默认值', () {
      final back = CycleSettings.fromJson({'onboardingDone': true});
      expect(back.logReminderEnabled, isFalse);
      expect(back.logReminderHour, 21);
      expect(back.logReminderMinute, 0);
      expect(back.quietHoursEnabled, isTrue);
      expect(back.quietStartHour, 22);
      expect(back.quietEndHour, 8);
      expect(back.dismissedAnomalyIds, isEmpty);
    });

    test('字段类型损坏时只坏该字段', () {
      final back = CycleSettings.fromJson({
        'logReminderEnabled': 'not-a-bool',
        'logReminderHour': '晚上九点',
        'quietHoursEnabled': 1,
      });
      expect(back.logReminderEnabled, isFalse);
      expect(back.logReminderHour, 21);
      expect(back.quietHoursEnabled, isTrue);
    });
  });

  group('静默时段校正', () {
    test('跨零点静默时段内的提醒顺延到结束时刻', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 23,
          minute: 15,
          quietHoursEnabled: true,
          quietStartHour: 22,
          quietEndHour: 8,
        ),
        (8, 0),
      );
    });

    test('静默时段内（凌晨）同样顺延', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 3,
          minute: 0,
          quietHoursEnabled: true,
          quietStartHour: 22,
          quietEndHour: 8,
        ),
        (8, 0),
      );
    });

    test('静默时段外的提醒保持原时刻', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 21,
          minute: 0,
          quietHoursEnabled: true,
          quietStartHour: 22,
          quietEndHour: 8,
        ),
        (21, 0),
      );
    });

    test('结束时刻本身已不在静默时段内', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 8,
          minute: 0,
          quietHoursEnabled: true,
          quietStartHour: 22,
          quietEndHour: 8,
        ),
        (8, 0),
      );
    });

    test('关闭静默时段时不调整时刻', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 23,
          minute: 0,
          quietHoursEnabled: false,
          quietStartHour: 22,
          quietEndHour: 8,
        ),
        (23, 0),
      );
    });

    test('不跨零点的静默时段同样生效', () {
      expect(
        NotificationService.effectiveReminderTime(
          hour: 13,
          minute: 30,
          quietHoursEnabled: true,
          quietStartHour: 12,
          quietEndHour: 14,
        ),
        (14, 0),
      );
    });
  });
}
