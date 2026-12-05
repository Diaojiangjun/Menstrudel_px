import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/app_mode_copy.dart';
import '../utils/constants.dart';
import '../utils/insight_aggregator.dart';
import '../utils/prediction_copy.dart';
import '../widgets/animations.dart';
import 'ai_analysis_screen.dart';

enum _TimeRange { week, month, cycle, all }

extension _TimeRangeX on _TimeRange {
  String get label {
    switch (this) {
      case _TimeRange.week:
        return tr('{n}天', {'n': 7});
      case _TimeRange.month:
        return tr('{n}天', {'n': 30});
      case _TimeRange.cycle:
        return tr('本周期');
      case _TimeRange.all:
        return tr('全部');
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

  /// 当前主题下解析后的中性色，浅色模式与迁移前完全一致。
  ColorPalette get _p => AppColors.of(context);

  /// 图表提示框背景：浅色保持原深色气泡，深色改用卡片色避免白字不可读。
  Color get _tooltipBackground =>
      Theme.of(context).brightness == Brightness.dark
      ? _p.bgCard
      : AppColors.textPrimary.withValues(alpha: 0.92);

  /// 图表提示框文字：浅色保持白色，深色使用主题前景色。
  Color get _tooltipText => Theme.of(context).brightness == Brightness.dark
      ? _p.textPrimary
      : Colors.white;

  int _rangeDays(CycleService svc) {
    switch (_range) {
      case _TimeRange.week:
        return 7;
      case _TimeRange.month:
        return 30;
      case _TimeRange.cycle:
        if (svc.periods.isEmpty) return 7;
        final start = svc.periods.last.startDate;
        final d =
            svc.today
                .difference(DateTime(start.year, start.month, start.day))
                .inDays +
            1;
        return d.clamp(7, 180);
      case _TimeRange.all:
        final logs = svc.validLogs;
        if (logs.isEmpty) return 7;
        final earliest = logs
            .map((l) => l.date)
            .reduce((a, b) => a.isBefore(b) ? a : b);
        final d =
            svc.today
                .difference(
                  DateTime(earliest.year, earliest.month, earliest.day),
                )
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
        final comparisons = svc.cycleComparisons();
        final phaseStats = svc.symptomPhaseStats();
        final days = _rangeDays(svc);
        final from = svc.today.subtract(Duration(days: days - 1));
        final moodStack = svc.moodStackByDay(days: days);
        final symptomStack = svc.symptomStackByDay(days: days);
        // 标签统计与柱状图同范围，避免「记录 1 天却出现 4 种症状」的错位。
        final symptoms = _freqFromStack(symptomStack);
        final intensityAvg = _symptomIntensityAverages(svc.validLogs, from);
        final moods = _freqFromStack(moodStack);
        final pains = svc.painFrequencies();
        final weightTrend = svc.weightTrend(from: from);
        final bmi = svc.currentBmi;
        final anomalies = svc.anomalies;
        final enhanced = svc.enhancedPrediction;
        final mode = AppMode.parse(StorageService().getSettings().appMode);
        // R7：数据不足时**整张卡不构建**（不是隐藏）。
        // 门槛 = 至少 2 次经期首日（PRD 口径）且确有对比数据。
        final canCompare = _canShowCycleCompare(
          comparisons,
          svc.periods.length,
        );

        // 卡片流：统一渲染 + 统一间距（16），消除「卡片隐藏后残留空隙」。
        final cards = <Widget>[
          _buildAiAnalysisEntry(),
          if (cycleStats == null) ...<Widget>[
            _buildEmptyReportBanner(),
            _buildStatsRow(cycleStats, periodStats),
          ] else
            _buildStatsRow(cycleStats, periodStats),
          _buildWeightCard(weightTrend, bmi, svc),
          if (canCompare) _buildCycleCompareCard(comparisons),
          _buildSymptomStackCard(symptomStack, symptoms, intensityAvg),
          _buildSymptomPhaseCard(phaseStats),
          _buildMoodStackCard(moodStack, moods),
          _buildPainCard(pains),
          if (anomalies.isNotEmpty) _buildAnomalyCard(anomalies),
        ];

        return Scaffold(
          backgroundColor: _p.bgPage,
          // 悬浮球留白放在滚动内容末尾：首屏不留空白带，滚到底时徽标避开悬浮球。
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageH,
                AppSpacing.pageTop,
                AppSpacing.pageH,
                AppSpacing.pageBottom + kFabBottomClearance,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.readingMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        tr('趋势'),
                        style: TextStyle(
                          fontSize: AppTypography.display,
                          fontWeight: FontWeight.w600,
                          color: _p.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sp12),
                      if (mode != AppMode.normal) ...<Widget>[
                        _buildModeBanner(mode),
                        const SizedBox(height: AppSpacing.sp12),
                      ],
                      if (enhanced != null) ...<Widget>[
                        _buildPredictionReliability(enhanced),
                        const SizedBox(height: AppSpacing.sp12),
                      ],
                      _buildRangeSelector(),
                      const SizedBox(height: AppSpacing.sp12),
                      for (var i = 0; i < cards.length; i++) ...<Widget>[
                        cards[i],
                        if (i < cards.length - 1)
                          const SizedBox(height: AppSpacing.cardGap),
                      ],
                      const SizedBox(height: AppSpacing.sp4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 周期对比卡的展示门槛。
  ///
  /// PRD 口径为「≥2 次经期首日」；[CycleService.cycleComparisons] 返回的是
  /// **已结束周期**（n 个周期需要 n+1 次经期首日），两个条件同时满足才展示。
  static bool _canShowCycleCompare(
    List<CycleComparison> data,
    int periodStartCount,
  ) => periodStartCount >= 2 && data.isNotEmpty;

  /// 「AI 智能分析」入口卡：放在趋势卡片流最前，便于发现。
  Widget _buildAiAnalysisEntry() {
    return AppPressable(
      pressedScale: 0.98,
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AiAnalysisScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sp16),
        decoration: BoxDecoration(
          color: _p.bgCard,
          borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
          border: Border.all(color: _p.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _p.roseSoft,
                borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
              ),
              child: Icon(
                Icons.auto_awesome,
                color: _p.rosePrimary,
                size: AppIconSize.md,
              ),
            ),
            const SizedBox(width: AppSpacing.sp12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    tr('AI 智能分析'),
                    style: TextStyle(
                      fontSize: AppTypography.h3,
                      fontWeight: FontWeight.w600,
                      color: _p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sp4),
                  Text(
                    tr('综合周期、症状与情绪生成个性化解读'),
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      color: _p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: AppIconSize.lg,
              color: _p.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeSelector() {
    final ranges = _TimeRange.values;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _p.bgMuted,
        borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
      ),
      child: Row(
        children: ranges.map((r) {
          final selected = r == _range;
          return Expanded(
            child: AppPressable(
              pressedScale: 0.96,
              onTap: () => setState(() => _range = r),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp8),
                decoration: BoxDecoration(
                  color: selected
                      ? Theme.of(context).cardColor
                      : Colors.transparent,
                  borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: _p.textPrimary.withValues(alpha: 0.06),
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
                      fontSize: AppTypography.bodySm,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? _p.rosePrimary : _p.textSecondary,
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
            _p.rosePrimary.withValues(alpha: 0.10),
            AppColors.roseSoft.withValues(alpha: 0.16),
          ],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        border: Border.all(
          color: _p.rosePrimary.withValues(alpha: 0.18),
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
              color: _p.rosePrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('专属报告即将生成'),
                  style: TextStyle(
                    fontSize: AppTypography.h3,
                    fontWeight: FontWeight.w700,
                    color: _p.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.sp4),
                Text(
                  tr('记录至少一个完整周期后，这里会生成你的专属分析报告'),
                  style: TextStyle(
                    fontSize: AppTypography.bodySm,
                    color: _p.textSecondary,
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
        child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: c),
      ),
      child: child,
    );
  }

  /// 备孕 / 避孕模式的视角提示（避孕模式必须带免责声明）。
  Widget _buildModeBanner(AppMode mode) {
    final trying = mode == AppMode.tryingToConceive;
    final color = trying ? _p.sage : _p.amber;
    final text = trying
        ? tr('备孕模式：关注易孕窗口与排卵日，建议同时记录基础体温与排卵试纸。')
        : tr(avoidingModeDisclaimer);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sp12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.circular(context, AppRadiusToken.md),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: AppDivider.thickness,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            trying ? Icons.favorite_outline : Icons.shield_outlined,
            size: AppIconSize.md,
            color: color,
          ),
          const SizedBox(width: AppSpacing.sp8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: _p.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 预测可靠性：区间 + 置信度 + 依据，放在页头不打断图表节奏。
  Widget _buildPredictionReliability(EnhancedPredictionResult enhanced) {
    final color = enhanced.confidence == 'high'
        ? _p.sage
        : (enhanced.confidence == 'medium' ? _p.amber : _p.textSecondary);
    final predicted = CycleService.instance.predictedCycle;
    final dateFmt = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Wrap(
      spacing: AppSpacing.sp8,
      runSpacing: AppSpacing.sp4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sp8,
            vertical: AppSpacing.sp4,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.verified_outlined, size: AppIconSize.sm, color: color),
              const SizedBox(width: AppSpacing.sp4),
              Text(
                tr('预测可靠性 {level}', {
                  'level': confidenceLabel(enhanced.confidence),
                }),
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${predictionRangeText(enhanced)} · ${predictionBasisText(enhanced)}',
          style: TextStyle(
            fontSize: AppTypography.caption,
            color: _p.textSecondary,
          ),
        ),
        if (predicted != null && predicted.isOvulationObserved)
          Text(
            tr('排卵日 {date} · {source}', {
              'date': dateFmt.format(predicted.ovulationDay),
              'source': ovulationSourceLabel(predicted.ovulationSource),
            }),
            style: TextStyle(
              fontSize: AppTypography.micro,
              color: _p.textTertiary,
            ),
          ),
      ],
    );
  }

  Widget _buildStatsRow(CycleStats? cycleStats, PeriodStats? periodStats) {
    final avgCycle = cycleStats?.averageCycleLength;
    final avgPeriod = periodStats?.averageLength ?? 0;
    final deviation = cycleStats == null
        ? 0
        : (cycleStats.longestCycleLength - cycleStats.shortestCycleLength);

    final stats = [
      _Stat(
        tr('平均周期'),
        avgCycle?.toString() ?? '—',
        avgCycle == null ? '' : tr('天'),
      ),
      _Stat(
        tr('平均经期'),
        avgPeriod > 0 ? '$avgPeriod' : '—',
        avgPeriod > 0 ? tr('天') : '',
      ),
      _Stat(
        tr('周期波动'),
        cycleStats == null ? '—' : '±$deviation',
        cycleStats == null ? '' : tr('天'),
      ),
    ];
    return Row(
      children: stats
          .map(
            (s) => Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2),
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.8)],
                  ),
                  borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
                  boxShadow: [
                    BoxShadow(
                      color: _p.textPrimary.withValues(alpha: 0.04),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      s.value,
                      style: TextStyle(
                        fontSize: AppTypography.display,
                        fontWeight: FontWeight.w700,
                        color: _p.rosePrimary,
                        letterSpacing: -0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.titleGap),
                    Text(
                      s.unit,
                      style: TextStyle(
                        fontSize: AppTypography.micro,
                        color: _p.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.titleGap),
                    Text(
                      s.label,
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: _p.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  /// 图表空态：紧凑的行内提示。
  ///
  /// 原实现为 5 处重复的「居中大图标 + 一行文字」，整页空态时纵向留白过多、
  /// 视觉节奏松散；统一收敛为浅底行内卡，既保留提示语又让卡片更紧凑。
  Widget _emptyHint(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp12,
        vertical: AppSpacing.sp12,
      ),
      decoration: BoxDecoration(
        color: _p.bgMuted.withValues(alpha: 0.7),
        borderRadius: AppRadius.circular(context, AppRadiusToken.md),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: _p.bgCard, shape: BoxShape.circle),
            child: Icon(icon, size: AppIconSize.md, color: _p.textTertiary),
          ),
          const SizedBox(width: AppSpacing.sp12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: _p.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 从每日堆叠数据汇总标签出现天数（降序），与柱状图时间范围保持一致。
  List<(String, int)> _freqFromStack(List<(DateTime, List<String>)> data) {
    final counts = <String, int>{};
    for (final entry in data) {
      for (final tag in entry.$2) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) => (e.key, e.value)).toList();
  }

  /// 长范围柱状图：数据点多时横向滚动，保证柱子宽度可读。
  Widget _scrollableBarChart(
    BarChartData data,
    int count, {
    double height = 200,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desired = count * 26.0;
        final width = desired > constraints.maxWidth
            ? desired
            : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            height: height,
            // 图表是密集数据区：局部限制字号，避免大字号让日期刻度互相重叠。
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: BarChart(data),
            ),
          ),
        );
      },
    );
  }

  /// 周期对比：每个已结束周期一根柱，高于/低于平均值用不同颜色，并叠加平均线。
  ///
  /// 本卡**只在数据足够时构建**（见 [_canShowCycleCompare]），因此内部不再保留
  /// 空态分支与「待记录」徽标（ES-2：不得用徽标替代空态）。
  Widget _buildCycleCompareCard(List<CycleComparison> data) {
    final avg = CycleService.instance.cycleStats?.averageCycleLength;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final monthFmt = DateFormat.MMM(localeTag);
    final maxLen =
        data.map((e) => e.length).reduce((a, b) => a > b ? a : b) + 4;
    final minLen =
        (data.map((e) => e.length).reduce((a, b) => a < b ? a : b) - 4).clamp(
          0,
          maxLen,
        );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.chartCardPad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: AppShadow.of(context, AppShadowLevel.e2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('周期长度对比'),
                style: TextStyle(
                  fontSize: AppTypography.h2,
                  fontWeight: FontWeight.w600,
                  color: _p.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sp12,
                  vertical: AppSpacing.sp4,
                ),
                decoration: BoxDecoration(
                  color: _p.rosePrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    AppRadius.of(context, AppRadiusToken.sm),
                  ),
                ),
                child: Text(
                  tr('{n} 个周期', {'n': data.length}),
                  style: TextStyle(
                    fontSize: AppTypography.micro,
                    fontWeight: FontWeight.w600,
                    color: _p.rosePrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.titleGap),
          Text(
            tr('高于平均的周期以粉色标示，点按柱子查看与平均值的差异'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp16),
          _entrance(
            SizedBox(
              height: 190,
              child: _scrollableBarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
                  minY: minLen.toDouble(),
                  maxY: maxLen.toDouble(),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 10,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => _tooltipBackground,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final c = data[groupIndex];
                        final delta = avg == null ? null : c.length - avg;
                        final compare = delta == null
                            ? ''
                            : delta == 0
                            ? '\n${tr('与平均持平')}'
                            : '\n${tr('平均 {avg} 天（{delta}）', {'avg': avg, 'delta': '${delta > 0 ? '+' : ''}$delta'})}';
                        return BarTooltipItem(
                          '${monthFmt.format(c.startDate)} · '
                          '${tr('{n} 天', {'n': c.length})}$compare',
                          TextStyle(
                            fontSize: AppTypography.micro,
                            color: _tooltipText,
                            height: 1.4,
                          ),
                        );
                      },
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 4,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: _p.borderSubtle, strokeWidth: 1),
                  ),
                  extraLinesData: avg == null
                      ? null
                      : ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: avg.toDouble(),
                              color: _p.textTertiary.withValues(alpha: 0.55),
                              strokeWidth: 1.2,
                              dashArray: [4, 4],
                              label: HorizontalLineLabel(
                                show: true,
                                alignment: Alignment.topRight,
                                padding: const EdgeInsets.only(
                                  right: 2,
                                  bottom: 2,
                                ),
                                style: TextStyle(
                                  fontSize: AppTypography.micro,
                                  color: _p.textTertiary,
                                ),
                                labelResolver: (_) =>
                                    tr('平均 {avg} 天', {'avg': avg}),
                              ),
                            ),
                          ],
                        ),
                  titlesData: FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 4,
                        reservedSize: 30,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()}',
                          style: TextStyle(
                            fontSize: AppTypography.micro,
                            fontWeight: FontWeight.w500,
                            color: _p.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx < 0 || idx >= data.length) {
                            return const SizedBox.shrink();
                          }
                          final step = (data.length / 7).ceil().clamp(1, 20);
                          if (idx % step != 0 && idx != data.length - 1) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            monthFmt.format(data[idx].startDate),
                            style: TextStyle(
                              fontSize: AppTypography.micro,
                              fontWeight: FontWeight.w500,
                              color: _p.textTertiary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: data.asMap().entries.map((entry) {
                    final c = entry.value;
                    final color = avg == null || c.length == avg
                        ? AppColors.sage
                        : c.length > avg
                        ? _p.rosePrimary
                        : AppColors.periwinkle;
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: c.length.toDouble(),
                          width: 20,
                          color: color,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxLen.toDouble(),
                            color: _p.bgMuted,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
                data.length,
                height: 190,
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
    Map<String, double> intensityAvg,
  ) {
    final recordDays = data.where((e) => e.$2.isNotEmpty).length;
    final hasData = recordDays > 0;
    final symptomTypes = freq.length;
    final topSymptom = freq.isNotEmpty ? resolveSymptom(freq.first.$1) : null;
    final maxCount = data.fold<int>(
      0,
      (m, e) => e.$2.length > m ? e.$2.length : m,
    );
    final maxY = (maxCount == 0 ? 1 : maxCount + 1).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('常见症状'),
            style: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: _p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('每日症状组成（按记录天数堆叠，随上方时间范围联动）'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp16),
          if (!hasData)
            _emptyHint(Icons.medical_information_outlined, tr('记录症状后显示你的高频困扰'))
          else ...[
            _entrance(
              _scrollableBarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 10,
                      maxContentWidth: 200,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => _tooltipBackground,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final (date, symptoms) = data[groupIndex];
                        final text = symptoms.isEmpty
                            ? '${date.month}/${date.day} · ${tr('无记录')}'
                            : '${date.month}/${date.day}\n'
                                  '${symptoms.map((s) => tr(resolveSymptom(s).$1)).join(' · ')}';
                        return BarTooltipItem(
                          text,
                          TextStyle(
                            fontSize: AppTypography.micro,
                            color: _tooltipText,
                            height: 1.4,
                          ),
                        );
                      },
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  // 堆叠柱图加一层极淡的水平参考线，便于估读条高。
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: _p.borderSubtle, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        // 只在整数刻度上标注，避免半格刻度产生重复/错位日期。
                        interval: 1,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final rounded = value.roundToDouble();
                          if ((value - rounded).abs() > 0.001) {
                            return const SizedBox.shrink();
                          }
                          final idx = rounded.toInt();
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
                            style: TextStyle(
                              fontSize: AppTypography.micro,
                              color: _p.textTertiary,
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
                      items.add(
                        BarChartRodStackItem(
                          cursor,
                          cursor + 1,
                          resolveSymptom(s).$2,
                        ),
                      );
                      cursor += 1;
                    }
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: symptoms.isEmpty ? 0 : cursor,
                          rodStackItems: items,
                          width: 22,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          color: symptoms.isEmpty
                              ? Colors.grey.shade200
                              : resolveSymptom(symptoms.first).$2,
                        ),
                      ],
                    );
                  }).toList(),
                ),
                data.length,
              ),
            ),
            const SizedBox(height: AppSpacing.sp12),
            LayoutBuilder(
              builder: (context, constraints) {
                final useTwoCol = freq.length > 4;
                final spacing = useTwoCol ? AppSpacing.sp8 : 0.0;
                final itemWidth =
                    (constraints.maxWidth - spacing) / (useTwoCol ? 2 : 1);
                final total = freq.fold<int>(0, (s, e) => s + e.$2);
                return Wrap(
                  spacing: spacing,
                  runSpacing: AppSpacing.sp6,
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
            const SizedBox(height: AppSpacing.sp12),
            if (intensityAvg.isNotEmpty) ...<Widget>[
              Text(
                tr('平均强度：{items}（1 轻 / 2 中 / 3 重）', {
                  'items': freq
                      .where((e) => intensityAvg.containsKey(e.$1))
                      .take(3)
                      .map(
                        (e) =>
                            '${tr(resolveSymptom(e.$1).$1)} '
                            '${intensityAvg[e.$1]!.toStringAsFixed(1)}',
                      )
                      .join(' · '),
                }),
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: _p.textTertiary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.sp8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _moodStat('$recordDays', tr('记录天数')),
                _moodStat('$symptomTypes', tr('症状类型')),
                _moodStat(
                  topSymptom == null ? '—' : tr(topSymptom.$1),
                  tr('最常见'),
                  color: topSymptom?.$2,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 症状平均强度（1 轻 / 2 中 / 3 重），仅统计给定时间范围内的记录。
  Map<String, double> _symptomIntensityAverages(
    List<DailyLog> logs,
    DateTime from,
  ) {
    final fromDay = DateTime(from.year, from.month, from.day);
    final sum = <String, int>{};
    final days = <String, int>{};
    for (final log in logs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      if (day.isBefore(fromDay)) continue;
      for (final s in log.symptoms) {
        sum[s] = (sum[s] ?? 0) + log.intensityOf(s);
        days[s] = (days[s] ?? 0) + 1;
      }
    }
    return <String, double>{
      for (final key in sum.keys) key: sum[key]! / days[key]!,
    };
  }

  /// 症状 × 周期阶段：每个阶段一行水平堆叠条，展示该阶段高频症状占比。
  Widget _buildSymptomPhaseCard(List<PhaseSymptomStat> stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('症状 × 周期阶段'),
            style: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: _p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('按历史记录统计，看看每个阶段更容易出现哪些不适'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp16),
          if (stats.isEmpty)
            _emptyHint(Icons.donut_small_outlined, tr('记录症状并完成一个周期后展示'))
          else ...[
            for (final stat in stats) _buildPhaseRow(stat),
            const SizedBox(height: AppSpacing.titleGap),
            Text(
              tr('占比按该阶段有症状的天数计算，仅供参考'),
              style: TextStyle(
                fontSize: AppTypography.micro,
                color: _p.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhaseRow(PhaseSymptomStat stat) {
    final entries = stat.counts.entries.toList();
    final top = entries.take(4).toList();
    final rest = entries.length > 4
        ? entries.skip(4).fold<int>(0, (sum, e) => sum + e.value)
        : 0;
    final total = stat.total;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sp16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: stat.phase.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sp6),
              Text(
                stat.phase.l10nLabel,
                style: TextStyle(
                  fontSize: AppTypography.bodySm,
                  fontWeight: FontWeight.w600,
                  color: _p.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                tr('{n} 天有症状', {'n': stat.symptomDays}),
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: _p.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp8),
          ClipRRect(
            borderRadius: AppRadius.circular(context, AppRadiusToken.xs),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (final e in top)
                    Expanded(
                      flex: e.value,
                      child: Container(color: resolveSymptom(e.key).$2),
                    ),
                  if (rest > 0)
                    Expanded(
                      flex: rest,
                      child: Container(
                        color: _p.textTertiary.withValues(alpha: 0.4),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sp8),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp4,
            children: [
              for (final e in top)
                Text(
                  '${tr(resolveSymptom(e.key).$1)} '
                  '${(e.value / total * 100).round()}%',
                  style: TextStyle(
                    fontSize: AppTypography.micro,
                    color: _p.textSecondary,
                  ),
                ),
              if (rest > 0)
                Text(
                  tr('其他 {pct}%', {'pct': (rest / total * 100).round()}),
                  style: TextStyle(
                    fontSize: AppTypography.micro,
                    color: _p.textTertiary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomChip(String key, int pct) {
    final (label, color) = resolveSymptom(key);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp8,
        vertical: AppSpacing.sp4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              tr(label),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTypography.caption,
                fontWeight: FontWeight.w500,
                color: _p.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: AppTypography.micro,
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
    final maxCount = data.fold<int>(
      0,
      (m, e) => e.$2.length > m ? e.$2.length : m,
    );
    final maxY = (maxCount == 0 ? 1 : maxCount + 1).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('情绪色彩'),
            style: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: _p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('每日情绪组成（按记录天数堆叠，随上方时间范围联动）'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp16),
          if (!hasData)
            _emptyHint(Icons.emoji_emotions_outlined, tr('在记一笔里标记心情后展示'))
          else ...[
            _entrance(
              _scrollableBarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceEvenly,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 10,
                      maxContentWidth: 200,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => _tooltipBackground,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final (date, moods) = data[groupIndex];
                        final text = moods.isEmpty
                            ? '${date.month}/${date.day} · ${tr('无记录')}'
                            : '${date.month}/${date.day}\n'
                                  '${moods.map((m) => tr(resolveMood(m).$1)).join(' · ')}';
                        return BarTooltipItem(
                          text,
                          TextStyle(
                            fontSize: AppTypography.micro,
                            color: _tooltipText,
                            height: 1.4,
                          ),
                        );
                      },
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  // 堆叠柱图加一层极淡的水平参考线，便于估读条高。
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: _p.borderSubtle, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        // 只在整数刻度上标注，避免半格刻度产生重复/错位日期。
                        interval: 1,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final rounded = value.roundToDouble();
                          if ((value - rounded).abs() > 0.001) {
                            return const SizedBox.shrink();
                          }
                          final idx = rounded.toInt();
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
                            style: TextStyle(
                              fontSize: AppTypography.micro,
                              color: _p.textTertiary,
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
                      items.add(
                        BarChartRodStackItem(
                          cursor,
                          cursor + 1,
                          resolveMood(m).$2,
                        ),
                      );
                      cursor += 1;
                    }
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: moods.isEmpty ? 0 : cursor,
                          rodStackItems: items,
                          width: 22,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          color: moods.isEmpty
                              ? Colors.grey.shade200
                              : resolveMood(moods.first).$2,
                        ),
                      ],
                    );
                  }).toList(),
                ),
                data.length,
              ),
            ),
            const SizedBox(height: AppSpacing.sp12),
            LayoutBuilder(
              builder: (context, constraints) {
                final useTwoCol = moodFreq.length > 4;
                final spacing = useTwoCol ? AppSpacing.sp8 : 0.0;
                final itemWidth =
                    (constraints.maxWidth - spacing) / (useTwoCol ? 2 : 1);
                final total = moodFreq.fold<int>(0, (s, e) => s + e.$2);
                return Wrap(
                  spacing: spacing,
                  runSpacing: AppSpacing.sp6,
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
            const SizedBox(height: AppSpacing.sp12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _moodStat('$recordDays', tr('记录天数')),
                _moodStat('$moodTypes', tr('情绪类型')),
                _moodStat(
                  topMood == null ? '—' : tr(topMood.$1),
                  tr('最常见'),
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
            fontSize: AppTypography.display,
            fontWeight: FontWeight.w700,
            color: color ?? _p.rosePrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: AppSpacing.titleGap),
        Text(
          label,
          style: TextStyle(
            fontSize: AppTypography.micro,
            color: _p.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMoodChip(String key, int pct) {
    final (label, color) = resolveMood(key);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp8,
        vertical: AppSpacing.sp4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              tr(label),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTypography.caption,
                fontWeight: FontWeight.w500,
                color: _p.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: AppTypography.micro,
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
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('痛感分布'),
            style: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: _p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('各等级痛感出现的天数'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp16),
          if (data.isEmpty)
            _emptyHint(Icons.favorite_outlined, tr('在记一笔里记录痛感后展示'))
          else
            _BarList(
              items: data
                  .map(
                    (e) => _BarItem(
                      label: e.$1.l10nLabel,
                      count: e.$2,
                      color: e.$1.color,
                    ),
                  )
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
          colors: [_p.bgCard, _p.bgCard.withValues(alpha: 0.85)],
        ),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 占满整行 + Wrap：常规字号下标题左、BMI 胶囊右；
          // 大字号时胶囊自动换到下一行，避免整行溢出。
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sp8,
              runSpacing: AppSpacing.sp4,
              children: [
                Text(
                  tr('体重与 BMI'),
                  style: TextStyle(
                    fontSize: AppTypography.h2,
                    fontWeight: FontWeight.w600,
                    color: _p.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                if (bmi != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: bmi.color.withValues(alpha: 0.14),
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.sm,
                      ),
                    ),
                    child: Text(
                      'BMI ${bmi.value.toStringAsFixed(1)} · '
                      '${tr(bmi.category)}',
                      style: TextStyle(
                        fontSize: AppTypography.micro,
                        fontWeight: FontWeight.w600,
                        color: bmi.color,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _p.bgMuted,
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.sm,
                      ),
                    ),
                    child: Text(
                      tr('设置身高后算 BMI'),
                      style: TextStyle(
                        fontSize: AppTypography.micro,
                        fontWeight: FontWeight.w500,
                        color: _p.textTertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('在「记一笔」记录每日体重，自动叠加经期；经期前体重通常上升 0.5–1kg 属正常现象'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp12),
          if (trend.isEmpty)
            _emptyHint(Icons.monitor_weight_outlined, tr('记录体重后这里会显示趋势曲线'))
          else ...[
            Row(
              children: [
                _weightStat(tr('最新'), '${trend.last.$2.toStringAsFixed(1)} kg'),
                _weightStat(tr('平均'), '${_avg(trend).toStringAsFixed(1)} kg'),
                _weightStat(
                  tr('区间'),
                  '${_min(trend).floor()}–${_max(trend).ceil()}',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sp12),
            SizedBox(
              height: 180,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: LineChart(
                  LineChartData(
                    // 显式 X 范围：仅一个体重点时也能居中并可点按出提示。
                    minX: 0,
                    maxX: (trend.length + 1).toDouble(),
                    minY: _min(trend) - 1,
                    maxY: _max(trend) + 1,
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        tooltipRoundedRadius: 10,
                        getTooltipColor: (_) => _tooltipBackground,
                        getTooltipItems: (spots) {
                          return spots.map((spot) {
                            final idx = (spot.x - 1).round();
                            if (idx < 0 || idx >= trend.length) return null;
                            final d = trend[idx].$1;
                            return LineTooltipItem(
                              '${d.month}/${d.day}\n'
                              '${spot.y.toStringAsFixed(1)} kg',
                              TextStyle(
                                fontSize: AppTypography.micro,
                                color: _tooltipText,
                                height: 1.4,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    rangeAnnotations: RangeAnnotations(
                      verticalRangeAnnotations: _periodBands(svc, trend),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 2,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: _p.borderSubtle, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 2,
                          reservedSize: 38,
                          getTitlesWidget: (v, _) => Text(
                            v.toStringAsFixed(0),
                            style: TextStyle(
                              fontSize: AppTypography.micro,
                              fontWeight: FontWeight.w500,
                              color: _p.textTertiary,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          // 固定整数刻度：默认自动刻度可能落在 1.5 / 2.5，
                          // 四舍五入后会重复标注同一天（真机实测出现两个 12/5）。
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) {
                            final rounded = v.roundToDouble();
                            if ((v - rounded).abs() > 0.001) {
                              return const SizedBox.shrink();
                            }
                            final idx = rounded.toInt() - 1;
                            if (idx < 0 || idx >= trend.length) {
                              return const SizedBox.shrink();
                            }
                            final step = (trend.length / 7).ceil().clamp(1, 30);
                            if (idx % step != 0 && idx != trend.length - 1) {
                              return const SizedBox.shrink();
                            }
                            final d = trend[idx].$1;
                            return Text(
                              '${d.month}/${d.day}',
                              style: TextStyle(
                                fontSize: AppTypography.micro,
                                fontWeight: FontWeight.w500,
                                color: _p.textTertiary,
                              ),
                            );
                          },
                        ),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: trend
                            .asMap()
                            .entries
                            .map(
                              (e) => FlSpot((e.key + 1).toDouble(), e.value.$2),
                            )
                            .toList(),
                        isCurved: true,
                        color: _p.rosePrimary,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            // 最新一次体重用实心强调色点强调，其余为空心点。
                            final isLatest = index == barData.spots.length - 1;
                            return FlDotCirclePainter(
                              radius: isLatest ? 5 : 4,
                              color: isLatest ? _p.rosePrimary : Colors.white,
                              strokeWidth: 2,
                              strokeColor: isLatest
                                  ? Colors.white
                                  : _p.rosePrimary,
                            );
                          },
                        ),
                        // 面积改用向下淡出的渐变，比纯色块更轻盈、更有层次。
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _p.rosePrimary.withValues(alpha: 0.22),
                              _p.rosePrimary.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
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
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notification_important_outlined,
                color: AppColors.amber,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sp8),
              Text(
                tr('周期异常提醒'),
                style: TextStyle(
                  fontSize: AppTypography.h2,
                  fontWeight: FontWeight.w600,
                  color: _p.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp12),
          ...anomalies.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sp12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    a.serious ? Icons.error_outline : Icons.info_outline,
                    color: a.serious ? _p.rosePrimary : AppColors.amber,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.title,
                          style: TextStyle(
                            fontSize: AppTypography.body,
                            fontWeight: FontWeight.w600,
                            color: _p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.titleGap),
                        Text(
                          a.detail,
                          style: TextStyle(
                            fontSize: AppTypography.caption,
                            color: _p.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.titleGap),
          // 每条异常文案已自带免责声明；这里提供「不再提示」入口。
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => CycleService.instance.dismissAnomalies(
                anomalies.map((a) => a.id),
              ),
              icon: const Icon(
                Icons.visibility_off_outlined,
                size: AppIconSize.md,
              ),
              label: Text(tr('不再提示')),
              style: TextButton.styleFrom(
                foregroundColor: _p.textSecondary,
                textStyle: const TextStyle(fontSize: AppTypography.caption),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weightStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: AppTypography.micro,
              color: _p.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.titleGap),
          Text(
            value,
            style: TextStyle(
              fontSize: AppTypography.h3,
              fontWeight: FontWeight.w700,
              color: _p.textPrimary,
            ),
          ),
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
        bands.add(
          VerticalRangeAnnotation(
            x1: xs.toDouble(),
            x2: xe.toDouble(),
            color: _p.rosePrimary.withValues(alpha: 0.10),
          ),
        );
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
    final palette = AppColors.of(context);
    final max = items.map((e) => e.count).reduce((a, b) => a > b ? a : b);
    return Column(
      children: items.map((item) {
        final fraction = max == 0 ? 0.0 : item.count / max;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sp12),
          child: Row(
            children: [
              SizedBox(
                width: 60,
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: AppTypography.bodySm,
                    fontWeight: FontWeight.w500,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sp12),
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: palette.bgMuted,
                    borderRadius: AppRadius.circular(
                      context,
                      AppRadiusToken.pill,
                    ),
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
                        borderRadius: AppRadius.circular(
                          context,
                          AppRadiusToken.pill,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sp12),
              SizedBox(
                width: 44,
                child: Text(
                  tr('{n} 天', {'n': item.count}),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: AppTypography.bodySm,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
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
