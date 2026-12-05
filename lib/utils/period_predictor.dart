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

  /// 保守增强版下次经期预测。
  ///
  /// 流程：相邻经期首日之差 -> IQR 剔除异常 -> 近期加权中位数 -> 区间/置信度。
  /// 保留「≥2 轮才预测」的诚实约束；任何一步失败返回 null（静默回退旧 prediction）。
  /// 旧方法 [estimateNextPeriod] 完全不动。
  static EnhancedPredictionResult? estimateNextPeriodEnhanced(
    List<Period> periods,
    DateTime now,
  ) {
    if (periods.length < _minPeriodsLogged) return null;

    final sorted = List<Period>.from(periods)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    // 原始周期长度（未经过 IQR，保留给「被剔除多少」对照）。
    final rawLengths = <int>[];
    for (var i = 0; i < sorted.length - 1; i++) {
      final days = sorted[i + 1].startDate.difference(sorted[i].startDate).inDays;
      if (days >= minValidCycleLength && days <= maxValidCycleLength) {
        rawLengths.add(days);
      }
    }
    if (rawLengths.isEmpty) return null;

    final lengths = _robustFilter(rawLengths);
    if (lengths.isEmpty) return null;

    final averageCycleLength = _weightedMedian(lengths);
    if (averageCycleLength <= 0) return null;

    final periodDurations = _getValidPeriodDurations(sorted);
    if (periodDurations.isEmpty) return null;
    final averagePeriodDuration = (periodDurations.reduce((a, b) => a + b) /
            periodDurations.length)
        .round();
    if (averagePeriodDuration <= 0) return null;

    final lastStart = sorted.last.startDate;
    final estimatedStart =
        lastStart.add(Duration(days: averageCycleLength));
    final estimatedEnd =
        estimatedStart.add(Duration(days: averagePeriodDuration - 1));

    final today = DateTime(now.year, now.month, now.day);
    final startDay = DateTime(
      estimatedStart.year,
      estimatedStart.month,
      estimatedStart.day,
    );
    final daysUntilDue = startDay.difference(today).inDays;

    // 区间：用参与计算的周期长度的极差做保守估计，向上取整至少 1 天。
    final sortedLengths = List<int>.from(lengths)..sort();
    final spread = sortedLengths.last - sortedLengths.first;
    final rangeOffset = (spread / 2).ceil().clamp(1, 14);

    // 置信度：样本越多、离散越小越高。
    final confidence = _confidenceOf(lengths.length, spread);

    return EnhancedPredictionResult(
      estimatedStartDate: estimatedStart,
      estimatedEndDate: estimatedEnd,
      daysUntilDue: daysUntilDue,
      averageCycleLength: averageCycleLength,
      rangeStartOffset: rangeOffset,
      rangeEndOffset: rangeOffset,
      confidence: confidence,
      basisCount: lengths.length,
      explanation: '根据你最近 ${lengths.length} 次周期',
    );
  }

  /// IQR（四分位距）过滤异常周期长度。
  ///
  /// 保留落在 [Q1-1.5*IQR, Q3+1.5*IQR] 内的值；若过滤后为空，
  /// 退回原始列表，避免「越过滤越没数据」。
  static List<int> _robustFilter(List<int> lengths) {
    if (lengths.length < 3) return List<int>.from(lengths);
    final sorted = List<int>.from(lengths)..sort();
    final q1 = _quantile(sorted, 0.25);
    final q3 = _quantile(sorted, 0.75);
    final iqr = q3 - q1;
    final low = q1 - 1.5 * iqr;
    final high = q3 + 1.5 * iqr;
    final kept = lengths.where((v) => v >= low && v <= high).toList();
    return kept.isEmpty ? List<int>.from(lengths) : kept;
  }

  /// 线性插值分位数（sorted 必须已升序）。
  static double _quantile(List<int> sorted, double p) {
    if (sorted.isEmpty) return 0;
    if (sorted.length == 1) return sorted.first.toDouble();
    final pos = (sorted.length - 1) * p;
    final lower = pos.floor();
    final upper = pos.ceil();
    if (lower == upper) return sorted[lower].toDouble();
    return sorted[lower] + (sorted[upper] - sorted[lower]) * (pos - lower);
  }

  /// 近期加权中位数：越靠后的周期权重越高（权重 = 序号 1..n）。
  ///
  /// 先按长度聚合权重（相同长度权重累加），再按长度升序找「加权中位数」，
  /// 对异常值不敏感，同时体现「近期更重要」。
  static int _weightedMedian(List<int> lengths) {
    if (lengths.isEmpty) return 0;
    final weights = <int, int>{};
    for (var i = 0; i < lengths.length; i++) {
      weights[lengths[i]] = (weights[lengths[i]] ?? 0) + (i + 1);
    }
    final sortedKeys = weights.keys.toList()..sort();
    final totalWeight = weights.values.fold<int>(0, (sum, w) => sum + w);
    var cumulative = 0;
    for (final key in sortedKeys) {
      cumulative += weights[key]!;
      if (cumulative * 2 >= totalWeight) return key;
    }
    return sortedKeys.last;
  }

  static String _confidenceOf(int count, int spread) {
    if (count >= 5 && spread <= 7) return 'high';
    if (count >= 3 && spread <= 14) return 'medium';
    return 'low';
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
