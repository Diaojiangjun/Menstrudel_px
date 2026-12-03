import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../data/phase_care_data.dart';
import '../data/myth_data.dart';
import 'myth_list_screen.dart';
import 'myth_detail_screen.dart';
import 'settings_screen.dart';
import 'diet_screen.dart';
import 'health_tips_screen.dart';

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
        final fieldOf = <String, String>{
          '饮食': care.diet,
          '运动': care.exercise,
          '情绪': care.mood,
          '睡眠': care.sleep,
        };

        return Scaffold(
          backgroundColor: AppColors.bgPage,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(phase),
                  const SizedBox(height: 16),
                  _phaseCareCard(phase, daysLeft, care, fieldOf),
                  const SizedBox(height: 16),
                  _todayMythCard(context, todayMyth),
                  const SizedBox(height: 16),
                  _entryTiles(context),
                  const SizedBox(height: 12),
                  const Text(
                    '科普内容仅供了解，不构成医疗建议；如有不适请就医。',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(CyclePhase phase) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '关怀',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              DateFormat('M月d日 EEEE', 'zh_CN').format(DateTime.now()),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: phase.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 8, color: phase.color),
              const SizedBox(width: 6),
              Text(
                phase.label,
                style: TextStyle(
                  fontSize: 12,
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
    CyclePhase phase,
    int daysLeft,
    PhaseCare care,
    Map<String, String> fieldOf,
  ) {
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
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${phase.label}关怀',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                daysLeft > 0 ? '本阶段还剩 $daysLeft 天' : '按身体感受来就好',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: phase.color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.favorite_rounded, size: 16, color: phase.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    care.highlight,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...careDimensions.map((dim) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: dim.$3.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(dim.$2, size: 18, color: dim.$3),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dim.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fieldOf[dim.$1]!,
                          style: const TextStyle(
                            fontSize: 12.5,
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
          }),
        ],
      ),
    );
  }

  Widget _todayMythCard(BuildContext context, Myth myth) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '今日去谣 · ${myth.category}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade700,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                '每日一条',
                style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            myth.myth,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MythDetailScreen(myth: myth)),
              ),
              child: const Text('看真相'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _entryTiles(BuildContext context) {
    final items = [
      _Entry(
        '月经去谣',
        '破除常见误区',
        Icons.lightbulb_outline_rounded,
        AppColors.amber,
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const MythListScreen()));
        },
      ),
      _Entry(
        '饮食建议',
        '当前阶段怎么吃',
        Icons.restaurant_outlined,
        const Color(0xFF5B9A8B),
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const DietScreen()));
        },
      ),
      _Entry(
        '女生注意',
        '卫生、休息与就医',
        Icons.favorite_outline,
        AppColors.rosePrimary,
        () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const HealthTipsScreen()));
        },
      ),
      _Entry(
        '提醒设置',
        '经期 / 易孕期提醒',
        Icons.notifications_outlined,
        AppColors.periwinkle,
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
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: items
          .map(
            (e) => GestureDetector(
              onTap: e.onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(e.icon, color: e.color, size: 22),
                    const SizedBox(height: 8),
                    Text(
                      e.title,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      e.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        color: AppColors.textSecondary,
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
