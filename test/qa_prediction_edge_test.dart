// QA 独立测试（严过关 / Round 1）
// 角度：预测增强边界 —— 从 QA 自己的角度设计，覆盖工程师用例未触及的
// 「过长间隔被上限过滤」「全异常样本静默回退」「4 样本 IQR」「置信度分级」
// 「区间偏移 clamp」「旧方法不受增强方法影响」。
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/period_predictor.dart';

Period _p(DateTime start, int days) => Period.fromDays(
      start,
      start.add(Duration(days: days - 1)),
    );

void main() {
  final now = DateTime(2026, 3, 1);

  group('QA·增强预测边界', () {
    test('恰好两轮才预测：1 轮返回 null，2 轮返回非 null', () {
      expect(
        PeriodPredictor.estimateNextPeriodEnhanced(
          <Period>[_p(DateTime(2026, 1, 1), 5)],
          now,
        ),
        isNull,
      );
      final two = PeriodPredictor.estimateNextPeriodEnhanced(
        <Period>[
          _p(DateTime(2026, 1, 1), 5),
          _p(DateTime(2026, 1, 29), 5),
        ],
        now,
      );
      expect(two, isNotNull);
      expect(two!.averageCycleLength, 28);
      // 2 轮经期只有 1 个周期间隔参与计算：basisCount=1，区间最小 1 天，置信度 low
      expect(two.rangeStartOffset, 1);
      expect(two.confidence, 'low');
      expect(two.basisCount, 1);
    });

    test('明显过长间隔（>130 天）被上限过滤，不污染依据计数', () {
      final periods = <Period>[
        _p(DateTime(2025, 1, 1), 5),
        _p(DateTime(2025, 1, 29), 5), // 28
        _p(DateTime(2025, 2, 26), 5), // 28
        // 下一个间隔 400 天，超出 maxValidCycleLength=130
        _p(DateTime(2026, 4, 1), 5),
        _p(DateTime(2026, 4, 29), 5), // 28（相对上一轮）
      ];
      final r = PeriodPredictor.estimateNextPeriodEnhanced(periods, now);
      expect(r, isNotNull);
      expect(r!.basisCount, 3, reason: '仅 3 个有效间隔参与计算');
      expect(r.averageCycleLength, 28);
    });

    test('全部间隔非法时返回 null（静默回退旧 prediction），不抛异常', () {
      final periods = <Period>[
        _p(DateTime(2026, 1, 1), 2),
        _p(DateTime(2026, 1, 3), 2), // 间隔 2 天 < 下限 10
        _p(DateTime(2026, 1, 5), 2), // 间隔 2 天
      ];
      expect(
        PeriodPredictor.estimateNextPeriodEnhanced(periods, now),
        isNull,
      );
      // 旧方法同样返回 null，增强方法不得把非法数据「救活」
      expect(PeriodPredictor.estimateNextPeriod(periods, now), isNull);
    });

    test('4 个样本含一个温和异常（35 天）时 IQR 不误杀，仍给合理预测', () {
      final periods = <Period>[
        _p(DateTime(2025, 11, 1), 5),
        _p(DateTime(2025, 11, 29), 5), // 28
        _p(DateTime(2025, 12, 27), 5), // 28
        _p(DateTime(2026, 1, 24), 5), // 28
        _p(DateTime(2026, 2, 28), 5), // 35
      ];
      final r = PeriodPredictor.estimateNextPeriodEnhanced(periods, now);
      expect(r, isNotNull);
      // 近期加权中位数应落在 28~35 之间，不应被拉到异常大值
      expect(r!.averageCycleLength, greaterThanOrEqualTo(28));
      expect(r.averageCycleLength, lessThanOrEqualTo(35));
      expect(r.rangeStartOffset, greaterThanOrEqualTo(1));
      expect(r.rangeStartOffset, lessThanOrEqualTo(14), reason: '区间偏移需 clamp 到 14');
      expect(r.explanation, contains('根据你最近'));
    });

    test('置信度分级：大样本低离散 high，中等样本 medium', () {
      // 6 个连续 28 天间隔 -> spread 0、count 5 -> high
      final base = DateTime(2025, 10, 1);
      final stable = <Period>[
        for (var i = 0; i < 6; i++) _p(base.add(Duration(days: 28 * i)), 5),
      ];
      final high = PeriodPredictor.estimateNextPeriodEnhanced(stable, now);
      expect(high, isNotNull);
      expect(high!.confidence, 'high');
      expect(high.basisCount, 5);

      // 4 轮经期 -> 3 个样本间隔 -> medium（spread<=14）
      final four = <Period>[
        _p(DateTime(2025, 11, 3), 5),
        _p(DateTime(2025, 12, 1), 5),
        _p(DateTime(2025, 12, 29), 5), // 28
        _p(DateTime(2026, 1, 26), 5), // 28
      ];
      final medium = PeriodPredictor.estimateNextPeriodEnhanced(four, now);
      expect(medium, isNotNull);
      expect(medium!.confidence, 'medium');
      expect(medium.basisCount, 3);
    });

    test('旧预测方法不受增强实现影响（回归保护）', () {
      final periods = <Period>[
        _p(DateTime(2025, 12, 1), 5),
        _p(DateTime(2025, 12, 29), 5),
      ];
      final old = PeriodPredictor.estimateNextPeriod(periods, now);
      expect(old, isNotNull);
      expect(old!.averageCycleLength, 28);
      expect(old.averagePeriodDuration, 5);
    });
  });
}
