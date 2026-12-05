import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// 设置页统一卡片容器。
///
/// **统一几何**（解决 R3「三种容器形态 → 标题左边缘错位 50dp」）：
/// `横向内边距 18 + 36×36 图标底块 + 16 间距` → 所有卡片标题左边缘
/// **统一为 x = 70**（像素级一致，误差 0）。
class SettingsCard extends StatelessWidget {
  /// 36×36 图标底块（可选）。
  final Widget? leading;

  /// 卡片标题（t-h3 15 / w600）。
  final String title;

  /// 副标题（t-caption 12 / textSecondary，可选）。
  final String? subtitle;

  /// 右侧 trailing（可选）。
  final Widget? trailing;

  /// 卡片内容区（可选）。
  final List<Widget> children;

  /// 整卡点击回调（可选）。
  final VoidCallback? onTap;

  const SettingsCard({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.children = const <Widget>[],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    final header = Row(
      children: <Widget>[
        if (leading != null) ...<Widget>[
          leading!,
          const SizedBox(width: AppSpacing.leadGap),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontSize: AppTypography.h3,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.titleGap),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: AppTypography.caption,
                    color: palette.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );

    Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPad,
        vertical: AppSpacing.sp12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          header,
          if (children.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            ...children,
          ],
        ],
      ),
    );

    return Material(
      color: palette.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              child: content,
            ),
    );
  }
}

/// 设置条目组（多行条目共用同一套 header 几何）。
class SettingsTileList extends StatelessWidget {
  /// 条目列表。
  final List<SettingsTile> tiles;

  const SettingsTileList({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    return Material(
      color: palette.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (var i = 0; i < tiles.length; i++) ...<Widget>[
            _SettingsTileRow(tile: tiles[i]),
            if (i < tiles.length - 1)
              // 分隔线缩进对齐标题左边缘（18 + 36 + 16 = 70）。
              Divider(
                indent: AppSpacing.cardPad + 36 + AppSpacing.leadGap,
                height: AppDivider.thickness,
                color: palette.borderSubtle,
              ),
          ],
        ],
      ),
    );
  }
}

/// 设置条目。
class SettingsTile {
  /// 条目图标。
  final IconData icon;

  /// 图标前景色（语义色或强调色）。
  final Color iconColor;

  /// 图标底块背景色。
  final Color bgColor;

  /// 标题（t-h3 15 / w600）。
  final String title;

  /// 副标题（t-caption 12 / textSecondary）。
  final String subtitle;

  /// 右侧 trailing。
  final Widget trailing;

  /// 点击回调（可选）。
  final VoidCallback? onTap;

  const SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
}

/// 单行条目渲染：与 [SettingsCard] 共用同一套 header 几何。
class _SettingsTileRow extends StatelessWidget {
  final SettingsTile tile;

  const _SettingsTileRow({required this.tile});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    final row = Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tile.bgColor,
            borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
          ),
          child: Icon(tile.icon, color: tile.iconColor, size: AppIconSize.md),
        ),
        const SizedBox(width: AppSpacing.leadGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                tile.title,
                style: TextStyle(
                  fontSize: AppTypography.h3,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.titleGap),
              Text(
                tile.subtitle,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        tile.trailing,
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppHitArea.listTileMinHeight,
      ),
      child: InkWell(
        onTap: tile.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.cardPad,
            vertical: AppSpacing.sp4,
          ),
          child: row,
        ),
      ),
    );
  }
}
