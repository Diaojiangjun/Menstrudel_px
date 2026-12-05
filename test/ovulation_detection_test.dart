import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/app_mode_copy.dart';
import 'package:menstrudel/utils/cycle_phase_predictor.dart';

DailyLog _log(DateTime date, {double? bbt, LhTest? lh}) =>
    DailyLog(date: date, bbt: bbt, lhTest: lh);

PredictedCycle _predict({
  required DateTime start,
  int cycle = 28,
  int period = 5,
  List<DailyLog> logs = const <DailyLog>[],
}) {
  return CyclePhasePredictor.predictCycle(
    lastPeriodStartDate: start,
    averageCycleLength: cycle,
    averagePeriodDuration: period,
    logs: logs,
  );
}

void main() {
  final start = DateTime(2026, 12, 1);

  group('排卵日兜底预测', () {
    test('无记录时按平均周期 - 14 天反推', () {
      final pc = _predict(start: start);
      expect(pc.ovulationDay, DateTime(2026, 12, 15));
      expect(pc.ovulationSource, OvulationSource.predicted);
      expect(pc.isOvulationObserved, isFalse);
      expect(pc.fertileWindowStart, DateTime(2026, 12, 10));
      expect(pc.lutealStart, DateTime(2026, 12, 17));
      expect(pc.nextPeriodStart, DateTime(2026, 12, 29));
    });

    test('预测周期内阶段判定正确', () {
      final pc = _predict(start: start);
      expect(
        pc.getPhaseForDate(DateTime(2026, 12, 14)),
        CyclePhase.fertileWindow,
      );
      expect(pc.getPhaseForDate(DateTime(2026, 12, 15)), CyclePhase.ovulation);
      expect(pc.getPhaseForDate(DateTime(2026, 12, 17)), CyclePhase.luteal);
    });
  });

  group('排卵试纸', () {
    test('强阳当天作为排卵日', () {
      final pc = _predict(
        start: start,
        logs: <DailyLog>[_log(DateTime(2026, 12, 18), lh: LhTest.peak)],
      );
      expect(pc.ovulationDay, DateTime(2026, 12, 18));
      expect(pc.ovulationSource, OvulationSource.lhTest);
      expect(pc.isOvulationObserved, isTrue);
      // 易孕期随实测排卵日整体平移。
      expect(pc.fertileWindowStart, DateTime(2026, 12, 13));
    });

    test('仅有阳性时按次日估算', () {
      final pc = _predict(
        start: start,
        logs: <DailyLog>[_log(DateTime(2026, 12, 18), lh: LhTest.positive)],
      );
      expect(pc.ovulationDay, DateTime(2026, 12, 19));
      expect(pc.ovulationSource, OvulationSource.lhTest);
    });

    test('强阳优先于阳性', () {
      final pc = _predict(
        start: start,
        logs: <DailyLog>[
          _log(DateTime(2026, 12, 16), lh: LhTest.positive),
          _log(DateTime(2026, 12, 18), lh: LhTest.peak),
        ],
      );
      expect(pc.ovulationDay, DateTime(2026, 12, 18));
    });

    test('周期外的试纸记录不参与计算', () {
      final pc = _predict(
        start: start,
        logs: <DailyLog>[
          _log(DateTime(2026, 11, 30), lh: LhTest.peak),
          _log(DateTime(2026, 12, 29), lh: LhTest.peak),
        ],
      );
      expect(pc.ovulationSource, OvulationSource.predicted);
      expect(pc.ovulationDay, DateTime(2026, 12, 15));
    });
  });

  group('基础体温', () {
    List<DailyLog> buildTemps() {
      final logs = <DailyLog>[];
      // 12/1–12/6 低温期（36.4），12/7–12/9 升温（36.7）。
      for (var i = 0; i < 6; i++) {
        logs.add(_log(start.add(Duration(days: i)), bbt: 36.4));
      }
      for (var i = 6; i < 9; i++) {
        logs.add(_log(start.add(Duration(days: i)), bbt: 36.7));
      }
      return logs;
    }

    test('连续 3 天升温取升温前一天为排卵日', () {
      final pc = _predict(start: start, logs: buildTemps());
      expect(pc.ovulationDay, DateTime(2026, 12, 6));
      expect(pc.ovulationSource, OvulationSource.bbt);
      expect(pc.isOvulationObserved, isTrue);
    });

    test('升温不足 3 天时回落预测', () {
      final logs = buildTemps();
      logs.removeLast();
      final pc = _predict(start: start, logs: logs);
      expect(pc.ovulationSource, OvulationSource.predicted);
      expect(pc.ovulationDay, DateTime(2026, 12, 15));
    });

    test('低温样本不足 6 天时回落预测', () {
      final logs = <DailyLog>[
        for (var i = 2; i < 6; i++)
          _log(start.add(Duration(days: i)), bbt: 36.4),
        for (var i = 6; i < 9; i++)
          _log(start.add(Duration(days: i)), bbt: 36.7),
      ];
      final pc = _predict(start: start, logs: logs);
      expect(pc.ovulationSource, OvulationSource.predicted);
    });
  });

  group('来源文案', () {
    test('实测排卵日会在易孕文案中标注来源', () {
      final pc = _predict(
        start: start,
        logs: <DailyLog>[_log(DateTime(2026, 12, 18), lh: LhTest.peak)],
      );
      final text = fertileWindowText(pc);
      expect(text, contains('排卵日 12/18'));
      expect(text, contains('排卵试纸已测'));
    });

    test('预测排卵日不标注来源', () {
      final text = fertileWindowText(_predict(start: start));
      expect(text, contains('排卵日 12/15'));
      expect(text, isNot(contains('已测')));
      expect(text, isNot(contains('体温')));
    });
  });
}
