import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 关于 知序 页：介绍产品定位、设计理念与免责声明。
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 18),
              _buildHero(),
              const SizedBox(height: 16),
              _section(
                title: '知序 是什么',
                body: '知序 是一款离线优先的经期记录与周期追踪应用，'
                    '帮你温柔地记录身体的节律：经期、流量、痛感、情绪、症状与体重，'
                    '并据此推算下一次经期与易孕期。',
              ),
              const SizedBox(height: 14),
              _section(
                title: '我们的设计理念',
                body: '温柔、私密、专注。界面以柔和的莓果色为主调，'
                    '没有广告、没有信息流、没有让你焦虑的社交比较——'
                    '只是一个安静陪伴你的小工具。',
              ),
              const SizedBox(height: 14),
              _features(),
              const SizedBox(height: 14),
              _section(
                title: '离线优先',
                body: '全程无需联网，无账号体系。'
                    '所有数据都在本机，打开即用，断网也能完整使用。',
              ),
              const SizedBox(height: 14),
              _section(
                title: '免责声明',
                body: '知序 提供的预测基于你自己的记录做简单推算，'
                    '仅供参考，不构成医疗建议。如有健康疑虑，'
                    '请咨询专业医生。',
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  '知序 经期日记 · 版本 1.0.0\n无账号 · 无联网 · 数据不上传',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary, height: 1.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(width: 14),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('关于 知序',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
            SizedBox(height: 2),
            Text('温柔陪伴你的周期小工具',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFF58CA5), AppColors.rosePrimary, AppColors.roseDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Icon(Icons.nights_stay, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(height: 14),
          const Text('知序 经期日记',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              )),
          const SizedBox(height: 6),
          const Text('记录、预测、陪伴，都在这一处',
              style: TextStyle(fontSize: 13, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _section({required String title, required String body}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 8),
          Text(body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: AppColors.textSecondary,
              )),
        ],
      ),
    );
  }

  Widget _features() {
    final items = [
      _Feature('记录', Icons.edit_outlined, AppColors.rosePrimary, AppColors.roseSoft),
      _Feature('预测', Icons.auto_graph_outlined, AppColors.periwinkle, AppColors.periwinkleSoft),
      _Feature('日历', Icons.calendar_month_outlined, AppColors.lavender, const Color(0xFFF5F1F8)),
      _Feature('提醒', Icons.notifications_outlined, AppColors.amber, const Color(0xFFFFF7EF)),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('核心功能',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 14),
          Row(
            children: items
                .map((e) => Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(color: e.bg, borderRadius: BorderRadius.circular(16)),
                            child: Icon(e.icon, color: e.color, size: 22),
                          ),
                          const SizedBox(height: 8),
                          Text(e.label,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              )),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _Feature {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  _Feature(this.label, this.icon, this.color, this.bg);
}
