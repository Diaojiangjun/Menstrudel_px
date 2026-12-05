import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// AI 悬浮球（真正悬空）。
///
/// **视觉**：只有图标 + 柔和光晕，**没有** M3 默认的淡紫实心底块。
/// - FAB `backgroundColor` 透明、`elevation` 全 0 → 删除 M3 默认实心底与投影。
/// - `shape: CircleBorder()` → 真圆，而不是 M3 默认的 16dp 圆角矩形。
/// - 光晕用**球体外侧**的外扩 [BoxShadow] 绘制，球心像素保持完全透明
///   （满足「球体中心区域取色 = 页面背景色」的像素核查）。
/// - 不使用径向渐变填充球心（会破坏「中心取色 = 背景」的像素核查）。
///
/// **交互**：热区仍为 56×56（不缩水），保留 Tooltip 与 Semantics。
class AiGlowFab extends StatelessWidget {
  /// 点击回调（进入 AI 顾问页）。
  final VoidCallback onPressed;

  const AiGlowFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: AppHitArea.fab,
      height: AppHitArea.fab,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: palette.accentGlow.withValues(alpha: dark ? 0.32 : 0.22),
            blurRadius: 20,
            offset: const Offset(0, 3),
            spreadRadius: 4,
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: tr('AI 顾问'),
        // 透明底 + 无投影 → 只剩图标与外扩光晕。
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: palette.rosePrimary,
        shape: const CircleBorder(),
        child: const Icon(Icons.auto_awesome_outlined, size: 22),
      ),
    );
  }
}
