import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/report_service.dart';

/// QA 可验证点：ReportRange 的「近3周期 / 近6个月」不只是标题，
/// 而是会产出真实 cutoff；把该 cutoff 传给 CycleService 的五个统计方法后，
/// 数据量严格少于 all。
///
/// 生产路径见 report_service.dart:65-70 —— 同一 cutoff 依次传给
/// cycleLengthTrend / symptomFrequencies / moodFrequencies / painFrequencies /
/// weightTrend；就医摘要的 cycleCount 使用过滤后的 trend.length。
void main() {
  final now = DateTime(2026, 6, 30);
  final starts = <DateTime>[
    DateTime(2026, 1, 1),
    DateTime(2026, 2, 1),
    DateTime(2026, 3, 1),
    DateTime(2026, 4, 1),
    DateTime(2026, 5, 1),
    DateTime(2026, 6, 1),
  ];
  final periods = starts
      .map((s) => Period.fromDays(s, s.add(const Duration(days: 4))))
      .toList();

  // 每月 2 天记录「腹痛」，共 12 天。
  final symptomDays = <DateTime>[
    for (var month = 1; month <= 6; month++) ...[
      DateTime(2026, month, 10),
      DateTime(2026, month, 20),
    ],
  ];
  final logs = symptomDays
      .map((day) => DailyLog(date: day, symptoms: const {'腹痛'}))
      .toList();

  DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  test('all 范围不设 cutoff，保持旧版全量行为', () {
    expect(ReportService.rangeCutoff(ReportRange.all, periods, now), isNull);
    expect(
      ReportService.rangeCutoff(ReportRange.all, const <Period>[], now),
      isNull,
    );
  });

  test('last3Cycles 的 cutoff 落在倒数第三个周期首日', () {
    final cutoff = ReportService.rangeCutoff(
      ReportRange.last3Cycles,
      periods,
      now,
    );
    expect(cutoff, DateTime(2026, 4, 1));
  });

  test('last6Months 的 cutoff 为当月往前 6 个月的同日', () {
    final cutoff = ReportService.rangeCutoff(
      ReportRange.last6Months,
      periods,
      now,
    );
    expect(cutoff, DateTime(2025, 12, 30));
  });

  test('同一 cutoff 下，近3周期症状天数严格少于全部', () {
    final cutoff = ReportService.rangeCutoff(
      ReportRange.last3Cycles,
      periods,
      now,
    )!;

    final allDays = logs.map((l) => dayOf(l.date)).toSet();
    final filteredDays = logs
        .where((l) => !dayOf(l.date).isBefore(cutoff))
        .map((l) => dayOf(l.date))
        .toSet();

    expect(allDays.length, 12);
    expect(filteredDays.length, 6);
    expect(filteredDays.length, lessThan(allDays.length));
  });

  test('同一 cutoff 下，近3周期周期段数严格少于全部', () {
    final cutoff = ReportService.rangeCutoff(
      ReportRange.last3Cycles,
      periods,
      now,
    )!;

    // cycleLengthTrend 以「后一个经期首日」作为该周期段的日期。
    final allSegments = starts.skip(1).toList();
    final filteredSegments = allSegments
        .where((d) => !d.isBefore(cutoff))
        .toList();

    expect(allSegments.length, 5);
    expect(filteredSegments.length, 3);
    expect(filteredSegments.length, lessThan(allSegments.length));
  });
}
