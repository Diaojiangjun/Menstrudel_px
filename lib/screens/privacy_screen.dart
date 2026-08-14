import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 隐私说明页：明确告知用户数据完全本地化、不上传。
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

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
              _section(
                icon: Icons.lock_outline,
                color: AppColors.rosePrimary,
                bg: AppColors.roseSoft,
                title: '数据只留在这台手机上',
                body: '你的所有记录都保存在本机私有存储空间（应用沙盒目录），'
                    '我们使用本地数据库 Hive 进行存储，不会创建任何账号，'
                    '也不会向任何服务器上传、备份或同步你的数据。',
              ),
              const SizedBox(height: 14),
              _section(
                icon: Icons.cloud_off_outlined,
                color: AppColors.periwinkle,
                bg: AppColors.periwinkleSoft,
                title: '我们看不到，也不收集',
                body: '没有联网请求、没有埋点、没有广告 SDK。'
                    '知序 不收集你的姓名、设备信息或任何使用行为，'
                    '开发者无法获取你的任何经期数据。',
              ),
              const SizedBox(height: 14),
              _section(
                icon: Icons.fingerprint,
                color: AppColors.lavender,
                bg: const Color(0xFFF5F1F8),
                title: '生物识别与密码',
                body: '指纹 / 面容锁由系统自带的 local_auth 提供，'
                    '你的生物特征模板不会离开设备，知序 仅收到“验证通过 / 失败”的结果。'
                    '数字密码也仅保存在本机。',
              ),
              const SizedBox(height: 14),
              _section(
                icon: Icons.notifications_outlined,
                color: AppColors.amber,
                bg: const Color(0xFFFFF7EF),
                title: '本地通知',
                body: '经期与易孕期提醒由系统本地调度，'
                    '无需联网即可在指定时间弹出，不会将你的周期信息发送给任何第三方。',
              ),
              const SizedBox(height: 14),
              _section(
                icon: Icons.backup_outlined,
                color: AppColors.sage,
                bg: const Color(0xFFEFF7F2),
                title: '备份与导出由你掌控',
                body: '导出 / 备份功能会将数据生成为 CSV 文件保存在本机存储中，'
                    '是否导出、导出到哪里、是否分享，完全由你决定。'
                    '请妥善管理这些文件，避免被他人读取。',
              ),
              const SizedBox(height: 14),
              _section(
                icon: Icons.delete_outline,
                color: AppColors.textSecondary,
                bg: AppColors.bgCard,
                title: '如何彻底删除',
                body: '想清空所有记录时，可在“设置 - 本地备份与恢复”中管理，'
                    '或直接卸载应用——所有本地数据会随应用一同被清除，没有云端残留。',
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  '最后更新：2026 年 8 月',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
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
            Text('隐私说明',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
            SizedBox(height: 2),
            Text('你的数据，只属于你',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _section({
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
        color: AppColors.bgCard,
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
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
}
