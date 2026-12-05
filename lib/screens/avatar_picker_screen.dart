import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/content_frame.dart';
import '../widgets/default_avatars.dart';

/// 头像选择页。
///
/// 结构：88dp 大预览 + 3 列网格（8 项）+ 底部「完成」。
/// 选中即持久化（`CycleService.updateAppearance`），页面**不自动关闭**，
/// 便于连续挑选；资料卡通过 `ListenableBuilder` 即时刷新。
class AvatarPickerScreen extends StatefulWidget {
  const AvatarPickerScreen({super.key});

  @override
  State<AvatarPickerScreen> createState() => _AvatarPickerScreenState();
}

class _AvatarPickerScreenState extends State<AvatarPickerScreen> {
  /// 当前选中的头像 key（初值取自持久化设置）。
  late String _selectedKey;

  @override
  void initState() {
    super.initState();
    _selectedKey =
        StorageService().getSettings().avatarId ??
        AvatarCatalog.defaultAvatar.key;
  }

  /// 选中某个头像：立即落盘 + 广播（资料卡即时刷新）。
  ///
  /// **只写回 avatarId** 这一个字段：落盘前先从存储读最新值再局部修改，
  /// 避免整份快照覆盖掉期间由个性化页等其它入口写入的字段（见 QA 报告 D3）。
  Future<void> _select(DefaultAvatarSpec spec) async {
    setState(() => _selectedKey = spec.key);
    await CycleService.instance.patchSettings(
      (stored) => stored.avatarId = spec.key,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr('已选择「{name}」', {'name': tr(spec.label)}),
        ),
        persist: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final selected = AvatarCatalog.resolve(_selectedKey);

    return Scaffold(
      backgroundColor: palette.bgPage,
      appBar: AppBar(
        backgroundColor: palette.bgPage,
        elevation: 0,
        title: Text(tr('选择头像')),
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        top: false,
        child: ContentFrame(
          child: Column(
            children: <Widget>[
              // —— 顶部大预览 ——
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sp8),
                child: Column(
                  children: <Widget>[
                    DefaultAvatarView(spec: selected, size: 88),
                    const SizedBox(height: AppSpacing.sp12),
                    Text(
                      tr('当前头像：{name}', {'name': tr(selected.label)}),
                      style: TextStyle(
                        fontSize: AppTypography.body,
                        fontWeight: FontWeight.w500,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp4),
                    Text(
                      tr('内置头像，纯本地保存'),
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sp16),
              // —— 3 列网格 ——
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageH,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: AppSpacing.cardGap,
                    crossAxisSpacing: AppSpacing.cardGap,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: AvatarCatalog.avatars.length,
                  itemBuilder: (context, index) {
                    final spec = AvatarCatalog.avatars[index];
                    final isSelected = spec.key == _selectedKey;
                    return Semantics(
                      selected: isSelected,
                      button: true,
                      label: tr(spec.label),
                      child: InkWell(
                        onTap: () => _select(spec),
                        borderRadius: BorderRadius.circular(
                          AppRadius.of(context, AppRadiusToken.md),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            DefaultAvatarView(
                              spec: spec,
                              size: AppHitArea.avatarGridItem,
                              selected: isSelected,
                            ),
                            const SizedBox(height: AppSpacing.sp8),
                            Text(
                              tr(spec.label),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppTypography.micro,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? palette.roseAccent
                                    : palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              // —— 底部「完成」 ——
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageH,
                  AppSpacing.sp8,
                  AppSpacing.pageH,
                  AppSpacing.pageBottom,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: AppHitArea.primaryButtonMinHeight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(tr('完成')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
