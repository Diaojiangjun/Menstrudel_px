import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// 底部悬浮导航栏（与设计稿一致）。
///
/// **视觉**：整条导航坐在一块白色（深色为主题卡片色）**胶囊形**底板上，
/// 底板带 e3 柔和投影并悬浮在页面之上；选中项是铺满整格的强调色胶囊，
/// 图标（20dp）与文字（11dp）都落在胶囊内部、均为白色。
///
/// **交互**：视觉层可调，**交互层不可删**——每项热区 ≥ 56 高
/// （宽度 = 屏宽/5，360dp 屏下 = 72dp ≥ 56），保留 [Semantics]
/// （含 `selected`）与 [Tooltip]。
class BottomNav extends StatelessWidget {
  /// 当前选中项下标。
  final int currentIndex;

  /// 点击回调。
  final ValueChanged<int> onTap;

  const BottomNav({super.key, required this.currentIndex, required this.onTap});

  /// 5 个导航项（顺序即展示顺序）。
  static const _items = <_NavItem>[
    _NavItem('今日', Icons.home_rounded),
    _NavItem('日历', Icons.calendar_month_rounded),
    _NavItem('分析', Icons.bar_chart_rounded),
    _NavItem('关怀', Icons.spa_outlined),
    _NavItem('我的', Icons.person_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    // 系统「减少动态」时降级为瞬时切换。
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sp16,
          AppSpacing.sp4,
          AppSpacing.sp16,
          AppSpacing.sp8,
        ),
        // 悬浮底板：白色（深色为卡片色）胶囊 + 柔和投影，与设计稿一致。
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sp4,
            vertical: AppSpacing.sp4,
          ),
          decoration: BoxDecoration(
            color: palette.bgCard,
            borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
            boxShadow: AppShadow.of(context, AppShadowLevel.e3),
          ),
          child: Row(
            children: List<Widget>.generate(_items.length, (i) {
              final active = i == currentIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: tr(_items[i].label),
                  child: Tooltip(
                    message: tr(_items[i].label),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppHitArea.navItemHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sp2,
                          ),
                          // 选中态：铺满整格的强调色胶囊，图标与文字都在里面。
                          child: AnimatedContainer(
                            duration: duration,
                            decoration: BoxDecoration(
                              color: active
                                  ? palette.rosePrimary
                                  : Colors.transparent,
                              borderRadius: AppRadius.circular(
                                context,
                                AppRadiusToken.pill,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sp8,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(
                                  _items[i].icon,
                                  size: AppIconSize.lg,
                                  color: active
                                      ? palette.onPrimary
                                      : palette.textSecondary,
                                ),
                                const SizedBox(height: AppSpacing.sp4),
                                Text(
                                  tr(_items[i].label),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: AppTypography.micro,
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: active
                                        ? palette.onPrimary
                                        : palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// 导航项元数据。
class _NavItem {
  /// 展示文案（同时作为 Semantics 标签与 Tooltip 提示）。
  final String label;

  /// 图标。
  final IconData icon;

  const _NavItem(this.label, this.icon);
}
