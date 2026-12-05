import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../widgets/content_frame.dart';
import '../data/myth_data.dart';
import 'myth_detail_screen.dart';

class MythListScreen extends StatefulWidget {
  const MythListScreen({super.key});

  @override
  State<MythListScreen> createState() => _MythListScreenState();
}

class _MythListScreenState extends State<MythListScreen> {
  bool _favOnly = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).bgPage,
      appBar: AppBar(
        title: Text(tr('月经去谣')),
        backgroundColor: AppColors.of(context).bgPage,
        foregroundColor: AppColors.of(context).textPrimary,
        elevation: 0,
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        child: ContentFrame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                child: Row(
                  children: [
                    Text(
                      tr('{n} 条常见误区', {'n': myths.length}),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => setState(() => _favOnly = !_favOnly),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _favOnly
                              ? AppColors.rosePrimary
                              : AppColors.of(context).bgCard,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColors.of(context).borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color: _favOnly
                                  ? Colors.white
                                  : AppColors.of(context).textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr('只看收藏'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: _favOnly
                                    ? Colors.white
                                    : AppColors.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: CycleService.instance,
                  builder: (context, _) {
                    final favIds =
                        CycleService.instance.favoriteMythIds; // 通过 settings
                    final list = _favOnly
                        ? myths.where((m) => favIds.contains(m.id)).toList()
                        : myths;
                    if (list.isEmpty) {
                      return Center(
                        child: Text(
                          tr('还没有收藏，去详情页点亮 ❤️'),
                          style: TextStyle(
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final m = list[i];
                        final fav = CycleService.instance.isFavoriteMyth(m.id);
                        return GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MythDetailScreen(myth: m),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.of(context).bgCard,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.of(context).borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.amber.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                        ),
                                        child: Text(
                                          tr(m.category),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.orange.shade700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        tr(m.myth),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.of(
                                            context,
                                          ).textPrimary,
                                          decoration:
                                              TextDecoration.lineThrough,
                                          decorationColor: AppColors.of(
                                            context,
                                          ).textTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  fav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: fav
                                      ? AppColors.rosePrimary
                                      : AppColors.of(context).textTertiary,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
