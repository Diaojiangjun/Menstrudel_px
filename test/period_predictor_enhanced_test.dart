import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/period_predictor.dart';

Period _p(int startDay, int duration) => Period(
      startDate: DateTime(2026, 1, startDay),
      endDate: DateTime(2026, 1, startDay + duration - 1),
      totalDays: duration,
    );

void main() {
  final now = DateTime(2026, 3, 1);

  group('estimateNextPeriodEnhanced', () {
    test('不足两轮经期时返回 null（诚实约束）', () {
      expect(PeriodPredictor.estimateNextPeriodEnhanced([], now), isNull);
      expect(PeriodPredictor.estimateNextPeriodEnhanced([_p(1, 5)], now), isNull);
    });

    test('异常间隔（如 200 天）不拉偏平均预测', () {
      // 用真实日期构造：正常 28/29 天 + 一个 200 天的异常值（超过 maxValidCycleLength 会被过滤）。
      final periods = <Period>[
        Period.fromDays(DateTime(2025, 5, 1), DateTime(2025, 5, 5)),
        Period.fromDays(DateTime(2025, 5, 29), DateTime(2025, 6, 2)), // 28
        Period.fromDays(DateTime(2025, 6, 26), DateTime(2025, 6, 30)), // 28
        // 下一次间隔 200 天，远超上限，应被剔除
        Period.fromDays(DateTime(2026, 1, 12), DateTime(2026, 1, 16)),
        Period.fromDays(DateTime(2026, 2, 9), DateTime(2026, 2, 13)), // 28
      ];
      final enhanced =
          PeriodPredictor.estimateNextPeriodEnhanced(periods, now);
      expect(enhanced, isNotNull);
      expect(enhanced!.averageCycleLength, greaterThanOrEqualTo(27));
      expect(enhanced.averageCycleLength, lessThanOrEqualTo(29));
      // 参与计算的是被过滤后的有效周期，不应包含 200 天异常值。
      expect(enhanced.basisCount, 3);
      expect(enhanced.confidence, isNotEmpty);
      expect(enhanced.rangeStartOffset, greaterThanOrEqualTo(1));
      expect(enhanced.explanation, contains('根据你最近'));
    });

    test('IQR 剔除温和异常值后仍给出合理预测', () {
      final periods = <Period>[
        Period.fromDays(DateTime(2025, 9, 1), DateTime(2025, 9, 5)),
        Period.fromDays(DateTime(2025, 9, 29), DateTime(2025, 10, 3)), // 28
        Period.fromDays(DateTime(2025, 10, 27), DateTime(2025, 10, 31)), // 28
        Period.fromDays(DateTime(2025, 11, 24), DateTime(2025, 11, 28)), // 28
        Period.fromDays(DateTime(2025, 12, 22), DateTime(2025, 12, 26)), // 28
      ];
      final enhanced =
          PeriodPredictor.estimateNextPeriodEnhanced(periods, now);
      expect(enhanced, isNotNull);
      expect(enhanced!.averageCycleLength, 28);
      // 4 个样本全部落在 28 天，离散度为 0 -> 区间至少 1 天、置信度较高。
      expect(enhanced.rangeStartOffset, 1);
      expect(enhanced.basisCount, 4);
    });

    test('增强方法与旧方法起止日一致（无异常数据时）', () {
      final periods = <Period>[
        Period.fromDays(DateTime(2025, 11, 1), DateTime(2025, 11, 5)),
        Period.fromDays(DateTime(2025, 11, 29), DateTime(2025, 12, 3)), // 28
      ];
      final old = PeriodPredictor.estimateNextPeriod(periods, now);
      final enhanced =
          PeriodPredictor.estimateNextPeriodEnhanced(periods, now);
      expect(old, isNotNull);
      expect(enhanced, isNotNull);
      expect(enhanced!.estimatedStartDate, old!.estimatedStartDate);
      expect(enhanced.estimatedEndDate, old.estimatedEndDate);
    });
  });
}
