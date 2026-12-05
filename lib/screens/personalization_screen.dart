import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../models/personalization.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/accent_theme.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/content_frame.dart';
import '../widgets/cycle_ring.dart';

/// 个性化页：强调色 / 字号 / 圆角阴影 / 首页模块 四项配置。
///
/// - 页面持有本地草稿 [_draft]，初值 = 持久化设置。
/// - 每次变更 → `setState`（预览即时重绘）→ `CycleService.updateAppearance`
///   （只落盘 + 只广播 → 全 App 即时生效，不重排通知）。
/// - 预览区用**嵌套 Theme**，只影响该子树，不污染全局。
class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});

  /// 设置页「个性化」入口的动态副标题摘要。
  static String summaryOf(CycleSettings settings) {
    final accent = tr(AccentTheme.optionOf(settings.accentTheme).label);
    final font = _fontLabel(settings.fontScale);
    final shape = _shapeLabel(settings.shapeStyle);
    return tr('强调色 {accent} · 字体 {font} · 圆角 {shape}', {
      'accent': accent,
      'font': font,
      'shape': shape,
    });
  }

  static String _fontLabel(String key) {
    switch (FontScale.parse(key)) {
      case FontScale.small:
        return tr('小');
      case FontScale.standard:
        return tr('标准');
      case FontScale.large:
        return tr('大');
    }
  }

  static String _shapeLabel(String key) {
    switch (ShapeStyle.parse(key)) {
      case ShapeStyle.sharp:
        return tr('方正');
      case ShapeStyle.standard:
        return tr('标准');
      case ShapeStyle.round:
        return tr('圆润');
    }
  }

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  /// 本地草稿（4 项偏好）。
  late CycleSettings _draft;

  @override
  void initState() {
    super.initState();
    _draft = StorageService().getSettings();
  }

  /// 持久化草稿并广播（全 App 即时生效）。
  ///
  /// **只写回本页关心的 4 个字段**（accentTheme / fontScale / shapeStyle /
  /// homeModules）：
  ///   - 本地草稿 [_draft] 先就地修改 → 预览区立即重绘；
  ///   - 落盘时用 `patchSettings` 从存储读**最新**值再局部修改，
  ///     避免用页面打开时的旧快照覆盖掉期间由其它入口写入的字段
  ///     （如 avatarId，见 QA 报告 D3）。
  Future<void> _persist(void Function(CycleSettings draft) mutate) async {
    mutate(_draft);
    await CycleService.instance.patchSettings((stored) {
      stored.accentTheme = _draft.accentTheme;
      stored.fontScale = _draft.fontScale;
      stored.shapeStyle = _draft.shapeStyle;
      stored.homeModules = _draft.homeModules;
    });
    if (mounted) setState(() {});
  }

  /// 恢复默认（Q9：单击即生效，不做二次确认）。
  Future<void> _restoreDefaults() async {
    await _persist((draft) {
      draft
        ..accentTheme = 'rose'
        ..fontScale = 'standard'
        ..shapeStyle = 'standard'
        ..homeModules = HomeModule.defaultMap();
    });
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('已恢复默认设置'))));
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    return Scaffold(
      backgroundColor: palette.bgPage,
      appBar: AppBar(
        backgroundColor: palette.bgPage,
        elevation: 0,
        title: Text(tr('个性化')),
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        top: false,
        child: ContentFrame(
          child: Column(
            children: <Widget>[
              // —— 实时预览区（固定 5 元素，无交互）——
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageH,
                  AppSpacing.pageTop,
                  AppSpacing.pageH,
                  0,
                ),
                child: _PreviewCard(draft: _draft),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // —— 配置卡片流 ——
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageH,
                    0,
                    AppSpacing.pageH,
                    AppSpacing.sp24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildAccentCard(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildFontScaleCard(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildShapeCard(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildHomeModulesCard(),
                      const SizedBox(height: AppSpacing.sp24),
                      Center(
                        child: TextButton(
                          onPressed: _restoreDefaults,
                          child: Text(
                            tr('恢复默认设置'),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: AppTypography.body,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 强调色卡：6 色板（2 行 × 3 列），选中带环 + 对勾。
  Widget _buildAccentCard() {
    final palette = AppColors.of(context);
    final options = AccentTheme.options;

    return _Card(
      title: tr('强调色'),
      subtitle: tr('影响导航选中圆、按钮、开关与图表高亮；周期阶段四色不变'),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppSpacing.sp12,
        crossAxisSpacing: AppSpacing.sp12,
        childAspectRatio: 1.15,
        children: options.map((option) {
          final selected = option.key == _draft.accentTheme;
          return Semantics(
            selected: selected,
            button: true,
            label: tr(option.label),
            child: InkWell(
              onTap: () => _persist((draft) => draft.accentTheme = option.key),
              borderRadius: BorderRadius.circular(
                AppRadius.of(context, AppRadiusToken.md),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: option.primary,
                          border: selected
                              ? Border.all(color: palette.rosePrimary, width: 3)
                              : null,
                        ),
                        child: selected
                            ? Icon(
                                Icons.check,
                                size: 20,
                                color: option.onPrimary,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sp4),
                  Text(
                    tr(option.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppTypography.micro,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? palette.roseAccent
                          : palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 字号卡：小 / 标准 / 大 三选。
  Widget _buildFontScaleCard() {
    return _Card(
      title: tr('字体大小'),
      subtitle: tr('最终系数 = max(所选档位, 系统字号缩放)'),
      child: SegmentedButton<String>(
        segments: <ButtonSegment<String>>[
          ButtonSegment<String>(value: 'small', label: Text(tr('小'))),
          ButtonSegment<String>(value: 'standard', label: Text(tr('标准'))),
          ButtonSegment<String>(value: 'large', label: Text(tr('大'))),
        ],
        selected: <String>{_draft.fontScale},
        onSelectionChanged: (selection) =>
            _persist((draft) => draft.fontScale = selection.first),
      ),
    );
  }

  /// 形状卡：方正 / 标准 / 圆润 三选。
  Widget _buildShapeCard() {
    return _Card(
      title: tr('圆角与阴影'),
      subtitle: tr('影响卡片圆角与阴影强度；图表与圆形元素不缩放'),
      child: SegmentedButton<String>(
        segments: <ButtonSegment<String>>[
          ButtonSegment<String>(value: 'sharp', label: Text(tr('方正'))),
          ButtonSegment<String>(value: 'standard', label: Text(tr('标准'))),
          ButtonSegment<String>(value: 'round', label: Text(tr('圆润'))),
        ],
        selected: <String>{_draft.shapeStyle},
        onSelectionChanged: (selection) =>
            _persist((draft) => draft.shapeStyle = selection.first),
      ),
    );
  }

  /// 首页模块卡：5 个 Switch（周期卡开关置灰 + 「始终显示」）。
  Widget _buildHomeModulesCard() {
    final palette = AppColors.of(context);
    final modules = HomeModule.normalized(_draft.homeModules);

    return _Card(
      title: tr('首页模块'),
      subtitle: tr('仅影响首页显示；周期卡片始终保留'),
      child: Column(
        children: HomeModule.values.map((module) {
          final enabled = modules[module.key] ?? true;
          return SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: enabled,
            onChanged: module.closable
                ? (value) {
                    final next = HomeModule.normalized(modules);
                    next[module.key] = value;
                    _persist((draft) => draft.homeModules = next);
                  }
                : null,
            title: Text(
              tr(module.label),
              style: TextStyle(
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w500,
                color: module.closable
                    ? palette.textPrimary
                    : palette.textTertiary,
              ),
            ),
            subtitle: Text(
              module.closable ? tr('可关闭') : tr('核心模块，始终显示'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textTertiary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 实时预览卡：固定 5 个元素（周期环 + 图例 / 主按钮 / 次按钮 / 开关 / 滑块 + 正文）。
class _PreviewCard extends StatelessWidget {
  final CycleSettings draft;

  const _PreviewCard({required this.draft});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final previewTheme = AppTheme.build(brightness, draft);
    final previewFactor = FontScale.resolveFactor(draft.fontScale);

    return Theme(
      key: const ValueKey<String>('personalization-preview-theme'),
      data: previewTheme,
      child: MediaQuery(
        key: const ValueKey<String>('personalization-preview-mediaquery'),
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(previewFactor)),
        child: Material(
          color: previewTheme.colorScheme.surface,
          borderRadius: BorderRadius.circular(
            AppRadius.raw(
              AppRadiusToken.xl,
              ShapeStyle.parse(draft.shapeStyle),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  tr('预览'),
                  style: TextStyle(
                    fontSize: AppTypography.h3,
                    fontWeight: FontWeight.w600,
                    color: previewTheme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sp12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const CycleRing(cycleDay: 12, cycleLength: 28),
                    const SizedBox(width: AppSpacing.sp12),
                    Expanded(child: _buildLegend(context, previewTheme)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sp12),
                Text(
                  tr('这是一行正文，用于预览字号档位的实际效果。'),
                  style: TextStyle(
                    fontSize: AppTypography.body,
                    color: previewTheme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sp12),
                Row(
                  children: <Widget>[
                    // 注意：主题的 FilledButton minimumSize 宽度为无限（整宽按钮），
                    // 同行排布时必须用 Expanded 给出确定宽度，否则布局报错。
                    Expanded(
                      child: FilledButton(
                        onPressed: () {},
                        child: Text(tr('主按钮')),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sp8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {},
                        child: Text(tr('次按钮')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sp8),
                Row(
                  children: <Widget>[
                    Switch(value: true, onChanged: (_) {}),
                    const SizedBox(width: AppSpacing.sp8),
                    Expanded(child: Slider(value: 0.4, onChanged: (_) {})),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 阶段四色图例（语义色恒定，不随强调色变化）。
  Widget _buildLegend(BuildContext context, ThemeData theme) {
    const items = <(String, Color)>[
      ('经期', Color(0xFFE15F86)),
      ('卵泡期', Color(0xFF9DB4E8)),
      ('易孕·排卵', Color(0xFFF5B360)),
      ('黄体期', Color(0xFFB896DE)),
    ];
    return Wrap(
      spacing: AppSpacing.sp8,
      runSpacing: AppSpacing.sp4,
      children: items.map((e) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: e.$2,
                borderRadius: AppRadius.circular(context, AppRadiusToken.xs),
              ),
            ),
            const SizedBox(width: AppSpacing.sp4),
            // 窄屏 / 大字号下允许换行收敛，避免 RenderFlex 溢出。
            Flexible(
              child: Text(
                tr(e.$1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}

/// 个性化页的卡片容器。
class _Card extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Card({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Material(
      color: palette.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPad),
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
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: AppSpacing.titleGap),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: palette.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sp12),
            child,
          ],
        ),
      ),
    );
  }
}
