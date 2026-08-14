import '../models/cycle_models.dart';

/// 根据最近一次经期首日与平均周期 / 经期长度，推算本轮各阶段关键日。
///
/// 移植自 Menstrudel 的 CyclePhasePredictor：
/// 黄体期固定按 14 天反推排卵日，再推导出易孕期窗口与下一轮经期。
/// 仅适用于自然周期（未服用避孕药）。
class CyclePhasePredictor {
  static const int _lutealPhaseLength = 14;

  static PredictedCycle predictCycle({
    required DateTime lastPeriodStartDate,
    required int averageCycleLength,
    required int averagePeriodDuration,
  }) {
    final ovulationDayOffset = averageCycleLength - _lutealPhaseLength;
    final ovulationDay =
        lastPeriodStartDate.add(Duration(days: ovulationDayOffset - 1));
    final fertileStart = ovulationDay.subtract(const Duration(days: 5));
    final lutealStart = ovulationDay.add(const Duration(days: 2));

    return PredictedCycle(
      menstruationStart: lastPeriodStartDate,
      follicularStart: lastPeriodStartDate.add(Duration(days: averagePeriodDuration)),
      fertileWindowStart: fertileStart,
      ovulationDay: ovulationDay,
      lutealStart: lutealStart,
      nextPeriodStart: lastPeriodStartDate.add(Duration(days: averageCycleLength)),
    );
  }
}
