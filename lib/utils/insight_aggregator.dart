import '../models/cycle_models.dart';
import 'constants.dart';
import 'cycle_phase_predictor.dart';

/// 一个已结束周期：首日与周期长度（天）。
class CycleComparison {
  final DateTime startDate;
  final int length;

  const CycleComparison({required this.startDate, required this.length});
}

/// 某个周期阶段内的症状统计。
class PhaseSymptomStat {
  /// 阶段（排卵日已并入易孕期，经期延迟并入黄体期）。
  final CyclePhase phase;

  /// 症状标签 -> 出现天数（同一天同症状只计一次）。
  final Map<String, int> counts;

  /// 该阶段有症状记录的天数（作为占比分母）。
  final int symptomDays;

  PhaseSymptomStat({
    required this.phase,
    required this.counts,
    required this.symptomDays,
  });

  /// 所有症状出现天数之和。
  int get total => counts.values.fold(0, (a, b) => a + b);
}

/// 由相邻经期首日推导周期长度（仅保留合理区间），用于周期对比图。
List<CycleComparison> buildCycleComparisons(List<Period> periods) {
  final sorted = List<Period>.from(periods)
    ..sort((a, b) => a.startDate.compareTo(b.startDate));
  final out = <CycleComparison>[];
  for (var i = 0; i < sorted.length - 1; i++) {
    final start = _dayKey(sorted[i].startDate);
    final next = _dayKey(sorted[i + 1].startDate);
    final days = next.difference(start).inDays;
    if (days >= minValidCycleLength && days <= maxValidCycleLength) {
      out.add(CycleComparison(startDate: start, length: days));
    }
  }
  return out;
}

/// 将每日症状按「实际周期阶段」归类，返回有症状记录的阶段统计。
///
/// 历史阶段用相邻两次真实经期首日推导；最近一轮尚未结束的部分，
/// 使用 [fallbackCycleLength] 推算。排卵日并入易孕期，经期延迟并入黄体期，
/// 以保证图例只保留经期 / 卵泡期 / 易孕期 / 黄体期四个阶段。
List<PhaseSymptomStat> buildSymptomPhaseStats({
  required List<Period> periods,
  required List<DailyLog> logs,
  required int fallbackCycleLength,
  required int fallbackPeriodLength,
}) {
  if (periods.isEmpty || logs.isEmpty) return const [];

  final sorted = List<Period>.from(periods)
    ..sort((a, b) => a.startDate.compareTo(b.startDate));

  // 每天的症状集合（去重，忽略未来与无记录日期）。
  final symptomsByDay = <DateTime, Set<String>>{};
  for (final log in logs) {
    if (log.symptoms.isEmpty) continue;
    final day = _dayKey(log.date);
    symptomsByDay.putIfAbsent(day, () => <String>{}).addAll(log.symptoms);
  }
  if (symptomsByDay.isEmpty) return const [];

  final counts = <CyclePhase, Map<String, int>>{};
  final days = <CyclePhase, int>{};
  final touched = <DateTime>{};

  for (var i = 0; i < sorted.length; i++) {
    final start = _dayKey(sorted[i].startDate);
    final isLast = i == sorted.length - 1;
    final next = isLast
        ? start.add(Duration(days: fallbackCycleLength.clamp(1, 400)))
        : _dayKey(sorted[i + 1].startDate);
    if (!next.isAfter(start)) continue;

    final cycleLength = next
        .difference(start)
        .inDays
        .clamp(minValidCycleLength, maxValidCycleLength);
    final periodLength = sorted[i].totalDays.clamp(1, cycleLength);
    final predicted = CyclePhasePredictor.predictCycle(
      lastPeriodStartDate: start,
      averageCycleLength: cycleLength,
      averagePeriodDuration: periodLength,
    );

    for (final entry in symptomsByDay.entries) {
      final day = entry.key;
      if (day.isBefore(start)) continue;
      // 最后一轮可能已延迟，不按预测首日截断，超出部分归入黄体期。
      if (!isLast && !day.isBefore(next)) continue;
      if (!touched.add(day)) continue;

      final phase = _normalizePhase(predicted.getPhaseForDate(day));
      if (phase == null) continue;

      final bucket = counts.putIfAbsent(phase, () => <String, int>{});
      for (final symptom in entry.value) {
        bucket[symptom] = (bucket[symptom] ?? 0) + 1;
      }
      days[phase] = (days[phase] ?? 0) + 1;
    }
  }

  const order = [
    CyclePhase.menstruation,
    CyclePhase.follicular,
    CyclePhase.fertileWindow,
    CyclePhase.luteal,
  ];
  final out = <PhaseSymptomStat>[];
  for (final phase in order) {
    final bucket = counts[phase];
    if (bucket == null || bucket.isEmpty) continue;
    final entries = bucket.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    out.add(
      PhaseSymptomStat(
        phase: phase,
        counts: {for (final e in entries) e.key: e.value},
        symptomDays: days[phase] ?? 0,
      ),
    );
  }
  return out;
}

CyclePhase? _normalizePhase(CyclePhase phase) {
  switch (phase) {
    case CyclePhase.menstruation:
    case CyclePhase.follicular:
    case CyclePhase.fertileWindow:
    case CyclePhase.luteal:
      return phase;
    case CyclePhase.ovulation:
      return CyclePhase.fertileWindow;
    case CyclePhase.late:
      return CyclePhase.luteal;
    case CyclePhase.unknown:
      return null;
  }
}

DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);
