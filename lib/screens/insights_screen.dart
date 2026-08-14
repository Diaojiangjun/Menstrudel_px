import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';

enum _TimeRange { week, month, cycle, all }

extension _TimeRangeX on _TimeRange {
  String get label {
    switch (this) {
      case _TimeRange.week: return '7天';
      case _TimeRange.month: return '30天';
      case _TimeRange.cycle: return '本周期';
      case _TimeRange.all: return '全部';
    }
  }
}

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  _TimeRange _range = _TimeRange.week;

  int _rangeDays(CycleService svc) {
    switch (_range) {
      case _TimeRange.week: return 7;
      case _TimeRange.month: return 30;
      case _TimeRange.cycle:
        if (svc.periods.isEmpty) return 7;
        final start = svc.periods.last.startDate;
        final d = svc.today
                .difference(DateTime(start.year, start.month, start.day))
                .inDays +
            1;
        return d.clamp(7, 180);
      case _TimeRange.all:
        final logs = svc.validLogs;
        if (logs.isEmpty) return 7;
        final earliest =
            logs.map((l) => l.date).reduce((a, b) => a.isBefore(b) ? a : b);
        final d = svc.today
                .difference(
                    DateTime(earliest.year, earliest.month, earliest.day))
                .inDays +
            1;
        return d.clamp(7, 365);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final svc = CycleService.instance;
        final cycleStats = svc.cycleStats;
        final periodStats = svc.periodStats;
        final trend = svc.cycleLengthTrend();
        final symptoms = svc.symptomFrequencies();
        final moods = svc.moodFrequencies();
        final days = _rangeDays(svc);
        final from = svc.today.subtract(Duration(days: days - 1));
        final moodStack = svc.moodStackByDay(days: days);
        final symptomStack = svc.symptomStackByDay(days: days);
        final pains = svc.painFrequencies();
        final weightTrend = svc.weightTrend(from: from);
        final bmi = svc.currentBmi;
        final anomalies = svc.anomalies;

        return Scaffold(
          backgroundColor: AppColors.bgPage,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  const Text(
                    '趋势',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRangeSelector(),
                  const SizedBox(height: 14),
                  if (cycleStats == null) _buildEmptyReportBanner(),
                  if (cycleStats == null) const SizedBox(height: 14),
                  _buildStatsRow(cycleStats, periodStats),
                  const SizedBox(height: 18),
                  _buildWeightCard(weightTrend, bmi, svc),
                  const SizedBox(height: 18),
                  _buildTrendCard(trend),
                  const SizedBox(height: 18),
                  _buildSymptomStackCard(symptomStack, symptoms),
                  const SizedBox(height: 18),
                  _buildMoodStackCard(moodStack, moods),
                  const SizedBox(height: 18),
                  _buildPainCard(pains),
                  const SizedBox(height: 18),
                  _buildAnomalyCard(anomalies),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRangeSelector() {
    final ranges = _TimeRange.values;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.bgMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: ranges.map((r) {
          final selected = r == _range;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _range = r),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color:
                                AppColors.textPrimary.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    r.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: selected
                          ? AppColors.rosePrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyReportBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.rosePrimary.withValues(alpha: 0.10),
            AppColors.roseSoft.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.rosePrimary.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_graph_rounded,
              color: AppColors.rosePrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '专属报告即将生成',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '记录至少一个完整周期后，这里会生成你的专属分析报告',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 轻量入场动画：透明度 0→1 + 轻微上移，版本无关，避免依赖 fl_chart 内部 API
  Widget _entrance(Widget child) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 12),
          child: c,
        ),
      ),
      child: child,
    );
  }

  Widget _buildStatsRow(CycleStats? cycleStats, PeriodStats? periodStats) {
    final avgCycle = cycleStats?.averageCycleLength ?? 28;
    final avgPeriod = periodStats?.averageLength ?? 0;
    final deviation = cycleStats == null
        ? 0
        : (cycleStats.longestCycleLength - cycleStats.shortestCycleLength);

    final stats = [
      _Stat('平均周期', '$avgCycle', '天'),
      _Stat('平均经期', avgPeriod > 0 ? '$avgPeriod' : '—', '天'),
      _Stat('周期波动', '±$deviation', '天'),
    ];
    return Row(
      children: stats
          .map((s) => Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.bgCard,
                        AppColors.bgCard.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(s.value,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.rosePrimary,
                            letterSpacing: -0.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          )),
                      const SizedBox(height: 2),
                      Text(s.unit,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w400,
                          )),
                      const SizedBox(height: 2),
                      Text(s.label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w500,
                          )),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _buildTrendCard(List<(String, int)> trend) {
    final spots = trend.asMap().entries.map((e) {
      return FlSpot((e.key + 1).toDouble(), e.value.$2.toDouble());
    }).toList();

    final hasData = spots.isNotEmpty;
    final maxY = hasData
        ? (spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 3)
        : 32.0;
    final minY = hasData
        ? (spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 3)
        : 24.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgCard.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '周期长度趋势',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.rosePrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${trend.length}个月',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.rosePrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _entrance(
            SizedBox(
              height: 190,
              child: hasData
                ? LineChart(
                    LineChartData(
                      minY: minY,
                      maxY: maxY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 2,
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: AppColors.borderSubtle, strokeWidth: 1),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 2,
                            reservedSize: 32,
                            getTitlesWidget: (v, _) => Text(
                              '${v.toInt()}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, _) {
                              final idx = (v - 1).toInt();
                              if (idx < 0 || idx >= trend.length) {
                                return const SizedBox.shrink();
                              }
                              return Text(
                                trend[idx].$1,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textTertiary,
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: AppColors.rosePrimary,
                          barWidth: 3.5,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) =>
                                FlDotCirclePainter(
                              radius: 5,
                              color: Colors.white,
                              strokeWidth: 2.5,
                              strokeColor: AppColors.rosePrimary,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.rosePrimary.withValues(alpha: 0.08),
                          ),
                        ),
                      ],
                    ),
                  )
                : const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.show_chart_outlined,
                          size: 40,
                          color: AppColors.textTertiary,
                        ),
                        SizedBox(height: 8),
                        Text(
                          '记录两次以上经期后展示趋势',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomStackCard(
    List<(DateTime, List<String>)> data,
    List<(String, int)> freq,
  ) {
    final recordDays = data.where((e) => e.$2.isNotEmpty).length;
    final hasData = recordDays > 0;
    final symptomTypes = freq.length;
    final topSymptom = freq.isNotEmpty ? resolveSymptom(freq.first.$1) : null;
    final maxCount =
        data.fold<int>(0, (m, e) => e.$2.length > m ? e.$2.length : m);
    final maxY = (maxCount == 0 ? 1 : maxCount + 1).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgCard.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '常见症状',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '每日症状组成（按记录天数堆叠，随上方时间范围联动）',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 16),
          if (!hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.medical_information_outlined,
                      size: 32,
                      color: AppColors.textTertiary,
                    ),
                    SizedBox(height: 6),
                    Text(
                      '记录症状后这里会显示你的高频困扰',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _entrance(
              SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(enabled: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= data.length) {
                            return const SizedBox.shrink();
                          }
                          // 范围较大时只标注约 7 个刻度，避免拥挤
                          final step = (data.length / 7).ceil().clamp(1, 30);
                          if (idx % step != 0 && idx != data.length - 1) {
                            return const SizedBox.shrink();
                          }
                          final d = data[idx].$1;
                          return Text(
                            '${d.month}-${d.day}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textTertiary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: data.asMap().entries.map((entry) {
                    final symptoms = entry.value.$2;
                    final items = <BarChartRodStackItem>[];
                    var cursor = 0.0;
                    for (final s in symptoms) {
                      items.add(BarChartRodStackItem(
                          cursor, cursor + 1, resolveSymptom(s).$2));
                      cursor += 1;
                    }
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: symptoms.isEmpty ? 0 : cursor,
                          rodStackItems: items,
                          width: 22,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(6)),
                          color: symptoms.isEmpty
                              ? Colors.grey.shade200
                              : resolveSymptom(symptoms.first).$2,
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final useTwoCol = freq.length > 4;
                final spacing = useTwoCol ? 8.0 : 0.0;
                final itemWidth =
                    (constraints.maxWidth - spacing) / (useTwoCol ? 2 : 1);
                final total = freq.fold<int>(0, (s, e) => s + e.$2);
                return Wrap(
                  spacing: spacing,
                  runSpacing: 6,
                  children: freq.map((e) {
                    final pct = total == 0 ? 0 : (e.$2 / total * 100).round();
                    return SizedBox(
                      width: itemWidth,
                      child: _buildSymptomChip(e.$1, pct),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _moodStat('$recordDays', '记录天数'),
                _moodStat('$symptomTypes', '症状类型'),
                _moodStat(
                  topSymptom?.$1 ?? '—',
                  '最常见',
                  color: topSymptom?.$2,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSymptomChip(String key, int pct) {
    final (label, color) = resolveSymptom(key);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodStackCard(
    List<(DateTime, List<String>)> data,
    List<(String, int)> moodFreq,
  ) {
    final recordDays = data.where((e) => e.$2.isNotEmpty).length;
    final hasData = recordDays > 0;
    final moodTypes = moodFreq.length;
    final topMood = moodFreq.isNotEmpty ? resolveMood(moodFreq.first.$1) : null;
    final maxCount = data.fold<int>(0, (m, e) => e.$2.length > m ? e.$2.length : m);
    final maxY = (maxCount == 0 ? 1 : maxCount + 1).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgCard.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '情绪色彩',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '每日情绪组成（按记录天数堆叠，随上方时间范围联动）',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 16),
          if (!hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.emoji_emotions_outlined,
                      size: 32,
                      color: AppColors.textTertiary,
                    ),
                    SizedBox(height: 6),
                    Text(
                      '在记一笔里标记心情后展示',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _entrance(
              SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(enabled: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= data.length) {
                            return const SizedBox.shrink();
                          }
                          // 范围较大时只标注约 7 个刻度，避免拥挤
                          final step = (data.length / 7).ceil().clamp(1, 30);
                          if (idx % step != 0 && idx != data.length - 1) {
                            return const SizedBox.shrink();
                          }
                          final d = data[idx].$1;
                          return Text(
                            '${d.month}-${d.day}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textTertiary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: data.asMap().entries.map((entry) {
                    final moods = entry.value.$2;
                    final items = <BarChartRodStackItem>[];
                    var cursor = 0.0;
                    for (final m in moods) {
                      items.add(BarChartRodStackItem(
                          cursor, cursor + 1, resolveMood(m).$2));
                      cursor += 1;
                    }
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: moods.isEmpty ? 0 : cursor,
                          rodStackItems: items,
                          width: 22,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(6)),
                          color: moods.isEmpty
                              ? Colors.grey.shade200
                              : resolveMood(moods.first).$2,
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final useTwoCol = moodFreq.length > 4;
                final spacing = useTwoCol ? 8.0 : 0.0;
                final itemWidth =
                    (constraints.maxWidth - spacing) / (useTwoCol ? 2 : 1);
                final total =
                    moodFreq.fold<int>(0, (s, e) => s + e.$2);
                return Wrap(
                  spacing: spacing,
                  runSpacing: 6,
                  children: moodFreq.map((e) {
                    final pct = total == 0 ? 0 : (e.$2 / total * 100).round();
                    return SizedBox(
                      width: itemWidth,
                      child: _buildMoodChip(e.$1, pct),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _moodStat('$recordDays', '记录天数'),
                _moodStat('$moodTypes', '情绪类型'),
                _moodStat(
                  topMood?.$1 ?? '—',
                  '最常见',
                  color: topMood?.$2,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _moodStat(String value, String label, {Color? color}) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.rosePrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMoodChip(String key, int pct) {
    final (label, color) = resolveMood(key);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPainCard(List<(PainLevel, int)> data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgCard.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '痛感分布',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '各等级痛感出现的天数',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 16),
          if (data.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.favorite_outlined,
                      size: 32,
                      color: AppColors.textTertiary,
                    ),
                    SizedBox(height: 6),
                    Text(
                      '在记一笔里记录痛感后展示',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            _BarList(
              items: data
                  .map((e) => _BarItem(
                        label: e.$1.label,
                        count: e.$2,
                        color: e.$1.color,
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildWeightCard(
    List<(DateTime, double)> trend,
    BmiResult? bmi,
    CycleService svc,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgCard.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '体重与 BMI',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              if (bmi != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: bmi.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'BMI ${bmi.value.toStringAsFixed(1)} · ${bmi.category}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: bmi.color,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.bgMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '设置身高后算 BMI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '在「记一笔」记录每日体重，自动叠加经期；经期前体重通常上升 0.5–1kg 属正常现象',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 14),
          if (trend.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.monitor_weight_outlined,
                        size: 32, color: AppColors.textTertiary),
                    SizedBox(height: 6),
                    Text('记录体重后这里会显示趋势曲线',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            )
          else ...[
            Row(
              children: [
                _weightStat('最新', '${trend.last.$2.toStringAsFixed(1)} kg'),
                _weightStat('平均', '${_avg(trend).toStringAsFixed(1)} kg'),
                _weightStat('区间',
                    '${_min(trend).toStringAsFixed(0)}–${_max(trend).toStringAsFixed(0)}'),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: _min(trend) - 1,
                  maxY: _max(trend) + 1,
                  rangeAnnotations: RangeAnnotations(
                    verticalRangeAnnotations: _periodBands(svc, trend),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 2,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppColors.borderSubtle,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2,
                        reservedSize: 38,
                        getTitlesWidget: (v, _) => Text(
                          v.toStringAsFixed(0),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (v, _) {
                          final idx = (v - 1).round();
                          if (idx < 0 || idx >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          final d = trend[idx].$1;
                          return Text(
                            '${d.month}/${d.day}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textTertiary,
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: trend
                          .asMap()
                          .entries
                          .map((e) =>
                              FlSpot((e.key + 1).toDouble(), e.value.$2))
                          .toList(),
                      isCurved: true,
                      color: AppColors.rosePrimary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: AppColors.rosePrimary,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.rosePrimary.withValues(alpha: 0.08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnomalyCard(List<CycleAnomaly> anomalies) {
    if (anomalies.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notification_important_outlined,
                  color: AppColors.amber, size: 20),
              const SizedBox(width: 8),
              const Text('周期异常提醒',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          ...anomalies.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      a.serious ? Icons.error_outline : Icons.info_outline,
                      color: a.serious
                          ? AppColors.rosePrimary
                          : AppColors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(a.detail,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.3)),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 2),
          const Text('仅供参考，不能替代医生诊断。如有不适请及时就医。',
              style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _weightStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textTertiary)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  double _avg(List<(DateTime, double)> t) =>
      t.fold<double>(0, (s, e) => s + e.$2) / t.length;
  double _min(List<(DateTime, double)> t) =>
      t.map((e) => e.$2).reduce((a, b) => a < b ? a : b);
  double _max(List<(DateTime, double)> t) =>
      t.map((e) => e.$2).reduce((a, b) => a > b ? a : b);

  List<VerticalRangeAnnotation> _periodBands(
    CycleService svc,
    List<(DateTime, double)> trend,
  ) {
    final bands = <VerticalRangeAnnotation>[];
    for (final p in svc.periods) {
      int? xs;
      int? xe;
      for (int i = 0; i < trend.length; i++) {
        final d = trend[i].$1;
        if (!d.isBefore(p.startDate) && !d.isAfter(p.endDate)) {
          xs ??= i + 1;
          xe = i + 1;
        }
      }
      if (xs != null && xe != null && xe >= xs) {
        bands.add(VerticalRangeAnnotation(
          x1: xs.toDouble(),
          x2: xe.toDouble(),
          color: AppColors.rosePrimary.withValues(alpha: 0.10),
        ));
      }
    }
    return bands;
  }
}

/// 横向条形列表（标签 + 占比条 + 数量）。
class _BarList extends StatelessWidget {
  final List<_BarItem> items;
  const _BarList({required this.items});

  @override
  Widget build(BuildContext context) {
    final max = items.map((e) => e.count).reduce((a, b) => a > b ? a : b);
    return Column(
      children: items.map((item) {
        final fraction = max == 0 ? 0.0 : item.count / max;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              SizedBox(
                width: 60,
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.bgMuted,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction.clamp(0.04, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            item.color,
                            item.color.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 28,
                child: Text(
                  '${item.count}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _BarItem {
  final String label;
  final int count;
  final Color color;
  const _BarItem({
    required this.label,
    required this.count,
    required this.color,
  });
}

class _Stat {
  final String label;
  final String value;
  final String unit;
  _Stat(this.label, this.value, this.unit);
}
