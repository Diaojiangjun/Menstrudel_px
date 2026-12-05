import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';
import '../data/myth_data.dart';

/// 去谣详情页。
///
/// 中性色一律走 [AppColors.of]，深色模式下标题/正文不再与背景同色（真机曾出现
/// 「浅底浅字」对比度 1.05:1）。语义色（rose/amber/sage/lavender）保持不变。
class MythDetailScreen extends StatelessWidget {
  final Myth myth;

  const MythDetailScreen({super.key, required this.myth});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Scaffold(
      backgroundColor: palette.bgPage,
      appBar: AppBar(
        title: Text(tr('去谣详情')),
        backgroundColor: palette.bgPage,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: CycleService.instance,
          builder: (context, _) {
            final fav = CycleService.instance.isFavoriteMyth(myth.id);
            final feedback = CycleService.instance.mythFeedbackFor(myth.id);
            return ContentFrame(
              child: SingleChildScrollView(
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
                        tr(myth.category),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tr('误区'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(myth.myth),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: palette.textTertiary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _block(
                      palette: palette,
                      icon: Icons.check_circle_rounded,
                      iconColor: AppColors.sage,
                      title: tr('真相'),
                      body: tr(myth.truth),
                    ),
                    const SizedBox(height: 16),
                    _block(
                      palette: palette,
                      icon: Icons.psychology_rounded,
                      iconColor: AppColors.lavender,
                      title: tr('为什么'),
                      body: tr(myth.reason),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      tr('来源'),
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(myth.source),
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('这条对你有帮助吗？'),
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        _feedbackChip(
                          palette,
                          1,
                          Icons.thumb_up_outlined,
                          tr('有用'),
                          feedback,
                        ),
                        const SizedBox(width: 8),
                        _feedbackChip(
                          palette,
                          -1,
                          Icons.thumb_down_outlined,
                          tr('没用'),
                          feedback,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            CycleService.instance.toggleFavoriteMyth(myth.id),
                        icon: Icon(
                          fav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: fav ? AppColors.rosePrimary : null,
                        ),
                        label: Text(fav ? tr('已收藏') : tr('收藏这条')),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('科普内容仅供了解，不构成医疗建议；如有不适请就医。'),
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _feedbackChip(
    ColorPalette palette,
    int value,
    IconData icon,
    String label,
    int current,
  ) {
    final active = current == value;
    return GestureDetector(
      onTap: () =>
          CycleService.instance.setMythFeedback(myth.id, active ? 0 : value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.rosePrimary.withValues(alpha: 0.12)
              : palette.bgMuted,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: active ? AppColors.rosePrimary : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? AppColors.rosePrimary : palette.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: active ? AppColors.rosePrimary : palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block({
    required ColorPalette palette,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderSubtle),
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
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 14,
              color: palette.textPrimary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
