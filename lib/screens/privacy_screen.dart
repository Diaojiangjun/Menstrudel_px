import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';

/// 隐私说明页：明确告知用户数据完全本地化、不上传。
///
/// 页面无 AppBar，因此用 [AnnotatedRegion] 声明状态栏样式：深色主题用浅色图标，
/// 浅色主题用深色图标（真机曾出现白字压在浅色页面上，对比度 4.40:1）。
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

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
                  _section(
                    palette: palette,
                    icon: Icons.lock_outline,
                    color: AppColors.rosePrimary,
                    bg: AppColors.softBackground(context, AppColors.roseSoft),
                    title: tr('数据只留在这台手机上'),
                    body: tr(
                      '你的所有记录都保存在本机私有存储空间（应用沙盒目录），'
                      '我们使用本地数据库 Hive 进行存储，不会创建任何账号，'
                      '也不会向任何服务器上传、备份或同步你的数据。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.cloud_off_outlined,
                    color: AppColors.periwinkle,
                    bg: AppColors.softBackground(
                      context,
                      AppColors.periwinkleSoft,
                    ),
                    title: tr('我们看不到，也不收集'),
                    body: tr(
                      '没有联网请求、没有埋点、没有广告 SDK。'
                      '知序 不收集你的姓名、设备信息或任何使用行为，'
                      '开发者无法获取你的任何经期数据。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.pin_outlined,
                    color: AppColors.lavender,
                    bg: AppColors.softBackground(
                      context,
                      const Color(0xFFF5F1F8),
                    ),
                    title: tr('数字密码'),
                    body: tr(
                      '解锁知序 的数字密码仅保存在本机，'
                      '不会上传到任何服务器，也不会离开这台设备。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.notifications_outlined,
                    color: AppColors.amber,
                    bg: AppColors.softBackground(
                      context,
                      const Color(0xFFFFF7EF),
                    ),
                    title: tr('本地通知'),
                    body: tr(
                      '经期与易孕期提醒由系统本地调度，'
                      '无需联网即可在指定时间弹出，不会将你的周期信息发送给任何第三方。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.auto_awesome_outlined,
                    color: AppColors.rosePrimary,
                    bg: AppColors.softBackground(context, AppColors.roseSoft),
                    title: tr('AI 联网：可撤销授权，默认关闭'),
                    body: tr(
                      'AI 顾问默认完全在本地运行，不发起任何网络请求。'
                      '只有你主动开启联网授权、并自带 API Key（BYOK）后，才可能联网获取更个性化的解读。'
                      '每次联网发送前都会展示脱敏数据预览，需你二次确认才会发送；'
                      '发送内容仅含聚合统计，不含具体日期、备注、精确体重、自定义标签原文或任何身份信息。'
                      'API Key 仅保存在系统安全存储，不进入备份、CSV、PDF 或日志，'
                      '你可在「设置 → AI 顾问与联网授权」中随时一键撤销。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.backup_outlined,
                    color: AppColors.sage,
                    bg: AppColors.softBackground(
                      context,
                      const Color(0xFFEFF7F2),
                    ),
                    title: tr('备份与导出由你掌控'),
                    body: tr(
                      '导出 / 备份功能会将数据生成为 CSV 文件保存在本机存储中，'
                      '是否导出、导出到哪里、是否分享，完全由你决定。'
                      '请妥善管理这些文件，避免被他人读取。',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    palette: palette,
                    icon: Icons.delete_outline,
                    color: palette.textSecondary,
                    bg: palette.bgCard,
                    title: tr('如何彻底删除'),
                    body: tr(
                      '想清空所有记录时，可在“设置 - 本地备份与恢复”中管理，'
                      '或直接卸载应用——所有本地数据会随应用一同被清除，没有云端残留。',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      tr('最后更新：2026 年 8 月'),
                      style: TextStyle(
                        fontSize: 11,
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
              tr('隐私说明'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tr('你的数据，只属于你'),
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _section({
    required ColorPalette palette,
    required IconData icon,
    required Color color,
    required Color bg,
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
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
}
