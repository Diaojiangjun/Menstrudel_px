import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../l10n/labels.dart';
import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../screens/log_screen.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/app_mode_copy.dart';
import '../utils/constants.dart';
import '../widgets/animations.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  /// 当前主题下解析后的中性色，浅色模式与迁移前完全一致。
  ColorPalette get _p => AppColors.of(context);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final svc = CycleService.instance;
        final wide = AppLayout.isWide(context);

        return Scaffold(
          backgroundColor: _p.bgPage,
          // 悬浮球留白放在滚动内容末尾：首屏不留空白带，滚到底时图例避开悬浮球。
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageH,
                AppSpacing.pageTop,
                AppSpacing.pageH,
                AppSpacing.pageBottom + kFabBottomClearance,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('日历'),
                    style: TextStyle(
                      fontSize: AppTypography.display,
                      fontWeight: FontWeight.w600,
                      color: _p.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.cardGap),
                  if (wide)
                    // 平板横屏：日历主卡在左，预测汇总 / 图例在右。
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 3, child: _buildCalendarCard(svc)),
                        const SizedBox(width: AppSpacing.sp24),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (svc.validLogs.isEmpty) ...<Widget>[
                                _buildCalendarHint(),
                                const SizedBox(height: AppSpacing.cardGap),
                              ],
                              _buildFertilitySummary(svc),
                              const SizedBox(height: AppSpacing.cardGap),
                              _buildLegend(),
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...<Widget>[
                    if (svc.validLogs.isEmpty) _buildCalendarHint(),
                    if (svc.validLogs.isEmpty)
                      const SizedBox(height: AppSpacing.cardGap),
                    _buildCalendarCard(svc),
                    const SizedBox(height: AppSpacing.cardGap),
                    _buildFertilitySummary(svc),
                    const SizedBox(height: AppSpacing.cardGap),
                    _buildLegend(),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 中英文日期格式：中文保留「2025年12月5日 星期五」，英文用本地化全日期。
  String _formatFullDate(DateTime day) {
    final locale = L10n.localeTag;
    if (locale.startsWith('en')) {
      return DateFormat.yMMMMEEEEd(locale).format(day);
    }
    return DateFormat('yyyy年M月d日 EEEE', locale).format(day);
  }

  /// 汇总卡使用的月日格式：中文「12月5日」，英文「Dec 5」。
  DateFormat _monthDayFormat() {
    final locale = L10n.localeTag;
    if (locale.startsWith('en')) return DateFormat.MMMd(locale);
    return DateFormat('M月d日', locale);
  }

  Widget _buildCalendarCard(CycleService svc) {
    return Container(
      decoration: BoxDecoration(
        color: _p.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        boxShadow: [
          BoxShadow(
            color: _p.textPrimary.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.compactPad),
      // 日历是密集网格：局部限制字号上限，避免系统大字号（1.3/1.5）把
      // 日期格与「易孕 N」标注挤到行高之外；页面标题、汇总卡仍跟随全局字号。
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: TableCalendar(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          locale: L10n.localeTag,
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selected, focused) {
            setState(() {
              _selectedDay = selected;
              _focusedDay = focused;
            });
            _showDayDetail(context, svc, selected);
          },
          onDayLongPressed: (selected, focused) {
            setState(() {
              _selectedDay = selected;
              _focusedDay = focused;
            });
            // 长按直接打开当日编辑/补录
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => LogScreen(date: selected)),
            );
          },
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.monday,
          daysOfWeekHeight: 30,
          // 日期格内含 36dp 圆 + 「易孕N」标注，默认 52 行高会溢出 2px；
          // 放宽到 60 同时给大字号留出余量。
          rowHeight: 60,
          headerStyle: HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
            leftChevronIcon: Icon(Icons.chevron_left, color: _p.textPrimary),
            rightChevronIcon: Icon(Icons.chevron_right, color: _p.textPrimary),
            titleTextStyle: TextStyle(
              fontSize: AppTypography.h2,
              fontWeight: FontWeight.w600,
              color: _p.textPrimary,
            ),
          ),
          calendarStyle: CalendarStyle(
            selectedDecoration: BoxDecoration(
              color: _p.rosePrimary.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            selectedTextStyle: TextStyle(
              color: _p.rosePrimary,
              fontWeight: FontWeight.w700,
            ),
            todayDecoration: BoxDecoration(
              color: _p.rosePrimary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: _p.rosePrimary, width: 1.5),
            ),
            todayTextStyle: TextStyle(
              color: _p.rosePrimary,
              fontWeight: FontWeight.w600,
            ),
            defaultTextStyle: TextStyle(color: _p.textPrimary),
            weekendTextStyle: TextStyle(color: _p.textSecondary),
            outsideTextStyle: TextStyle(color: _p.textTertiary),
          ),
          calendarBuilders: CalendarBuilders(
            dowBuilder: (context, day) {
              final label = DateFormat.E(L10n.localeTag).format(day);
              final isWeekend =
                  day.weekday == DateTime.saturday ||
                  day.weekday == DateTime.sunday;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppSpacing.sp4,
                    top: AppSpacing.sp2,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      fontWeight: FontWeight.w600,
                      color: isWeekend ? _p.textSecondary : _p.textTertiary,
                    ),
                  ),
                ),
              );
            },
            defaultBuilder: (context, day, focusedMonth) =>
                _buildMarkedCell(svc, day, isToday: false, isSelected: false),
            todayBuilder: (context, day, focusedMonth) =>
                _buildMarkedCell(svc, day, isToday: true, isSelected: false),
            selectedBuilder: (context, day, focusedMonth) =>
                _buildMarkedCell(svc, day, isToday: false, isSelected: true),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarHint() {
    return AppPressable(
      onTap: () => _showDayDetail(context, CycleService.instance, _focusedDay),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.cardPad,
          vertical: AppSpacing.sp12,
        ),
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
            Icon(
              Icons.touch_app_rounded,
              color: _p.rosePrimary,
              size: AppIconSize.xl,
            ),
            const SizedBox(width: AppSpacing.sp12),
            Expanded(
              child: Text(
                tr('点击高亮的「今天」开始你的第一次记录'),
                style: TextStyle(
                  fontSize: AppTypography.bodySm,
                  color: _p.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDayDetail(BuildContext context, CycleService svc, DateTime day) {
    final log = svc.getLog(day);
    final predicted = svc.predictedCycle;
    var phase = predicted?.getPhaseForDate(day);
    if (predicted != null &&
        DateUtils.isSameDay(day, predicted.nextPeriodStart)) {
      // 预测的下次经期首日：getPhaseForDate 会返回 late，这里显式标为经期。
      phase = CyclePhase.menstruation;
    }
    final dateLabel = _formatFullDate(day);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _p.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageH,
              AppSpacing.sp20,
              AppSpacing.pageH,
              AppSpacing.sp24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: AppTypography.h2,
                        fontWeight: FontWeight.w600,
                        color: _p.textPrimary,
                      ),
                    ),
                    if (phase != null &&
                        phase != CyclePhase.unknown &&
                        phase != CyclePhase.late)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: phase.color.withValues(alpha: 0.15),
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.pill,
                          ),
                        ),
                        child: Text(
                          phase.l10nLabel,
                          style: TextStyle(
                            fontSize: AppTypography.caption,
                            fontWeight: FontWeight.w500,
                            color: phase.color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sp18),
                if (log == null)
                  Text(
                    tr('这一天还没有记录'),
                    style: TextStyle(
                      fontSize: AppTypography.body,
                      color: _p.textSecondary,
                    ),
                  ),
                if (log != null) ...[
                  _DetailRow(
                    icon: Icons.water_drop_outlined,
                    label: tr('流量'),
                    value: log.isPeriod ? log.flow.l10nLabel : tr('无（非经期）'),
                    color: log.isPeriod ? log.flow.color : _p.textTertiary,
                  ),
                  _DetailRow(
                    icon: Icons.healing_outlined,
                    label: tr('痛感'),
                    value: log.painLevel.l10nLabel,
                    color: log.painLevel.color,
                  ),
                  _DetailRow(
                    icon: Icons.emoji_emotions_outlined,
                    label: tr('情绪'),
                    value: log.moods.isEmpty
                        ? tr('未记录')
                        : log.moods.map(tr).join(tr('、')),
                    color: _p.textSecondary,
                  ),
                  if (log.note != null && log.note!.isNotEmpty)
                    _DetailRow(
                      icon: Icons.notes_outlined,
                      label: tr('备注'),
                      value: log.note!,
                      color: _p.textSecondary,
                    ),
                  if (log.symptoms.isNotEmpty)
                    _DetailRow(
                      icon: Icons.medical_information_outlined,
                      label: tr('症状'),
                      value: log.symptoms.map(tr).join(tr('、')),
                      color: _p.textSecondary,
                    ),
                ],
                const SizedBox(height: AppSpacing.sp18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => LogScreen(date: day)),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _p.rosePrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.circular(
                          context,
                          AppRadiusToken.md,
                        ),
                      ),
                    ),
                    child: Text(tr('在此日记录 / 编辑')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 根据当日记录 / 预测阶段，决定该单元格的标记配色；无数据则返回 null 交给默认渲染。
  Widget? _buildMarkedCell(
    CycleService svc,
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
  }) {
    final log = svc.getLog(day);
    final predicted = svc.predictedCycle;
    var phase = predicted?.getPhaseForDate(day);
    if (predicted != null &&
        DateUtils.isSameDay(day, predicted.nextPeriodStart)) {
      phase = CyclePhase.menstruation;
    }
    Color color;
    bool isSolid = false;
    bool ovulation = false;
    if (log?.isPeriod == true) {
      color = _p.rosePrimary;
      isSolid = true;
    } else {
      if (phase != null &&
          phase != CyclePhase.unknown &&
          phase != CyclePhase.late) {
        color = phase.color;
        ovulation = phase == CyclePhase.ovulation;
      } else {
        return null;
      }
    }
    String? caption;
    if (ovulation) {
      caption = tr('排卵');
    } else if (phase == CyclePhase.fertileWindow) {
      final pc = svc.predictedCycle;
      if (pc != null) {
        final start = pc.fertileWindowStart;
        final n =
            day
                .difference(DateTime(start.year, start.month, start.day))
                .inDays +
            1;
        if (n >= 1 && n <= 10) caption = tr('易孕{n}', {'n': n});
      }
    }
    return _dayCell(
      day,
      color,
      caption: caption,
      isSolid: isSolid,
      ovulation: ovulation,
      isToday: isToday,
      isSelected: isSelected,
    );
  }

  Widget _dayCell(
    DateTime day,
    Color color, {
    String? caption,
    bool isSolid = false,
    bool ovulation = false,
    bool isToday = false,
    bool isSelected = false,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isSolid
                  ? color
                  : isSelected
                  ? _p.rosePrimary.withValues(alpha: 0.18)
                  : color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: isToday
                    ? _p.rosePrimary
                    : ovulation
                    ? color
                    : Colors.transparent,
                width: isToday ? 1.5 : (ovulation ? 2 : 0),
              ),
            ),
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: isSolid ? Colors.white : color,
                  fontWeight: FontWeight.w600,
                  fontSize: AppTypography.bodySm,
                ),
              ),
            ),
          ),
          if (caption != null && caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sp2),
              // 「易孕10」这类 4 字标注在窄格子里可能超宽，按格子宽度等比缩小。
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  caption,
                  style: TextStyle(
                    fontSize: AppTypography.micro,
                    fontWeight: FontWeight.w600,
                    color: ovulation ? AppColors.amber : color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFertilitySummary(CycleService svc) {
    final pc = svc.predictedCycle;
    if (pc == null) return const SizedBox.shrink();
    final fmt = _monthDayFormat();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.compactPad),
      decoration: BoxDecoration(
        color: _p.bgCard,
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
          Row(
            children: [
              _fertileItem(
                tr('下次经期'),
                fmt.format(pc.nextPeriodStart),
                _p.rosePrimary,
              ),
              _divider(),
              _fertileItem(
                tr('排卵日'),
                fmt.format(pc.ovulationDay),
                AppColors.amber,
              ),
              _divider(),
              _fertileItem(
                tr('易孕期'),
                '${pc.fertileWindowStart.month}/${pc.fertileWindowStart.day}–${pc.ovulationDay.month}/${pc.ovulationDay.day}',
                AppColors.amber,
              ),
            ],
          ),
          if (pc.isOvulationObserved) ...<Widget>[
            const SizedBox(height: AppSpacing.sp8),
            Text(
              tr('排卵日依据：{source}', {
                'source': tr(ovulationSourceLabel(pc.ovulationSource)),
              }),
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

  Widget _divider() => Container(width: 1, height: 28, color: _p.borderSubtle);

  Widget _fertileItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: AppTypography.micro,
              color: _p.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            value,
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    final items = [
      _LegendItem(tr('经期'), _p.rosePrimary),
      _LegendItem(tr('卵泡期'), AppColors.periwinkle),
      _LegendItem(tr('易孕/排卵'), AppColors.amber),
      _LegendItem(tr('黄体期'), AppColors.lavender),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _p.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.lg),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: items
            .map(
              (e) => Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: e.color,
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.xs,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sp6),
                  Text(
                    e.label,
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      color: _p.textSecondary,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sp12),
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w500,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem {
  final String label;
  final Color color;
  _LegendItem(this.label, this.color);
}
