import 'dart:math';
import '../models/cycle_models.dart';
import '../utils/constants.dart';

/// 基于已记录的 [Period] 列表计算周期统计并预测下次经期。
///
/// 移植自开源项目 Menstrudel 的 PeriodPredictor：
/// 用相邻经期首日之差得到周期长度，过滤掉异常值后取平均，
/// 再据此推算下次经期的起止日。
class PeriodPredictor {
  static const int _defaultCycleLength = 28;
  static const int _minPeriodsLogged = 2;

  /// 计算有效周期长度（相邻经期首日之差，落在 [minValidCycleLength, maxValidCycleLength] 内）。
  static List<int> _getValidCycleLengths(List<Period> periods) {
    if (periods.length < _minPeriodsLogged) return [];

    final sortedPeriods = List<Period>.from(periods)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    final List<int> cycleLengths = [];
    for (int i = 0; i < sortedPeriods.length - 1; i++) {
      final days = sortedPeriods[i + 1].startDate
          .difference(sortedPeriods[i].startDate)
          .inDays;
      if (days >= minValidCycleLength && days <= maxValidCycleLength) {
        cycleLengths.add(days);
      }
    }
    return cycleLengths;
  }

  /// 计算各次经期的有效持续天数。
  static List<int> _getValidPeriodDurations(List<Period> periods) {
    final List<int> durations = [];
    for (final period in periods) {
      if (period.totalDays > 0) durations.add(period.totalDays);
    }
    return durations;
  }

  /// 预测下次经期的起止日及平均周期 / 经期长度。
  static PeriodPredictionResult? estimateNextPeriod(
    List<Period> periods,
    DateTime now,
  ) {
    if (periods.length < _minPeriodsLogged) return null;

    final sortedPeriods = List<Period>.from(periods)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    final validCycleLengths = _getValidCycleLengths(sortedPeriods);
    if (validCycleLengths.isEmpty) return null;
    final averageCycleLength =
        (validCycleLengths.reduce((a, b) => a + b) / validCycleLengths.length)
            .round();

    final periodDurations = _getValidPeriodDurations(sortedPeriods);
    if (periodDurations.isEmpty) return null;
    final averagePeriodDuration =
        (periodDurations.reduce((a, b) => a + b) / periodDurations.length)
            .round();

    if (averageCycleLength <= 0 || averagePeriodDuration <= 0) return null;

    final lastPeriodStartDate = sortedPeriods.last.startDate;
    final estimatedStartDate =
        lastPeriodStartDate.add(Duration(days: averageCycleLength));
    final estimatedEndDate =
        estimatedStartDate.add(Duration(days: averagePeriodDuration - 1));

    final today = DateTime(now.year, now.month, now.day);
    final startOfEstimatedDate = DateTime(
      estimatedStartDate.year,
      estimatedStartDate.month,
      estimatedStartDate.day,
    );
    final daysUntilDue = startOfEstimatedDate.difference(today).inDays;

    return PeriodPredictionResult(
      estimatedStartDate: estimatedStartDate,
      estimatedEndDate: estimatedEndDate,
      daysUntilDue: daysUntilDue,
      averageCycleLength: averageCycleLength,
      averagePeriodDuration: averagePeriodDuration,
    );
  }

  /// 周期长度统计（平均 / 最短 / 最长 / 次数）。
  static CycleStats? getCycleStats(List<Period> periods) {
    if (periods.length < _minPeriodsLogged) return null;

    final validCycleLengths = _getValidCycleLengths(periods);
    if (validCycleLengths.isEmpty) return null;

    final total = validCycleLengths.reduce((a, b) => a + b);
    final averageCycleLength = (total / validCycleLengths.length).round();
    final shortest = validCycleLengths.reduce(min);
    final longest = validCycleLengths.reduce(max);

    return CycleStats(
      averageCycleLength: averageCycleLength == 0
          ? _defaultCycleLength
          : averageCycleLength,
      shortestCycleLength: shortest,
      longestCycleLength: longest,
      numberOfCycles: validCycleLengths.length,
      cycleLengths: validCycleLengths,
    );
  }

  /// 经期长度统计（平均 / 最短 / 最长 / 次数）。
  static PeriodStats? getPeriodStats(List<Period> entries) {
    if (entries.length < _minPeriodsLogged) return null;

    final sorted = List<Period>.from(entries)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final total = sorted.fold(0, (sum, e) => sum + e.totalDays);
    final averageLength = (total / sorted.length).round();
    final shortest = sorted.map((e) => e.totalDays).reduce(min);
    final longest = sorted.map((e) => e.totalDays).reduce(max);

    return PeriodStats(
      averageLength: averageLength,
      shortestLength: shortest,
      longestLength: longest,
      numberOfPeriods: sorted.length,
    );
  }
}
