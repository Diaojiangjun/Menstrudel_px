import 'package:flutter/material.dart';
import '../data/phase_care_data.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';

class DietScreen extends StatelessWidget {
  const DietScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final phase = CycleService.instance.currentPhase;
    final care = careFor(phase);

    const generalTips = [
      ('补铁', '瘦肉、动物肝脏、菠菜、红枣、黑芝麻都是好选择。'),
      ('补钙与镁', '深绿叶菜、豆制品、牛奶、坚果有助于缓解紧张和痉挛。'),
      ('温润为主', '红糖姜茶、桂圆红枣汤、温热水比冰饮更让身体舒服。'),
      ('少盐少糖', '经前经中减少重口味和甜食，能减轻水肿和情绪波动。'),
      ('咖啡因适量', '咖啡、浓茶可能加剧焦虑或乳房胀痛，敏感时减少摄入。'),
    ];

    return Scaffold(
      backgroundColor: AppColors.of(context).bgPage,
      appBar: AppBar(
        title: Text(tr('饮食建议')),
        backgroundColor: AppColors.of(context).bgPage,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.of(context).textPrimary,
      ),
      body: SafeArea(
        child: ContentFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).bgCard,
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: phase.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              phase.l10nLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: phase.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr(care.diet),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: AppColors.of(context).textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  tr('通用饮食原则'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...generalTips.map(
                  (tip) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.of(context).bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.of(context).borderSubtle,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 7),
                          decoration: BoxDecoration(
                            color: AppColors.rosePrimary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(tip.$1),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.of(context).textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tr(tip.$2),
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: AppColors.of(context).textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('科普内容仅供了解，不构成医疗建议；如有不适请就医。'),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.of(context).textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
