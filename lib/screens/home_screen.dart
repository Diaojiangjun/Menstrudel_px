import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../models/cycle_models.dart';
import '../models/personalization.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/app_mode_copy.dart';
import '../utils/constants.dart';
import '../utils/prediction_copy.dart';
import '../widgets/animations.dart';
import '../widgets/cycle_ring.dart';
import '../widgets/default_avatars.dart';
import 'avatar_picker_screen.dart';
import 'insights_screen.dart';
import 'log_screen.dart';

/// 首页。
///
/// 模块显示由 [HomeModule] 开关控制（个性化页配置）：
/// 周期卡片**恒在**；全部可关模块关闭时，周期卡下方显示引导卡，首页不空白。
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return tr('早安');
    if (hour < 18) return tr('午安');
    return tr('晚安');
  }

  String get _displayName {
    final name = StorageService().getSettings().username;
    return (name == null || name.isEmpty) ? tr('你') : name;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final p = AppColors.of(context);
        final svc = CycleService.instance;
        final phase = svc.currentPhase;
        final cycleDay = svc.cycleDay;
        final prediction = svc.prediction;
        final enhanced = svc.enhancedPrediction;
        final cycleLength = prediction?.averageCycleLength ?? 28;
        final todayLog = svc.getLog(svc.today);
        final anomalies = svc.anomalies;

        // 首页模块开关（周期卡恒 true）。
        final settings = StorageService().getSettings();
        final mode = AppMode.parse(settings.appMode);
        final modules = HomeModule.normalized(settings.homeModules);
        final showQuickLog = modules[HomeModule.quickLog.key] ?? true;
        final showTodayStatus = modules[HomeModule.todayStatus.key] ?? true;
        final showChart = modules[HomeModule.chart.key] ?? true;
        final showReminder = modules[HomeModule.reminder.key] ?? true;
        // 全部可关模块都关闭 → 显示引导卡，避免首页残缺。
        final allOptionalOff = !showQuickLog && !showTodayStatus;

        // 左列：周期主卡 + 异常提醒；右列：快捷记录 + 今日状态。
        // 平板横屏两列并排，手机竖屏按原顺序单列堆叠。
        final primaryBlocks = <Widget>[
          _buildCycleCard(
            context,
            cycleDay,
            phase,
            cycleLength,
            prediction,
            p,
            showChart: showChart,
            enhanced: enhanced,
          ),
          if (mode != AppMode.normal)
            _buildModeCard(context, svc.predictedCycle, mode, p),
          if (showReminder && anomalies.isNotEmpty)
            _buildAnomalyBanner(context, anomalies, p),
        ];
        final secondaryBlocks = <Widget>[
          if (showQuickLog) _buildQuickLogGrid(context, p),
          if (showTodayStatus) _buildTodayStatus(context, todayLog, p),
          if (allOptionalOff) _buildEmptyGuideCard(context, p),
        ];

        Widget stacked(List<Widget> items) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < items.length; i++) ...<Widget>[
                items[i],
                if (i < items.length - 1)
                  const SizedBox(height: AppSpacing.cardGap),
              ],
            ],
          );
        }

        final wide = AppLayout.isWide(context);

        return Scaffold(
          backgroundColor: p.bgPage,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageH,
                AppSpacing.pageTop,
                AppSpacing.pageH,
                // 留白放在滚动内容末尾：首屏不留空白带，滚到底时最后一张卡避开悬浮球。
                AppSpacing.pageBottom + kFabBottomClearance,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeader(context, p),
                  const SizedBox(height: AppSpacing.cardGap),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 3, child: stacked(primaryBlocks)),
                        const SizedBox(width: AppSpacing.sp24),
                        Expanded(flex: 2, child: stacked(secondaryBlocks)),
                      ],
                    )
                  else
                    stacked(<Widget>[...primaryBlocks, ...secondaryBlocks]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ColorPalette p) {
    final avatar = AvatarCatalog.resolve(
      StorageService().getSettings().avatarId,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                tr('{greeting}，{name}', {
                  'greeting': _greeting,
                  'name': _displayName,
                }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTypography.body,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sp2),
              Text(
                DateFormat.MMMMEEEEd(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(DateTime.now()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTypography.display,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        // 与设置页资料卡一致，展示用户选中的个性化头像。
        Semantics(
          button: true,
          label: tr('选择头像'),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AvatarPickerScreen()),
            ),
            customBorder: const CircleBorder(),
            child: DefaultAvatarView(spec: avatar, size: 44, showBadge: false),
          ),
        ),
      ],
    );
  }

  /// 备孕 / 避孕模式提示卡：同一套数据、不同视角。
  ///
  /// - 备孕：展示易孕窗口与排卵日，并提示配合 BBT / 排卵试纸。
  /// - 避孕：强制免责声明，避免把「安全期」误当避孕手段。
  Widget _buildModeCard(
    BuildContext context,
    PredictedCycle? predicted,
    AppMode mode,
    ColorPalette p,
  ) {
    final trying = mode == AppMode.tryingToConceive;
    final color = trying ? p.sage : p.amber;
    final lines = trying
        ? <String>[fertileWindowText(predicted), tryingModeTip]
        : <String>[avoidingModeDisclaimer];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sp16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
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
            color: color,
            size: AppIconSize.xl,
          ),
          const SizedBox(width: AppSpacing.sp12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  trying ? tr('备孕模式') : tr('避孕模式'),
                  style: TextStyle(
                    fontSize: AppTypography.body,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sp4),
                ...lines.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sp2),
                    child: Text(
                      line,
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: p.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部周期异常提醒横幅（受 `reminder` 开关控制）。
  Widget _buildAnomalyBanner(
    BuildContext context,
    List<CycleAnomaly> anomalies,
    ColorPalette p,
  ) {
    return AppPressable(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const InsightsScreen())),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sp16),
        decoration: BoxDecoration(
          color: AppColors.amber.withValues(alpha: 0.14),
          borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
          border: Border.all(
            color: AppColors.amber.withValues(alpha: 0.45),
            width: AppDivider.thickness,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.notification_important_outlined,
              color: AppColors.amber,
              size: AppIconSize.xl,
            ),
            const SizedBox(width: AppSpacing.sp12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    tr('周期异常提醒'),
                    style: TextStyle(
                      fontSize: AppTypography.body,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.titleGap),
                  Text(
                    anomalies.length == 1
                        ? anomalies.first.title
                        : tr('{n} 项需要留意，点此查看', {
                            'n': anomalies.length,
                          }),
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: p.textTertiary,
              size: AppIconSize.lg,
            ),
          ],
        ),
      ),
    );
  }

  /// 全部可关模块关闭时的引导卡（首页不留白）。
  Widget _buildEmptyGuideCard(BuildContext context, ColorPalette p) {
    return Material(
      color: p.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              tr('记录第一次'),
              style: TextStyle(
                fontSize: AppTypography.h2,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sp4),
            Text(
              tr('记下经期首日，就能看到周期长度、阶段与预测。'),
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sp12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LogScreen(date: DateTime.now()),
                  ),
                ),
                child: Text(tr('去记录')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleCard(
    BuildContext context,
    int cycleDay,
    CyclePhase phase,
    int cycleLength,
    PeriodPredictionResult? prediction,
    ColorPalette p, {
    required bool showChart,
    EnhancedPredictionResult? enhanced,
  }) {
    final subtitle = prediction == null
        ? tr('记录两次经期后可预测')
        : (prediction.daysUntilDue >= 0
              ? tr('预计 {n} 天后下次经期', {'n': prediction.daysUntilDue})
              : tr('经期已延迟 {n} 天', {'n': -prediction.daysUntilDue}));
    final confidenceColor = enhanced == null
        ? p.textSecondary
        : (enhanced.confidence == 'high'
              ? p.sage
              : (enhanced.confidence == 'medium'
                    ? AppColors.amber
                    : p.textSecondary));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.chartCardPad),
      decoration: BoxDecoration(
        color: p.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        boxShadow: AppShadow.of(context, AppShadowLevel.e2),
      ),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                tr('当前周期'),
                style: TextStyle(
                  fontSize: AppTypography.h2,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              Text(
                phase.l10nLabel,
                style: TextStyle(
                  fontSize: AppTypography.bodySm,
                  fontWeight: FontWeight.w500,
                  color: phase.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp18),
          // HM-2：chart 关闭时只隐藏环形图与图例，卡片不塌陷。
          if (showChart) ...<Widget>[
            CycleRing(cycleDay: cycleDay, cycleLength: cycleLength),
            const SizedBox(height: AppSpacing.sp12),
            _buildLegend(context, p),
            const SizedBox(height: AppSpacing.sp16),
          ],
          Text(
            subtitle,
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: p.textSecondary,
            ),
          ),
          // 预测可靠性：区间、置信度与依据，回答「为什么是这个日期」。
          if (enhanced != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sp8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sp8,
                vertical: AppSpacing.sp4,
              ),
              decoration: BoxDecoration(
                color: confidenceColor.withValues(alpha: 0.14),
                borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.verified_outlined,
                    size: AppIconSize.sm,
                    color: confidenceColor,
                  ),
                  const SizedBox(width: AppSpacing.sp4),
                  Text(
                    tr('预测可靠性 {level}', {
                      'level': tr(confidenceLabel(enhanced.confidence)),
                    }),
                    style: TextStyle(
                      fontSize: AppTypography.micro,
                      fontWeight: FontWeight.w600,
                      color: confidenceColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sp4),
            Text(
              predictionRangeText(enhanced),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sp2),
            Text(
              predictionBasisText(enhanced),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.micro,
                color: p.textTertiary,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegend(BuildContext context, ColorPalette p) {
    final items = <(String, Color)>[
      (tr('经期'), CyclePhase.menstruation.color),
      (tr('卵泡期'), CyclePhase.follicular.color),
      (tr('易孕·排卵'), CyclePhase.fertileWindow.color),
      (tr('黄体期'), CyclePhase.luteal.color),
    ];
    // 用 Wrap 而非 Row：窄屏 / 大字号下自动换行，避免 RenderFlex 溢出。
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      spacing: AppSpacing.sp12,
      runSpacing: AppSpacing.sp4,
      children: items.map((e) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: e.$2,
                borderRadius: AppRadius.circular(context, AppRadiusToken.xs),
              ),
            ),
            const SizedBox(width: AppSpacing.sp4),
            Text(
              e.$1,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTypography.micro,
                color: p.textSecondary,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildQuickLogGrid(BuildContext context, ColorPalette p) {
    // 浅色模式沿用原有柔和底色；深色模式下改用语义色与卡片色混合出的
    // 低亮度底，避免 4 个浅粉/米色圆形在深色页面上过亮（真机 P3-1）。
    final dark = Theme.of(context).brightness == Brightness.dark;
    Color tileBg(Color lightTint, Color semantic) => dark
        ? Color.alphaBlend(semantic.withValues(alpha: 0.16), p.bgCard)
        : lightTint;
    final items = <_QuickLogItem>[
      _QuickLogItem(
        tr('记经期'),
        Icons.water_drop_outlined,
        tileBg(p.roseSoft, p.rosePrimary),
        p.rosePrimary,
        0,
      ),
      _QuickLogItem(
        tr('记流量'),
        Icons.opacity_outlined,
        tileBg(const Color(0xFFFFF5F2), AppColors.periwinkle),
        dark ? AppColors.periwinkle : const Color(0xFF6A7FB5),
        1,
      ),
      _QuickLogItem(
        tr('记痛感'),
        Icons.healing_outlined,
        tileBg(const Color(0xFFFDF8F2), AppColors.amber),
        dark ? AppColors.amber : const Color(0xFFA67860),
        2,
      ),
      _QuickLogItem(
        tr('记情绪'),
        Icons.emoji_emotions_outlined,
        tileBg(const Color(0xFFF5F1F8), AppColors.lavender),
        dark ? AppColors.lavender : const Color(0xFF8B6FB5),
        3,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          tr('快捷记录'),
          style: TextStyle(
            fontSize: AppTypography.h2,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sp12),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: AppSpacing.sp4),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sp16),
            itemBuilder: (_, i) {
              final e = items[i];
              return AppPressable(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LogScreen(initialTab: e.tab),
                  ),
                ),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: e.bg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: e.bg.withValues(alpha: 0.6),
                            width: AppDivider.thickness,
                          ),
                        ),
                        child: Icon(
                          e.icon,
                          color: e.fg,
                          size: AppIconSize.x2xl,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sp6),
                      Text(
                        e.label,
                        style: TextStyle(
                          fontSize: AppTypography.caption,
                          fontWeight: FontWeight.w500,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTodayStatus(
    BuildContext context,
    DailyLog? log,
    ColorPalette p,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              tr('今日状态'),
              style: TextStyle(
                fontSize: AppTypography.h2,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            Text(
              DateFormat.MMMd(
                Localizations.localeOf(context).toLanguageTag(),
              ).format(DateTime.now()),
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sp12),
        AppPressable(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => LogScreen(date: DateTime.now())),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.cardPad,
              vertical: AppSpacing.sp16,
            ),
            decoration: BoxDecoration(
              color: p.bgCard,
              borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
              border: Border.all(
                color: p.borderSubtle,
                width: AppDivider.thickness,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.roseSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    log?.isPeriod == true
                        ? Icons.water_drop
                        : Icons.circle_outlined,
                    color: p.rosePrimary,
                    size: AppIconSize.md,
                  ),
                ),
                const SizedBox(width: AppSpacing.sp12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        log != null ? _summaryText(log) : tr('今天还没有记录'),
                        style: TextStyle(
                          fontSize: AppTypography.body,
                          fontWeight: FontWeight.w500,
                          color: p.textPrimary,
                        ),
                      ),
                      if (log != null)
                        Text(
                          tr('情绪：{moods} · {time}', {
                            'moods': log.moods.isEmpty
                                ? tr('平静')
                                : log.moods.map((m) => tr(m)).join(tr('、')),
                            'time': DateFormat('HH:mm').format(log.createdAt),
                          }),
                          style: TextStyle(
                            fontSize: AppTypography.caption,
                            color: p.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _summaryText(DailyLog log) {
    final parts = <String>[];
    if (log.isPeriod) {
      parts.add(tr('流量{flow}', {'flow': log.flow.l10nLabel}));
    }
    if (log.painLevel != PainLevel.none) {
      parts.add(tr('痛感{pain}', {'pain': log.painLevel.l10nLabel}));
    }
    if (log.symptoms.isNotEmpty) {
      final symptoms = log.symptoms.map((s) {
        final intensity = tr(symptomIntensityLabel(log.intensityOf(s)));
        return '${tr(s)}($intensity)';
      }).join(tr('、'));
      parts.add(tr('症状{symptoms}', {'symptoms': symptoms}));
    }
    if (parts.isEmpty) return tr('已记录：无经期 / 无痛感');
    return tr('已记录：{items}', {'items': parts.join(' · ')});
  }
}

/// 快捷记录项元数据。
class _QuickLogItem {
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final int tab;

  const _QuickLogItem(this.label, this.icon, this.bg, this.fg, this.tab);
}
