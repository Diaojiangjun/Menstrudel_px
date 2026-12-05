import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';

void main() {
  group('Medication 模型', () {
    test('JSON 往返保留名称 / 剂量 / 时间 / 开关', () {
      final med = Medication(
        id: 'm1',
        name: '布洛芬',
        dose: '200mg',
        hour: 8,
        minute: 30,
        enabled: false,
      );

      final back = Medication.fromJson(med.toJson());

      expect(back.id, 'm1');
      expect(back.name, '布洛芬');
      expect(back.dose, '200mg');
      expect(back.hour, 8);
      expect(back.minute, 30);
      expect(back.enabled, isFalse);
    });

    test('时间越界自动收敛到合法范围', () {
      final med = Medication.fromJson({'name': '铁剂', 'hour': 99, 'minute': -5});
      expect(med.hour, 23);
      expect(med.minute, 0);
      expect(med.enabled, isTrue);
    });

    test('缺少名称视为无效数据', () {
      expect(
        () => Medication.fromJson({'dose': '1 片'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('设置中的服药提醒', () {
    test('完整往返并保留顺序', () {
      final settings = CycleSettings()
        ..medications.addAll(<Medication>[
          Medication(id: 'a', name: '铁剂', dose: '1 片', hour: 9),
          Medication(id: 'b', name: '维生素 D', hour: 21, minute: 15),
        ]);

      final back = CycleSettings.fromJson(settings.toJson());

      expect(back.medications, hasLength(2));
      expect(back.medications.first.name, '铁剂');
      expect(back.medications.first.hour, 9);
      expect(back.medications.last.name, '维生素 D');
      expect(back.medications.last.minute, 15);
    });

    test('坏条目只丢弃该条，其余保留', () {
      final back = CycleSettings.fromJson({
        'medications': <dynamic>[
          <String, dynamic>{'id': 'ok', 'name': '钙片', 'hour': 12},
          <String, dynamic>{'dose': '缺少名称'},
          'not-a-map',
        ],
      });

      expect(back.medications, hasLength(1));
      expect(back.medications.single.name, '钙片');
    });

    test('旧备份缺少 medications 时为空列表', () {
      final back = CycleSettings.fromJson({'onboardingDone': true});
      expect(back.medications, isEmpty);
    });
  });
}
