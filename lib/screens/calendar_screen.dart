import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../screens/log_screen.dart';
import '../theme/app_theme.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final svc = CycleService.instance;

        return Scaffold(
          backgroundColor: AppColors.bgPage,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '日历',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (svc.validLogs.isEmpty) _buildCalendarHint(),
                  if (svc.validLogs.isEmpty) const SizedBox(height: 16),
                  _buildCalendarCard(svc),
                  const SizedBox(height: 16),
                  _buildFertilitySummary(svc),
                  const SizedBox(height: 16),
                  _buildLegend(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalendarCard(CycleService svc) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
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
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => LogScreen(date: selected)));
        },
        calendarFormat: CalendarFormat.month,
        startingDayOfWeek: StartingDayOfWeek.monday,
        daysOfWeekHeight: 30,
        headerStyle: const HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          leftChevronIcon: Icon(
            Icons.chevron_left,
            color: AppColors.textPrimary,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right,
            color: AppColors.textPrimary,
          ),
          titleTextStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        calendarStyle: CalendarStyle(
          selectedDecoration: BoxDecoration(
            color: AppColors.rosePrimary.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
            color: AppColors.rosePrimary,
            fontWeight: FontWeight.w700,
          ),
          todayDecoration: BoxDecoration(
            color: AppColors.rosePrimary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.rosePrimary, width: 1.5),
          ),
          todayTextStyle: const TextStyle(
            color: AppColors.rosePrimary,
            fontWeight: FontWeight.w600,
          ),
          defaultTextStyle: const TextStyle(color: AppColors.textPrimary),
          weekendTextStyle: const TextStyle(color: AppColors.textSecondary),
          outsideTextStyle: const TextStyle(color: AppColors.textTertiary),
        ),
        calendarBuilders: CalendarBuilders(
          dowBuilder: (context, day) {
            final label = DateFormat.E('zh_CN').format(day); // 周一 .. 周日
            final isWeekend =
                day.weekday == DateTime.saturday ||
                day.weekday == DateTime.sunday;
            return Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4, top: 2),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isWeekend
                        ? AppColors.textSecondary
                        : AppColors.textTertiary,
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
    );
  }

  Widget _buildCalendarHint() {
    return GestureDetector(
      onTap: () => _showDayDetail(context, CycleService.instance, _focusedDay),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
            Icon(
              Icons.touch_app_rounded,
              color: AppColors.rosePrimary,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '点击高亮的「今天」开始你的第一次记录',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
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
    final dateLabel = DateFormat('yyyy年M月d日 EEEE', 'zh_CN').format(day);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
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
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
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
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          phase.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: phase.color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (log == null)
                  const Text(
                    '这一天还没有记录',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (log != null) ...[
                  _DetailRow(
                    icon: Icons.water_drop_outlined,
                    label: '流量',
                    value: log.isPeriod ? log.flow.label : '无（非经期）',
                    color: log.isPeriod
                        ? log.flow.color
                        : AppColors.textTertiary,
                  ),
                  _DetailRow(
                    icon: Icons.healing_outlined,
                    label: '痛感',
                    value: log.painLevel.label,
                    color: log.painLevel.color,
                  ),
                  _DetailRow(
                    icon: Icons.emoji_emotions_outlined,
                    label: '情绪',
                    value: log.moods.isEmpty ? '未记录' : log.moods.join('、'),
                    color: AppColors.textSecondary,
                  ),
                  if (log.note != null && log.note!.isNotEmpty)
                    _DetailRow(
                      icon: Icons.notes_outlined,
                      label: '备注',
                      value: log.note!,
                      color: AppColors.textSecondary,
                    ),
                  if (log.symptoms.isNotEmpty)
                    _DetailRow(
                      icon: Icons.medical_information_outlined,
                      label: '症状',
                      value: log.symptoms.join('、'),
                      color: AppColors.textSecondary,
                    ),
                ],
                const SizedBox(height: 18),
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
                      backgroundColor: AppColors.rosePrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('在此日记录 / 编辑'),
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
      color = AppColors.rosePrimary;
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
      caption = '排卵';
    } else if (phase == CyclePhase.fertileWindow) {
      final pc = svc.predictedCycle;
      if (pc != null) {
        final start = pc.fertileWindowStart;
        final n =
            day
                .difference(DateTime(start.year, start.month, start.day))
                .inDays +
            1;
        if (n >= 1 && n <= 10) caption = '易孕$n';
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
                  ? AppColors.rosePrimary.withValues(alpha: 0.18)
                  : color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: isToday
                    ? AppColors.rosePrimary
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
                  fontSize: 13,
                ),
              ),
            ),
          ),
          if (caption != null && caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                caption,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: ovulation ? AppColors.amber : color,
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
    final fmt = DateFormat('M月d日', 'zh_CN');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _fertileItem(
            '下次经期',
            fmt.format(pc.nextPeriodStart),
            AppColors.rosePrimary,
          ),
          _divider(),
          _fertileItem('排卵日', fmt.format(pc.ovulationDay), AppColors.amber),
          _divider(),
          _fertileItem(
            '易孕期',
            '${pc.fertileWindowStart.month}/${pc.fertileWindowStart.day}–${pc.ovulationDay.month}/${pc.ovulationDay.day}',
            AppColors.amber,
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 28, color: AppColors.borderSubtle);

  Widget _fertileItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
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
      _LegendItem('经期', AppColors.rosePrimary),
      _LegendItem('卵泡期', AppColors.periwinkle),
      _LegendItem('易孕/排卵', AppColors.amber),
      _LegendItem('黄体期', AppColors.lavender),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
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
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    e.label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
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
