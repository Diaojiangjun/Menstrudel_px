import '../models/cycle_models.dart';

/// 根据最近一次经期首日与平均周期 / 经期长度，推算本轮各阶段关键日。
///
/// 排卵日优先使用真实记录：
/// 1. 排卵试纸：强阳当天；仅有阳性则次日；
/// 2. 基础体温：连续 3 天高于前 6 天均值 0.2℃，取升温前一天；
/// 3. 兜底：按黄体期 14 天反推（平均周期 - 14）。
///
/// 仅适用于自然周期（未服用避孕药）。
class CyclePhasePredictor {
  static const int _lutealPhaseLength = 14;
  static const double _bbtRiseThreshold = 0.2;
  static const int _bbtBaselineDays = 6;
  static const int _bbtHighDays = 3;

  static PredictedCycle predictCycle({
    required DateTime lastPeriodStartDate,
    required int averageCycleLength,
    required int averagePeriodDuration,
    List<DailyLog> logs = const <DailyLog>[],
  }) {
    final predictedOvulation = lastPeriodStartDate.add(
      Duration(days: averageCycleLength - _lutealPhaseLength),
    );
    final detected = _detectOvulation(
      cycleStart: lastPeriodStartDate,
      cycleLength: averageCycleLength,
      logs: logs,
    );
    final ovulationDay = detected?.$1 ?? predictedOvulation;
    final source = detected?.$2 ?? OvulationSource.predicted;
    final fertileStart = ovulationDay.subtract(const Duration(days: 5));
    // 易孕期持续到排卵后 1 天，黄体期从排卵后第 2 天开始。
    final lutealStart = ovulationDay.add(const Duration(days: 2));

    return PredictedCycle(
      menstruationStart: lastPeriodStartDate,
      follicularStart: lastPeriodStartDate.add(
        Duration(days: averagePeriodDuration),
      ),
      fertileWindowStart: fertileStart,
      ovulationDay: ovulationDay,
      lutealStart: lutealStart,
      nextPeriodStart: lastPeriodStartDate.add(
        Duration(days: averageCycleLength),
      ),
      ovulationSource: source,
    );
  }

  /// 返回（排卵日，来源）；记录不足或无可信信号时返回 null。
  static (DateTime, OvulationSource)? _detectOvulation({
    required DateTime cycleStart,
    required int cycleLength,
    required List<DailyLog> logs,
  }) {
    final start = _day(cycleStart);
    final endExclusive = start.add(Duration(days: cycleLength));
    bool inWindow(DateTime date) {
      final day = _day(date);
      return !day.isBefore(start) && day.isBefore(endExclusive);
    }

    final inCycle = logs.where((log) => inWindow(log.date)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (inCycle.isEmpty) return null;

    // 1) 排卵试纸：强阳优先；仅有阳性则按次日排卵估算。
    DateTime? peak;
    DateTime? positive;
    for (final log in inCycle) {
      if (log.lhTest == LhTest.peak) peak = _day(log.date);
      if (log.lhTest == LhTest.positive) positive = _day(log.date);
    }
    if (peak != null) return (peak, OvulationSource.lhTest);
    if (positive != null) {
      return (positive.add(const Duration(days: 1)), OvulationSource.lhTest);
    }

    // 2) 基础体温：连续 3 天高于前 6 天均值 0.2℃。
    final temps = <(DateTime, double)>[];
    for (final log in inCycle) {
      final bbt = log.bbt;
      if (bbt == null || bbt < 34 || bbt > 42) continue;
      temps.add((_day(log.date), bbt));
    }
    temps.sort((a, b) => a.$1.compareTo(b.$1));

    for (var i = _bbtBaselineDays; i <= temps.length - _bbtHighDays; i++) {
      // 升温的 3 天必须是连续日期，避免稀疏记录误判。
      var consecutive = true;
      for (var j = 1; j < _bbtHighDays; j++) {
        if (temps[i + j].$1.difference(temps[i + j - 1].$1).inDays != 1) {
          consecutive = false;
          break;
        }
      }
      if (!consecutive) continue;

      var baseline = 0.0;
      for (var k = 0; k < _bbtBaselineDays; k++) {
        baseline += temps[i - _bbtBaselineDays + k].$2;
      }
      baseline /= _bbtBaselineDays;

      var shifted = true;
      for (var j = 0; j < _bbtHighDays; j++) {
        if (temps[i + j].$2 < baseline + _bbtRiseThreshold) {
          shifted = false;
          break;
        }
      }
      if (!shifted) continue;

      // 体温升高发生在排卵之后：取升温前一天作为排卵日。
      return (
        temps[i].$1.subtract(const Duration(days: 1)),
        OvulationSource.bbt,
      );
    }
    return null;
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
