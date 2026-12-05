import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/export_service.dart';

void main() {
  group('DailyLog 扩展字段', () {
    test('新字段可完整 JSON 往返', () {
      final log = DailyLog(
        date: DateTime(2026, 12, 5),
        flow: FlowRate.medium,
        painLevel: PainLevel.mild,
        moods: const {'平静'},
        symptoms: const {'腹痛'},
        symptomIntensity: const {'腹痛': 3},
        weight: 52.5,
        note: '备注',
        clots: true,
        bbt: 36.6,
        sleepHours: 7.5,
        cervicalMucus: CervicalMucus.eggWhite,
        lhTest: LhTest.peak,
        createdAt: DateTime(2026, 12, 5, 12),
      );

      final back = DailyLog.fromJson(log.toJson());

      expect(back.clots, isTrue);
      expect(back.bbt, 36.6);
      expect(back.sleepHours, 7.5);
      expect(back.cervicalMucus, CervicalMucus.eggWhite);
      expect(back.lhTest, LhTest.peak);
      expect(back.symptoms, contains('腹痛'));
      expect(back.intensityOf('腹痛'), 3);
    });

    test('未记录强度时按「轻」处理', () {
      final log = DailyLog(date: DateTime(2026, 12, 5), symptoms: const {'头痛'});
      expect(log.intensityOf('头痛'), 1);
      expect(symptomIntensityLabel(1), '轻');
      expect(symptomIntensityLabel(2), '中');
      expect(symptomIntensityLabel(3), '重');
    });

    test('旧记录没有新字段时回落默认值', () {
      final back = DailyLog.fromJson({
        'date': '2026-12-05T00:00:00.000',
        'flow': 1,
        'painLevel': 0,
        'moods': <String>[],
        'symptoms': <String>[],
      });
      expect(back.clots, isFalse);
      expect(back.bbt, isNull);
      expect(back.sleepHours, isNull);
      expect(back.cervicalMucus, isNull);
      expect(back.lhTest, isNull);
    });

    test('症状库包含规划中的常见症状', () {
      final labels = Symptom.values.map((s) => s.label).toSet();
      expect(labels, containsAll(['腹痛', '关节痛', '腹泻', '便秘', '潮热', '心悸', '水肿']));
    });
  });

  group('CSV 扩展列', () {
    test('导入时解析血块 / BBT / 睡眠 / 宫颈粘液 / 排卵试纸', () async {
      final dir = await Directory.systemTemp.createTemp('zhixu_csv_fields_');
      final file = File('${dir.path}/fields.csv');
      await file.writeAsString(
        'date,flow,pain,moods,symptoms,weight,note,clots,bbt,sleep,cervicalMucus,lhTest\n'
        '2026-12-05,3,1,"平静","腹痛",52.5,"备注",1,36.6,7.5,3,2\n',
      );

      final logs = await ExportService.importCsv(file);

      expect(logs, hasLength(1));
      final log = logs.first;
      expect(log.clots, isTrue);
      expect(log.bbt, 36.6);
      expect(log.sleepHours, 7.5);
      expect(log.cervicalMucus, CervicalMucus.eggWhite);
      expect(log.lhTest, LhTest.peak);

      await dir.delete(recursive: true);
    });

    test('导入时解析症状强度列', () async {
      final dir = await Directory.systemTemp.createTemp('zhixu_csv_intensity_');
      final file = File('${dir.path}/intensity.csv');
      final row = <String>[
        '2026-12-05', // date
        '0', // flow
        '0', // pain
        '""', // moods
        '"腹痛;头痛"', // symptoms
        '', // weight
        '', // note
        '0', // clots
        '', // bbt
        '', // sleep
        '', // cervicalMucus
        '', // lhTest
        '"腹痛:3;头痛:2"', // symptomIntensity
      ].join(',');
      await file.writeAsString(
        'date,flow,pain,moods,symptoms,weight,note,clots,bbt,sleep,cervicalMucus,lhTest,symptomIntensity\n'
        '$row\n',
      );

      final logs = await ExportService.importCsv(file);

      expect(logs, hasLength(1));
      expect(logs.first.intensityOf('腹痛'), 3);
      expect(logs.first.intensityOf('头痛'), 2);

      await dir.delete(recursive: true);
    });

    test('旧版 7 列 CSV 仍可导入，新字段为空', () async {
      final dir = await Directory.systemTemp.createTemp('zhixu_csv_legacy_');
      final file = File('${dir.path}/legacy.csv');
      await file.writeAsString(
        'date,flow,pain,moods,symptoms,weight,note\n'
        '2026-12-04,2,0,"开心","",,\n',
      );

      final logs = await ExportService.importCsv(file);

      expect(logs, hasLength(1));
      expect(logs.first.clots, isFalse);
      expect(logs.first.bbt, isNull);
      expect(logs.first.cervicalMucus, isNull);

      await dir.delete(recursive: true);
    });
  });
}
