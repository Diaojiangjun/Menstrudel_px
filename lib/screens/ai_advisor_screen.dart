import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/ai_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/ai_consent_sheet.dart';
import '../widgets/animations.dart';
import '../widgets/content_frame.dart';
import 'ai_analysis_screen.dart';
import 'ai_endpoint_screen.dart';

/// AI 顾问页：本地版默认可用，云端增强需用户主动授权 + 每次发送二次确认。
///
/// 退出页面时调用 [AIService.clearSession] 清空内存会话（不落盘）。
class AiAdvisorScreen extends StatefulWidget {
  const AiAdvisorScreen({super.key});

  @override
  State<AiAdvisorScreen> createState() => _AiAdvisorScreenState();
}

class _AiAdvisorScreenState extends State<AiAdvisorScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Bubble> _bubbles = <_Bubble>[];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    AIService.instance.init();
    _bubbles.add(
      _Bubble(
        isUser: false,
        text: tr(
          '你好，我是知序顾问。默认完全离线为你解读周期与症状；'
          '如需更个性化的解读，可在「我的 → AI 接口」中主动开启联网授权'
          '（自带 Key、发送前可预览）。',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    AIService.instance.clearSession();
    super.dispose();
  }

  bool get _cloudOn => AIService.instance.cloudEnabled;

  Future<void> _send() async {
    final question = _controller.text.trim();
    if (question.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _sending = true;
      _bubbles.add(_Bubble(isUser: true, text: question));
    });
    _scrollToBottom();

    final service = AIService.instance;
    try {
      // 第一步：confirmed:false —— 未授权直接本地；已授权仅产出脱敏预览。
      final first = await service.ask(question, confirmed: false);
      if (!mounted) return;
      AiResult result;
      if (first.isPreview && first.previewPayload != null) {
        final confirmed = await AiConsentSheet.show(
          context: context,
          payload: first.previewPayload!,
        );
        if (confirmed) {
          result = await service.ask(question, confirmed: true);
        } else {
          // 取消确认：回本地版，绝不发送。
          result = await service.answerLocally(question);
        }
      } else {
        result = first;
      }
      if (!mounted) return;
      setState(() {
        _bubbles.add(
          _Bubble(
            isUser: false,
            text: result.text,
            disclaimer: result.disclaimer,
            degradedReason: result.degradedReason,
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    } catch (_) {
      // 兜底：任何异常都降级为本地解读，绝不崩溃或空白。
      final fallback = await service.answerLocally(question);
      if (!mounted) return;
      setState(() {
        _bubbles.add(
          _Bubble(
            isUser: false,
            text: fallback.text,
            disclaimer: fallback.disclaimer,
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// 打开 AI 接口配置页（撤销授权入口的唯一所在）。
  Future<void> _openSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AiEndpointScreen()));
    if (!mounted) return;
    await AIService.instance.init();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(tr('AI 顾问')),
        actions: [
          IconButton(
            tooltip: tr('AI 智能分析'),
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AiAnalysisScreen())),
          ),
          IconButton(
            tooltip: tr('AI 接口配置'),
            icon: const Icon(Icons.tune_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: ContentFrame(
        child: Column(
          children: [
            _modeBanner(palette),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageH,
                  AppSpacing.sp12,
                  AppSpacing.pageH,
                  AppSpacing.sp12,
                ),
                itemCount: _bubbles.length,
                itemBuilder: (context, i) => AppAnimations.entrance(
                  index: i % 4,
                  child: _bubble(_bubbles[i]),
                ),
              ),
            ),
            _composer(palette),
          ],
        ),
      ),
    );
  }

  Widget _modeBanner(ColorPalette palette) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.pageH,
        AppSpacing.sp12,
        AppSpacing.pageH,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp12,
        vertical: AppSpacing.sp12,
      ),
      decoration: BoxDecoration(
        color: _cloudOn ? palette.roseSoft : Theme.of(context).cardColor,
        borderRadius: AppRadius.circular(context, AppRadiusToken.md),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            _cloudOn ? Icons.cloud_outlined : Icons.cloud_off_outlined,
            size: AppIconSize.sm,
            color: _cloudOn ? palette.rosePrimary : palette.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sp8),
          Expanded(
            child: Text(
              _cloudOn ? tr('已授权联网 · 每次发送前会预览并二次确认') : tr('本地模式 · 完全离线，零网络请求'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Bubble bubble) {
    final palette = AppColors.of(context);
    final isUser = bubble.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sp12),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sp16,
          vertical: AppSpacing.sp12,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser ? palette.rosePrimary : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser ? null : Border.all(color: palette.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bubble.text,
              style: TextStyle(
                fontSize: AppTypography.body,
                height: 1.55,
                color: isUser ? Colors.white : palette.textPrimary,
              ),
            ),
            if (bubble.degradedReason != null) ...[
              const SizedBox(height: AppSpacing.sp8),
              Text(
                tr('降级提示：{reason}', {'reason': bubble.degradedReason}),
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: isUser ? Colors.white70 : palette.textSecondary,
                ),
              ),
            ],
            if (bubble.disclaimer != null) ...[
              const SizedBox(height: AppSpacing.sp6),
              Text(
                bubble.disclaimer!,
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: isUser ? Colors.white70 : palette.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _composer(ColorPalette palette) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sp16,
          AppSpacing.sp12,
          AppSpacing.sp16,
          AppSpacing.sp12,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: palette.borderSubtle)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: tr('问问你的周期或症状…'),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.circular(
                      context,
                      AppRadiusToken.lg,
                    ),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                style: TextStyle(
                  fontSize: AppTypography.body,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sp12),
            _sending
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
          ],
        ),
      ),
    );
  }
}

class _Bubble {
  final bool isUser;
  final String text;
  final String? disclaimer;
  final String? degradedReason;

  _Bubble({
    required this.isUser,
    required this.text,
    this.disclaimer,
    this.degradedReason,
  });
}
