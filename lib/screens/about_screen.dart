import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';

/// 关于 知序 页：介绍产品定位、设计理念与免责声明。
///
/// 页面无 AppBar，因此用 [AnnotatedRegion] 单独声明状态栏样式，
/// 避免深色主题下沿用上一页的「浅色图标」而在浅底上不可读。
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Scaffold(
      backgroundColor: palette.bgPage,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyleOf(context),
        child: SafeArea(
          child: ContentFrame(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, palette),
                  const SizedBox(height: 18),
                  _buildHero(),
                  const SizedBox(height: 16),
                  _section(
                    palette: palette,
                    title: tr('知序 是什么'),
                    body: tr(
                      '知序 是一款离线优先的经期记录与周期追踪应用，'
                      '帮你温柔地记录身体的节律：经期、流量、痛感、情绪、症状与体重，'
                      '并据此推算下一次经期与易孕期。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    title: tr('我们的设计理念'),
                    body: tr(
                      '温柔、私密、专注。界面以柔和的莓果色为主调，'
                      '没有广告、没有信息流、没有让你焦虑的社交比较——'
                      '只是一个安静陪伴你的小工具。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _features(palette, context),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    title: tr('离线优先'),
                    body: tr(
                      '全程无需联网，无账号体系。'
                      '所有数据都在本机，打开即用，断网也能完整使用。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    title: tr('免责声明'),
                    body: tr(
                      '知序 提供的预测基于你自己的记录做简单推算，'
                      '仅供参考，不构成医疗建议。如有健康疑虑，'
                      '请咨询专业医生。',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      tr('知序 经期日记 · 版本 1.0.1\n无账号 · 无联网 · 数据不上传'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textTertiary,
                        height: 1.6,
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
  }

  Widget _buildHeader(BuildContext context, ColorPalette palette) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.bgCard,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.arrow_back, color: palette.textPrimary),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('关于 知序'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tr('温柔陪伴你的周期小工具'),
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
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
          colors: [
            Color(0xFFF58CA5),
            AppColors.rosePrimary,
            AppColors.roseDeep,
          ],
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
          Text(
            tr('知序 经期日记'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr('记录、预测、陪伴，都在这一处'),
            style: const TextStyle(fontSize: 13, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required ColorPalette palette,
    required String title,
    required String body,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _features(ColorPalette palette, BuildContext context) {
    final items = [
      _Feature(
        tr('记录'),
        Icons.edit_outlined,
        AppColors.rosePrimary,
        AppColors.softBackground(context, AppColors.roseSoft),
      ),
      _Feature(
        tr('预测'),
        Icons.auto_graph_outlined,
        AppColors.periwinkle,
        AppColors.softBackground(context, AppColors.periwinkleSoft),
      ),
      _Feature(
        tr('日历'),
        Icons.calendar_month_outlined,
        AppColors.lavender,
        AppColors.softBackground(context, const Color(0xFFF5F1F8)),
      ),
      _Feature(
        tr('提醒'),
        Icons.notifications_outlined,
        AppColors.amber,
        AppColors.softBackground(context, const Color(0xFFFFF7EF)),
      ),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('核心功能'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: items
                .map(
                  (e) => Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: e.bg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(e.icon, color: e.color, size: 22),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          e.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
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
