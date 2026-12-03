import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/cycle_ring.dart';
import 'log_screen.dart';
import 'insights_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return '早安';
    if (hour < 18) return '午安';
    return '晚安';
  }

  String get _displayName {
    final name = StorageService().getSettings().username;
    return (name == null || name.isEmpty) ? '你' : name;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final svc = CycleService.instance;
        final phase = svc.currentPhase;
        final cycleDay = svc.cycleDay;
        final prediction = svc.prediction;
        final cycleLength = prediction?.averageCycleLength ?? 28;
        final todayLog = svc.getLog(svc.today);
        final anomalies = svc.anomalies;

        return Scaffold(
          backgroundColor: AppColors.bgPage,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 18),
                  if (anomalies.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const InsightsScreen(),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.notification_important_outlined,
                                color: AppColors.amber,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '周期异常提醒',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      anomalies.length == 1
                                          ? anomalies.first.title
                                          : '${anomalies.length} 项需要留意，点此查看',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: AppColors.textTertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  _buildCycleCard(cycleDay, phase, cycleLength, prediction),
                  const SizedBox(height: 18),
                  _buildQuickLogGrid(context),
                  const SizedBox(height: 18),
                  _buildTodayStatus(context, todayLog),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_greeting，$_displayName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                DateFormat('M月d日 EEEE', 'zh_CN').format(DateTime.now()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.roseSoft,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(Icons.person_outline, color: AppColors.rosePrimary),
        ),
      ],
    );
  }

  Widget _buildCycleCard(
    int cycleDay,
    CyclePhase phase,
    int cycleLength,
    PeriodPredictionResult? prediction,
  ) {
    final subtitle = prediction == null
        ? '记录两次经期后可预测'
        : (prediction.daysUntilDue >= 0
              ? '预计 ${prediction.daysUntilDue} 天后下次经期'
              : '经期已延迟 ${-prediction.daysUntilDue} 天');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.rosePrimary.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '当前周期',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                phase.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: phase.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          CycleRing(cycleDay: cycleDay, cycleLength: cycleLength),
          const SizedBox(height: 14),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    final items = [
      _LegendItem('经期', CyclePhase.menstruation.color),
      _LegendItem('卵泡期', CyclePhase.follicular.color),
      _LegendItem('易孕/排卵', CyclePhase.fertileWindow.color),
      _LegendItem('黄体期', CyclePhase.luteal.color),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: items
          .map(
            (e) => Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: e.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  e.label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  Widget _buildQuickLogGrid(BuildContext context) {
    final items = [
      _QuickLogItem(
        '记经期',
        Icons.water_drop_outlined,
        AppColors.roseSoft,
        AppColors.rosePrimary,
        0,
      ),
      _QuickLogItem(
        '记流量',
        Icons.opacity_outlined,
        const Color(0xFFFFF5F2),
        const Color(0xFF6A7FB5),
        1,
      ),
      _QuickLogItem(
        '记痛感',
        Icons.healing_outlined,
        const Color(0xFFFDF8F2),
        const Color(0xFFA67860),
        2,
      ),
      _QuickLogItem(
        '记情绪',
        Icons.emoji_emotions_outlined,
        const Color(0xFFF5F1F8),
        const Color(0xFF8B6FB5),
        3,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '快捷记录',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 13),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 4),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 18),
            itemBuilder: (_, i) {
              final e = items[i];
              return GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LogScreen(initialTab: e.tab),
                  ),
                ),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: e.bg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: e.bg.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Icon(e.icon, color: e.fg, size: 26),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        e.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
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

  Widget _buildTodayStatus(BuildContext context, DailyLog? log) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '今日状态',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              DateFormat('M月d日', 'zh_CN').format(DateTime.now()),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => LogScreen(date: DateTime.now())),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.roseSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    log?.isPeriod == true
                        ? Icons.water_drop
                        : Icons.circle_outlined,
                    color: AppColors.rosePrimary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log != null ? _summaryText(log) : '今天还没有记录',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (log != null)
                        Text(
                          '情绪：${log.moods.isEmpty ? '平静' : log.moods.join('、')} · ${DateFormat('HH:mm').format(log.createdAt)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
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
      parts.add('流量${log.flow.label}');
    }
    if (log.painLevel != PainLevel.none) {
      parts.add('痛感${log.painLevel.label}');
    }
    if (log.symptoms.isNotEmpty) {
      parts.add('症状${log.symptoms.join('、')}');
    }
    if (parts.isEmpty) return '已记录：无经期 / 无痛感';
    return '已记录：${parts.join(' · ')}';
  }
}

class _LegendItem {
  final String label;
  final Color color;
  _LegendItem(this.label, this.color);
}

class _QuickLogItem {
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final int tab;
  _QuickLogItem(this.label, this.icon, this.bg, this.fg, this.tab);
}
