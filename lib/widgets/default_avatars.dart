import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// 内置头像元数据（纯代码绘制，不引入任何图片资源）。
class DefaultAvatarSpec {
  /// 稳定键（写入 `CycleSettings.avatarId`）。
  final String key;

  /// 中文名。
  final String label;

  /// 渐变起色。
  final Color from;

  /// 渐变止色。
  final Color to;

  /// 中心图标（Material 内置，不新增资源）。
  final IconData icon;

  const DefaultAvatarSpec({
    required this.key,
    required this.label,
    required this.from,
    required this.to,
    required this.icon,
  });
}

/// 内置头像目录。
///
/// 未选择（`avatarId == null`）或 key 非法时，一律回落第 0 个（晨曦），
/// **永不显示通用人形图标**。
class AvatarCatalog {
  AvatarCatalog._();

  /// 8 个内置头像（顺序即选择页展示顺序）。
  static const List<DefaultAvatarSpec> avatars = <DefaultAvatarSpec>[
    DefaultAvatarSpec(
      key: 'dawn',
      label: '晨曦',
      from: Color(0xFFFFD9C0),
      to: Color(0xFFF49BB0),
      icon: Icons.wb_twilight_rounded,
    ),
    DefaultAvatarSpec(
      key: 'mint',
      label: '薄荷',
      from: Color(0xFFC8F0DE),
      to: Color(0xFF6FBF9B),
      icon: Icons.eco_rounded,
    ),
    DefaultAvatarSpec(
      key: 'pearl',
      label: '珍珠',
      from: Color(0xFFF2F2F7),
      to: Color(0xFFC3C7D6),
      icon: Icons.circle_rounded,
    ),
    DefaultAvatarSpec(
      key: 'sky',
      label: '晴空',
      from: Color(0xFFCFE6FF),
      to: Color(0xFF7FB0E8),
      icon: Icons.cloud_rounded,
    ),
    DefaultAvatarSpec(
      key: 'lilac',
      label: '丁香',
      from: Color(0xFFE7DAFB),
      to: Color(0xFFA98BE0),
      icon: Icons.local_florist_rounded,
    ),
    DefaultAvatarSpec(
      key: 'sand',
      label: '暖沙',
      from: Color(0xFFFBE6C8),
      to: Color(0xFFD9A566),
      icon: Icons.wb_sunny_rounded,
    ),
    DefaultAvatarSpec(
      key: 'coral',
      label: '珊瑚',
      from: Color(0xFFFFD2CC),
      to: Color(0xFFE8776B),
      icon: Icons.favorite_rounded,
    ),
    DefaultAvatarSpec(
      key: 'forest',
      label: '松林',
      from: Color(0xFFCFE4CC),
      to: Color(0xFF5E8C63),
      icon: Icons.park_rounded,
    ),
  ];

  /// 默认头像（索引 0「晨曦」）。
  static DefaultAvatarSpec get defaultAvatar => avatars.first;

  /// 按 key 解析头像；null 或未知 key 一律回落第 0 个。
  static DefaultAvatarSpec resolve(String? key) => avatars.firstWhere(
    (a) => a.key == key,
    orElse: () => avatars.first,
  );
}

/// 头像绘制组件：圆形渐变 + 可选强调色选中环 + 可选对勾徽标。
///
/// 资料卡与选择页**共用**本组件，保证同一 key 在两处渲染完全一致。
/// 渐变两端明度差 ≥ 18%，保证 8 个头像之间可区分。
class DefaultAvatarView extends StatelessWidget {
  /// 头像元数据。
  final DefaultAvatarSpec spec;

  /// 头像直径。
  final double size;

  /// 是否处于选中态（显示强调色描边环）。
  final bool selected;

  /// 是否显示对勾徽标（通常与 [selected] 同步）。
  final bool showBadge;

  const DefaultAvatarView({
    super.key,
    required this.spec,
    this.size = AppHitArea.avatarTap,
    this.selected = false,
    this.showBadge = true,
  });

  /// 中心图标尺寸 = 直径 × 0.42。
  double get _iconSize => size * 0.42;

  /// 珍珠（浅色渐变）用深墨色图标，其余用白色，保证 ≥3:1。
  Color get _iconColor => spec.key == 'pearl'
      ? const Color(0xFF3A3A44)
      : Colors.white;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final badgeSize = AppIconSize.lg - 4;

    return Semantics(
      label: tr('头像: {name}', {'name': tr(spec.label)}),
      selected: selected,
      image: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              // 圆形元素必须用 BoxShape.circle，不得用 borderRadius 近似。
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[spec.from, spec.to],
              ),
            ),
            child: Icon(spec.icon, size: _iconSize, color: _iconColor),
          ),
          if (selected)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: palette.rosePrimary, width: 3),
              ),
            ),
          if (selected && showBadge)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.rosePrimary,
                ),
                child: Icon(
                  Icons.check,
                  size: badgeSize * 0.62,
                  color: palette.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
