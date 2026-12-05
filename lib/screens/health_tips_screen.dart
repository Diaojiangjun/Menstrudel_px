import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';

class HealthTipsScreen extends StatelessWidget {
  const HealthTipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tips = [
      (
        '经期卫生',
        '每 2-4 小时更换一次卫生用品；睡前务必更换；勤洗手，避免感染。',
        Icons.clean_hands_outlined,
        AppColors.rosePrimary,
      ),
      (
        '保暖',
        '腰腹部保暖能缓解痉挛；避免久坐冰冷地面，空调房备一条小毯子。',
        Icons.wb_sunny_outlined,
        AppColors.amber,
      ),
      (
        '适度运动',
        '经期前三天以散步、拉伸为主；量大的日子避免倒立、剧烈跑跳。',
        Icons.directions_walk_outlined,
        Color(0xFF6A7FB5),
      ),
      (
        '睡眠与休息',
        '保证 7-8 小时睡眠；经前一周尤其容易疲惫，别硬撑。',
        Icons.bedtime_outlined,
        Color(0xFF8B6FB5),
      ),
      (
        '记录观察',
        '连续记录流量、痛感、情绪和症状，能帮你发现个人规律，也方便就医时描述。',
        Icons.edit_calendar_outlined,
        Color(0xFF5B9A8B),
      ),
      (
        '这些情况建议就医',
        '经期超过 7 天、周期短于 21 天或长于 35 天、疼痛影响正常生活、非经期出血等。',
        Icons.local_hospital_outlined,
        Color(0xFFD16666),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.of(context).bgPage,
      appBar: AppBar(
        title: Text(tr('女生注意事项')),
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
                ...tips.map(
                  (tip) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.of(context).bgCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.of(context).borderSubtle,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tip.$4.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(tip.$3, size: 20, color: tip.$4),
                        ),
                        const SizedBox(width: 14),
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
                              const SizedBox(height: 4),
                              Text(
                                tr(tip.$2),
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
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
