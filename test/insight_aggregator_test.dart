import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/insight_aggregator.dart';

Period _period(String start, String end) =>
    Period.fromDays(DateTime.parse(start), DateTime.parse(end));

DailyLog _log(String date, List<String> symptoms) =>
    DailyLog(date: DateTime.parse(date), symptoms: symptoms.toSet());

void main() {
  group('周期对比', () {
    test('按相邻经期首日计算长度并过滤异常值', () {
      final periods = [
        _period('2026-01-01', '2026-01-05'),
        _period('2026-01-29', '2026-02-02'),
        _period('2026-02-26', '2026-03-02'),
        _period('2026-12-01', '2026-12-05'), // 与上一轮间隔过久，应被过滤
      ];
      final out = buildCycleComparisons(periods);
      expect(out.map((e) => e.length).toList(), [28, 28]);
      expect(out.first.startDate, DateTime(2026, 1, 1));
      expect(out.last.startDate, DateTime(2026, 1, 29));
    });

    test('不足两次经期时返回空', () {
      expect(buildCycleComparisons([]), isEmpty);
      expect(
        buildCycleComparisons([_period('2026-01-01', '2026-01-05')]),
        isEmpty,
      );
    });
  });

  group('症状 × 周期阶段', () {
    final periods = [
      _period('2026-01-01', '2026-01-05'),
      _period('2026-01-29', '2026-02-02'),
      _period('2026-02-26', '2026-03-02'),
    ];

    test('按实际阶段归类并统计天数', () {
      final logs = [
        _log('2026-01-02', ['头痛']), // 经期
        _log('2026-01-07', ['痘痘']), // 卵泡期
        _log('2026-01-12', ['乏力']), // 易孕期
        _log('2026-01-12', ['乏力']), // 同一天重复记录只算一次
        _log('2026-01-20', ['腹胀', '腰酸']), // 黄体期
      ];
      final stats = buildSymptomPhaseStats(
        periods: periods,
        logs: logs,
        fallbackCycleLength: 28,
        fallbackPeriodLength: 5,
      );

      expect(stats.map((e) => e.phase).toList(), [
        CyclePhase.menstruation,
        CyclePhase.follicular,
        CyclePhase.fertileWindow,
        CyclePhase.luteal,
      ]);
      expect(stats[0].counts, {'头痛': 1});
      expect(stats[0].symptomDays, 1);
      expect(stats[2].counts, {'乏力': 1});
      expect(stats[2].symptomDays, 1);
      expect(stats[3].counts, {'腹胀': 1, '腰酸': 1});
      expect(stats[3].symptomDays, 1);
      expect(stats[3].total, 2);
    });

    test('最后一轮延迟的症状归入黄体期', () {
      // 2/26 起按 28 天推算下次经期为 3/26，3/30 属于延迟。
      final logs = [
        _log('2026-03-30', ['头痛']),
      ];
      final stats = buildSymptomPhaseStats(
        periods: [_period('2026-02-26', '2026-03-02')],
        logs: logs,
        fallbackCycleLength: 28,
        fallbackPeriodLength: 5,
      );
      expect(stats.single.phase, CyclePhase.luteal);
      expect(stats.single.counts, {'头痛': 1});
    });

    test('无症状记录时返回空', () {
      expect(
        buildSymptomPhaseStats(
          periods: periods,
          logs: const [],
          fallbackCycleLength: 28,
          fallbackPeriodLength: 5,
        ),
        isEmpty,
      );
    });
  });
}
