import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/animations.dart';
import '../data/phase_care_data.dart';
import '../data/myth_data.dart';
import '../utils/constants.dart';
import 'myth_list_screen.dart';
import 'myth_detail_screen.dart';
import 'settings_screen.dart';
import 'diet_screen.dart';
import 'health_tips_screen.dart';

/// 每日关怀页：以当前阶段为主线，组织科普 / 饮食 / 情绪调节卡片流。
///
/// 数据不足时回退到 fallbackCare，页面不空白；卡片反馈复用 mythFeedback 持久化。
class CareScreen extends StatelessWidget {
  const CareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final svc = CycleService.instance;
        final phase = svc.currentPhase;
        final care = careFor(phase);
        final predictedCycle = svc.predictedCycle;
        final daysLeft =
            predictedCycle?.getDaysLeft(DateTime.now(), phase) ?? 0;
        final today = svc.today;
        final todayMyth = myths[todaysMythIndex(today)];
        final palette = AppColors.of(context);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          // 悬浮球留白放在滚动内容末尾：首屏不留空白带，滚到底时卡片避开悬浮球。
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.sp16 + kFabBottomClearance,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.readingMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageH,
                          AppSpacing.pageTop,
                          AppSpacing.pageH,
                          0,
                        ),
                        child: _header(context, phase, palette),
                      ),
                      const SizedBox(height: AppSpacing.cardGap),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageH,
                        ),
                        child: AppAnimations.entrance(
                          child: _phaseCareCard(
                            context,
                            phase,
                            daysLeft,
                            care,
                            palette,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.cardGap),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageH,
                        ),
                        child: _sectionTitle(context, tr('今日关怀卡片'), palette),
                      ),
                      const SizedBox(height: AppSpacing.sp12),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageH,
                        ),
                        child: AppAnimations.entrance(
                          index: 1,
                          child: _scienceCard(context, todayMyth, palette),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sp12),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageH,
                        ),
                        child: AppAnimations.entrance(
                          index: 2,
                          child: _careCards(context, phase, care, palette),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.cardGap),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageH,
                        ),
                        child: AppAnimations.entrance(
                          index: 3,
                          child: _entryTiles(context, palette),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageH,
                          AppSpacing.sp16,
                          AppSpacing.pageH,
                          AppSpacing.sp12,
                        ),
                        child: Text(
                          tr('科普内容仅供了解，不构成医疗建议；如有不适请就医。'),
                          style: TextStyle(
                            fontSize: AppTypography.micro,
                            color: palette.textTertiary,
                          ),
                        ),
                      ),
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

  Widget _sectionTitle(
    BuildContext context,
    String text,
    ColorPalette palette,
  ) {
    return Text(
      text,
      style: TextStyle(
        fontSize: AppTypography.h3,
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      ),
    );
  }

  Widget _header(BuildContext context, CyclePhase phase, ColorPalette palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('关怀'),
              style: TextStyle(
                fontSize: AppTypography.display,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: AppSpacing.sp2),
            Text(
              DateFormat.MMMMEEEEd(
                Localizations.localeOf(context).toLanguageTag(),
              ).format(DateTime.now()),
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sp12,
            vertical: AppSpacing.sp6,
          ),
          decoration: BoxDecoration(
            color: phase.color.withValues(alpha: 0.12),
            borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 8, color: phase.color),
              const SizedBox(width: AppSpacing.sp6),
              Text(
                phase.l10nLabel,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  fontWeight: FontWeight.w600,
                  color: phase.color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _phaseCareCard(
    BuildContext context,
    CyclePhase phase,
    int daysLeft,
    PhaseCare care,
    ColorPalette palette,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.chartCardPad),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        boxShadow: [
          BoxShadow(
            color: palette.rosePrimary.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('{phase}关怀', {'phase': phase.l10nLabel}),
                  style: TextStyle(
                    fontSize: AppTypography.h2,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Text(
                daysLeft > 0
                    ? tr('本阶段还剩 {n} 天', {'n': daysLeft})
                    : tr('按身体感受来就好'),
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sp12,
              vertical: AppSpacing.sp12,
            ),
            decoration: BoxDecoration(
              color: phase.color.withValues(alpha: 0.08),
              borderRadius: AppRadius.circular(context, AppRadiusToken.md),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: AppIconSize.sm,
                  color: phase.color,
                ),
                const SizedBox(width: AppSpacing.sp8),
                Expanded(
                  child: Text(
                    tr(care.highlight),
                    style: TextStyle(
                      fontSize: AppTypography.bodySm,
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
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

  /// 科普卡片（复用今日去谣 + mythFeedback 反馈）。
  Widget _scienceCard(BuildContext context, Myth myth, ColorPalette palette) {
    final feedback = CycleService.instance.mythFeedbackFor(myth.id);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.chartCardPad),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 分类标签宽度随内容变化，长分类名 + 右侧「每日一条」在窄屏上
              // 会挤爆一行（真机实测 RenderFlex 右侧溢出 3.0px），
              // 因此标签放进 Expanded 内左对齐并允许省略号收敛。
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.amber.withValues(alpha: 0.15),
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.pill,
                      ),
                    ),
                    child: Text(
                      tr('今日科普 · {category}', {
                        'category': tr(myth.category),
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTypography.micro,
                        fontWeight: FontWeight.w600,
                        color: palette.amber,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sp8),
              Text(
                tr('每日一条'),
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: palette.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp12),
          Text(
            tr(myth.myth),
            style: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
              decoration: TextDecoration.lineThrough,
              decorationColor: palette.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp8),
          Text(
            tr(myth.truth),
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              height: 1.5,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp12),
          // 用 Wrap 代替 Row + Spacer：窄屏或大字号时按钮自动换行，
          // 不会出现右侧溢出警示条压住「看真相」按钮。
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _feedbackButton(
                    context,
                    myth.id,
                    1,
                    tr('有用'),
                    Icons.thumb_up_alt_outlined,
                    feedback == 1,
                    palette,
                  ),
                  const SizedBox(width: AppSpacing.sp8),
                  _feedbackButton(
                    context,
                    myth.id,
                    -1,
                    tr('没用'),
                    Icons.thumb_down_alt_outlined,
                    feedback == -1,
                    palette,
                  ),
                ],
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MythDetailScreen(myth: myth),
                  ),
                ),
                icon: const Icon(Icons.read_more, size: 16),
                label: Text(
                  tr('看真相'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _feedbackButton(
    BuildContext context,
    String id,
    int value,
    String label,
    IconData icon,
    bool selected,
    ColorPalette palette,
  ) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? palette.roseAccent : palette.textSecondary,
        side: BorderSide(
          color: selected ? palette.rosePrimary : palette.borderSubtle,
        ),
        // 收紧内边距：让「有用 / 没用 / 看真相」三个按钮能挤在同一行，
        // 避免窄屏换行或溢出（原实现在小屏上右侧溢出 3.0px）。
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
        ),
      ),
      onPressed: () =>
          CycleService.instance.setMythFeedback(id, selected ? 0 : value),
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  /// 饮食与情绪调节卡片（按当前阶段筛选，数据不足回退 fallbackCare）。
  Widget _careCards(
    BuildContext context,
    CyclePhase phase,
    PhaseCare care,
    ColorPalette palette,
  ) {
    final fieldOf = <String, String>{'饮食': care.diet, '情绪': care.mood};
    final items = careDimensions
        .where((d) => d.$1 == '饮食' || d.$1 == '情绪')
        .toList();
    return Column(
      children: items.map((dim) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(AppSpacing.compactPad),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: dim.$3.withValues(alpha: 0.12),
                  borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
                ),
                child: Icon(dim.$2, size: AppIconSize.md, color: dim.$3),
              ),
              const SizedBox(width: AppSpacing.sp12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('{phase} · {dimension}', {
                        'phase': phase.l10nLabel,
                        'dimension': tr(dim.$1),
                      }),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp4),
                    Text(
                      tr(fieldOf[dim.$1] ?? ''),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _entryTiles(BuildContext context, ColorPalette palette) {
    final items = [
      _Entry(
        tr('月经去谣'),
        tr('破除常见误区'),
        Icons.lightbulb_outline_rounded,
        palette.amber,
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const MythListScreen()));
        },
      ),
      _Entry(
        tr('饮食建议'),
        tr('当前阶段怎么吃'),
        Icons.restaurant_outlined,
        const Color(0xFF5B9A8B),
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const DietScreen()));
        },
      ),
      _Entry(
        tr('女生注意'),
        tr('卫生、休息与就医'),
        Icons.favorite_outline,
        palette.rosePrimary,
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const HealthTipsScreen()));
        },
      ),
      _Entry(
        tr('提醒设置'),
        tr('经期 / 易孕期提醒'),
        Icons.notifications_outlined,
        palette.periwinkle,
        () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const SettingsScreen(showBackButton: true),
            ),
          );
        },
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: AppSpacing.sp12,
      crossAxisSpacing: AppSpacing.sp12,
      childAspectRatio: 1.45,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: items
          .map(
            (e) => AppPressable(
              onTap: e.onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sp16,
                  AppSpacing.sp12,
                  AppSpacing.sp16,
                  AppSpacing.sp12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
                  border: Border.all(color: palette.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(e.icon, color: e.color, size: 22),
                    const SizedBox(height: AppSpacing.sp8),
                    Text(
                      e.title,
                      style: TextStyle(
                        fontSize: AppTypography.body,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.titleGap),
                    Text(
                      e.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTypography.micro,
                        height: 1.2,
                        color: palette.textSecondary,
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
}

class _Entry {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _Entry(this.title, this.subtitle, this.icon, this.color, this.onTap);
}
