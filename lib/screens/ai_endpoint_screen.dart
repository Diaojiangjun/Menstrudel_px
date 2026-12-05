import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/content_frame.dart';

/// AI 接口配置页（联网开关 / API Key / BaseURL / 模型 ID / 撤销授权）。
///
/// **本页不发起任何网络请求**：所有操作只写本地存储。
/// 撤销授权是本轮**唯一**入口（Q6 收敛）。
class AiEndpointScreen extends StatefulWidget {
  const AiEndpointScreen({super.key});

  @override
  State<AiEndpointScreen> createState() => _AiEndpointScreenState();
}

class _AiEndpointScreenState extends State<AiEndpointScreen> {
  /// API Key 输入框（obscure，保存后清空，永不回显明文）。
  final TextEditingController _keyController = TextEditingController();

  /// BaseURL 输入框。
  final TextEditingController _baseUrlController = TextEditingController();

  /// 模型 ID 输入框。
  final TextEditingController _modelController = TextEditingController();

  /// Key 输入框是否隐藏明文。
  bool _keyObscured = true;

  /// 是否已保存过 Key（只读布尔，不暴露明文）。
  bool _hasKey = false;

  /// 联网开关的当前状态。
  bool _cloudEnabled = false;

  /// 初始化时读取当前配置。
  @override
  void initState() {
    super.initState();
    _readState();
    // 本页可能先于设置页被打开，因此自己也触发一次 init()，
    // 保证「读取中…」不会一直停在这一态（QA 报告 D2）。
    AIService.instance.init();
    // 订阅 AIService：冷启动时 init() 异步完成，完成后本页自动刷新状态，
    // 不再出现「本页已配置 / 设置页未配置」的矛盾（QA 报告 D2）。
    AIService.instance.addListener(_onAiServiceChanged);
    final settings = StorageService().getSettings();
    _baseUrlController.text = settings.aiBaseUrl;
    _modelController.text = settings.aiModel;
  }

