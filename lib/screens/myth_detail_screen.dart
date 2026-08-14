import 'package:flutter/material.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../data/myth_data.dart';

class MythDetailScreen extends StatelessWidget {
  final Myth myth;

  const MythDetailScreen({super.key, required this.myth});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        title: const Text('去谣详情'),
        backgroundColor: AppColors.bgPage,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: CycleService.instance,
          builder: (context, _) {
            final fav = CycleService.instance.isFavoriteMyth(myth.id);
            final feedback = CycleService.instance.mythFeedbackFor(myth.id);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                      myth.category,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '误区',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    myth.myth,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: AppColors.textTertiary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _block(
                    icon: Icons.check_circle_rounded,
                    iconColor: AppColors.sage,
                    title: '真相',
                    body: myth.truth,
                  ),
                  const SizedBox(height: 16),
                  _block(
                    icon: Icons.psychology_rounded,
                    iconColor: AppColors.lavender,
                    title: '为什么',
                    body: myth.reason,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    '来源',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    myth.source,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text(
                        '这条对你有帮助吗？',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      _feedbackChip(1, Icons.thumb_up_outlined, '有用', feedback),
                      const SizedBox(width: 8),
                      _feedbackChip(
                          -1, Icons.thumb_down_outlined, '没用', feedback),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () =>
                          CycleService.instance.toggleFavoriteMyth(myth.id),
                      icon: Icon(
                        fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: fav ? AppColors.rosePrimary : null,
                      ),
                      label: Text(fav ? '已收藏' : '收藏这条'),
                    ),
                  ),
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
            );
          },
        ),
      ),
    );
  }

  Widget _feedbackChip(
    int value,
    IconData icon,
    String label,
    int current,
  ) {
    final active = current == value;
    return GestureDetector(
      onTap: () => CycleService.instance
          .setMythFeedback(myth.id, active ? 0 : value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.rosePrimary.withValues(alpha: 0.12)
              : AppColors.bgMuted,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: active ? AppColors.rosePrimary : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color: active
                    ? AppColors.rosePrimary
                    : AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: active
                    ? AppColors.rosePrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