  @override
  void dispose() {
    AIService.instance.removeListener(_onAiServiceChanged);
    _keyController.dispose();
    _baseUrlController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  /// AIService 状态变化（初始化完成 / 开关 / Key / 端点变更）后同步本页。
  void _onAiServiceChanged() {
    if (!mounted) return;
    setState(_readState);
  }

  /// 读取授权状态（Key 是否存在 + 联网开关）。
  void _readState() {
    _hasKey = AIService.instance.hasApiKey;
    _cloudEnabled = AIService.instance.cloudEnabled;
  }

  /// 状态区三态文案。
  ///
  /// 统一取 [AIService.statusText]，与设置页共用同一份数据源（QA 报告 D2）。
  String get _statusText => AIService.instance.statusText;

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  /// 校验①：开启动联网前必须已有 Key，否则拒绝并回弹开关。
  Future<void> _toggleCloud(bool value) async {
    if (value && !AIService.instance.hasApiKey) {
      _showMessage(tr('请先填写 API Key（仅保存在系统安全存储）'));
      // 开关回弹：重新读状态并重建。
      if (mounted) setState(_readState);
      return;
    }
    await AIService.instance.setCloudEnabled(value);
    if (!mounted) return;
    setState(_readState);
  }

  /// 保存 API Key（只进安全存储，保存后清空输入框）。
  Future<void> _saveKey() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      _showMessage(tr('请输入 API Key'));
      return;
    }
    await AIService.instance.saveApiKey(key);
    _keyController.clear();
    if (!mounted) return;
    setState(_readState);
    _showMessage(tr('Key 已保存到系统安全存储（不在备份 / PDF / 日志中）'));
  }

  /// 保存端点：校验②BaseURL ③模型 ID，任一不合法都不写库、保留原值。
  Future<void> _saveEndpoint() async {
    final baseUrl = _baseUrlController.text.trim();
    final model = _modelController.text.trim();

    if (baseUrl.isEmpty ||
        !(baseUrl.startsWith('http://') || baseUrl.startsWith('https://'))) {
      _showMessage(tr('BaseURL 需以 http:// 或 https:// 开头'));
      return;
    }
    if (model.isEmpty) {
      _showMessage(tr('请填写模型 ID'));
      return;
    }

    await AIService.instance.updateEndpoint(baseUrl: baseUrl, model: model);

    // 回读比对：不一致说明写入失败，提示重试（保留输入内容）。
    final saved = StorageService().getSettings();
    if (saved.aiBaseUrl != baseUrl || saved.aiModel != model) {
      _showMessage(tr('保存失败，请重试'));
      return;
    }
    _showMessage(tr('端点已保存'));
  }

  /// 撤销授权：二次确认 → 删 Key + 关开关 + 清会话 + 释放 client。
  Future<void> _revoke() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('撤销联网授权')),
        content: Text(
          tr('将删除本机保存的 API Key 并关闭联网能力，AI 顾问将回退为完全本地解读。'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('确认撤销')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await AIService.instance.revokeAuthorization();
    _keyController.clear();
    if (!mounted) return;
    setState(_readState);
    _showMessage(tr('已撤销联网授权并删除 Key，恢复本地模式'));
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final showRevoke = _hasKey || _cloudEnabled;

    return Scaffold(
      backgroundColor: palette.bgPage,
      appBar: AppBar(
        backgroundColor: palette.bgPage,
        elevation: 0,
        title: Text(tr('AI 接口')),
        systemOverlayStyle: AppTheme.overlayStyleOf(context),
      ),
      body: SafeArea(
        top: false,
        child: ContentFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageH,
              AppSpacing.pageTop,
              AppSpacing.pageH,
              AppSpacing.sp24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // —— 状态区：联网开关 + 三态说明 ——
                _Section(
                  title: tr('联网增强'),
                  subtitle: _statusText,
                  trailing: Switch(
                    value: _cloudEnabled,
                    onChanged: _toggleCloud,
                  ),
                ),
                const SizedBox(height: AppSpacing.cardGap),
                // —— Key 区 ——
                _Section(
                  title: tr('API Key（BYOK）'),
                  subtitle: _hasKey ? tr('已保存，留空则不修改') : 'sk-…',
                  children: <Widget>[
                    TextField(
                      controller: _keyController,
                      obscureText: _keyObscured,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        hintText: _hasKey ? tr('已保存，留空则不修改') : 'sk-…',
                        suffixIcon: IconButton(
                          tooltip: _keyObscured ? tr('显示 Key') : tr('隐藏 Key'),
                          icon: Icon(
                            _keyObscured
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: AppIconSize.md,
                          ),
                          onPressed: () =>
                              setState(() => _keyObscured = !_keyObscured),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _saveKey,
                        icon: const Icon(
                          Icons.save_outlined,
                          size: AppIconSize.sm,
                        ),
                        label: Text(tr('保存 Key')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.cardGap),
                // —— 端点区 ——
                _Section(
                  title: tr('服务端点'),
                  subtitle: tr('OpenAI 兼容接口地址与模型 id'),
                  children: <Widget>[
                    TextField(
                      controller: _baseUrlController,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: tr('服务商 BaseURL'),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    TextField(
                      controller: _modelController,
                      decoration: InputDecoration(
                        labelText: tr('模型 ID'),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circular(
                            context,
                            AppRadiusToken.md,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: AppTypography.bodySm,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _saveEndpoint,
                        icon: const Icon(
                          Icons.save_outlined,
                          size: AppIconSize.sm,
                        ),
                        label: Text(tr('保存端点')),
                      ),
                    ),
                  ],
                ),
                // —— 危险区：撤销授权（唯一入口）——
                if (showRevoke) ...<Widget>[
                  const SizedBox(height: AppSpacing.sp24),
                  _Section(
                    title: tr('撤销授权'),
                    subtitle: tr('删除本机 Key 并关闭联网能力'),
                    children: <Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.roseAccent,
                            side: BorderSide(
                              color: palette.rosePrimary.withValues(alpha: 0.4),
                            ),
                          ),
                          onPressed: _revoke,
                          icon: const Icon(
                            Icons.no_accounts_outlined,
                            size: AppIconSize.sm,
                          ),
                          label: Text(tr('撤销联网授权并删除 Key')),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// AI 接口页的区块容器（与设置页卡片同构，保证左边缘统一）。
class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  const _Section({
    required this.title,
    this.subtitle,
    this.trailing,
    this.children = const <Widget>[],
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Material(
      color: palette.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.cardPad,
          vertical: AppSpacing.sp12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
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
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            if (children.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sp12),
              ...children,
            ],
          ],
        ),
      ),
    );
  }
}
