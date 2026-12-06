import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/ai_analysis_report_service.dart';
import '../services/ai_service.dart';
import '../services/cycle_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/ai_analysis_engine.dart';
import '../utils/ai_cloud_analysis.dart';
import '../utils/ai_payload_builder.dart';
import '../widgets/ai_consent_sheet.dart';
import '../widgets/content_frame.dart';
import 'ai_endpoint_screen.dart';

/// AI 智能分析页。
///
/// 本地规则分析默认可用；联网增强开启后可生成云端深度分析。
/// 云端只发送脱敏聚合快照，且发送前必须经过授权预览二次确认。
class AiAnalysisScreen extends StatefulWidget {
  const AiAnalysisScreen({super.key});

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen> {
  bool _cloudLoading = false;

  /// 结构化解析结果；为空时回退展示原始文本 [_cloudRawText]。
  CloudAnalysis? _cloudAnalysis;
  String? _cloudRawText;
  String? _cloudDegraded;
  AiSource? _cloudSource;
  String? _cloudModel;
  DateTime? _cloudAt;

  final _followUpController = TextEditingController();
  final List<_FollowUpEntry> _followUps = <_FollowUpEntry>[];
  bool _followUpSending = false;
  bool _reportBusy = false;

  @override
  void initState() {
    super.initState();
    AIService.instance.init();
  }

  @override
  void dispose() {
    _followUpController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  /// 云端深度分析使用的固定问题（会随语言切换）。
  ///
  /// 明确要求只返回 JSON 且「只依据提供的数据」，避免模型臆造阶段细节；
  /// 解析失败时页面回退展示原始文本，不会丢内容。
  String get _analysisQuestion => tr(
    '请基于以下脱敏聚合数据，输出一个 JSON 对象，不要输出 JSON 之外的任何文字，也不要使用 Markdown 代码块围栏。JSON 结构为：{"summary":"一句话总体结论","sections":[{"title":"小标题","points":["要点"]}],"suggestions":["日常建议"],"attention":["需要关注的点"]}。要求：1）sections 覆盖周期规律与预测、症状/情绪/痛感解读；2）只依据提供的数据，不要臆造具体日期或数值；3）不给出诊断或用药建议；4）内容使用当前界面语言。',
  );

  /// 组装本地分析输入：全部为聚合值。
  AiAnalysisInput _buildInput(CycleService svc) {
    final cycle = svc.cycleStats;
    final period = svc.periodStats;
    final logs = svc.validLogs;
    final symptomLogs = logs.where((l) => l.symptoms.isNotEmpty).toList();
    final otherLogs = logs.where((l) => l.symptoms.isEmpty).toList();
    final highPainLogs = logs.where(_isHighPain).toList();
    final lowMoodLogs = logs.where(_hasLowMood).toList();
    return AiAnalysisInput(
      recordedDays: logs.length,
      cycleCount: cycle?.numberOfCycles ?? 0,
      averageCycleLength: cycle?.averageCycleLength ?? 0,
      shortestCycleLength: cycle?.shortestCycleLength ?? 0,
      longestCycleLength: cycle?.longestCycleLength ?? 0,
      averagePeriodLength: period?.averageLength ?? 0,
      daysUntilDue: svc.prediction?.daysUntilDue ?? 0,
      phase: svc.currentPhase,
      symptomDays: symptomLogs.length,
      symptoms: svc
          .symptomFrequencies()
          .map((e) => TagCount(label: e.$1, days: e.$2))
          .toList(),
      moods: svc
          .moodFrequencies()
          .map((e) => TagCount(label: e.$1, days: e.$2))
          .toList(),
      pain: svc
          .painFrequencies()
          .map((e) => TagCount(label: e.$1.label, days: e.$2))
          .toList(),
      phaseSymptoms: svc.symptomPhaseStats(),
      anomalies: svc.anomalies,
      averageSleepHours: _average(logs.map((l) => l.sleepHours)),
      averageBbt: _average(logs.map((l) => l.bbt)),
      cycleComparisons: svc.cycleComparisons(),
      sleepOnSymptomDays: _average(symptomLogs.map((l) => l.sleepHours)),
      sleepOnOtherDays: _average(otherLogs.map((l) => l.sleepHours)),
      lowMoodDays: lowMoodLogs.length,
      highPainDays: highPainLogs.length,
      highPainLowMoodDays: logs
          .where((l) => _isHighPain(l) && _hasLowMood(l))
          .length,
    );
  }

  /// 中重度痛感：中度 / 严重 / 剧烈。
  static bool _isHighPain(DailyLog log) =>
      log.painLevel == PainLevel.moderate ||
      log.painLevel == PainLevel.severe ||
      log.painLevel == PainLevel.unbearable;

  /// 低落 / 焦虑 / 易怒（内置情绪标签）。
  static bool _hasLowMood(DailyLog log) =>
      log.moods.any((m) => m == '低落' || m == '焦虑' || m == '易怒');

  static double? _average(Iterable<double?> raw) {
    final values = raw.whereType<double>().where((v) => v > 0).toList();
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  Future<void> _openAiSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AiEndpointScreen()));
    if (!mounted) return;
    await AIService.instance.init();
    if (mounted) setState(() {});
  }

  Future<void> _deepAnalyze() async {
    if (_cloudLoading) return;
    final service = AIService.instance;
    if (!service.cloudEnabled) {
      await _openAiSettings();
      return;
    }

    // 取消发送时恢复上一次的降级提示，避免旧结果失去说明。
    final previousDegraded = _cloudDegraded;
    setState(() {
      _cloudLoading = true;
      _cloudDegraded = null;
    });

    final question = _analysisQuestion;
    try {
      // 第一步：仅生成脱敏预览，绝不发起网络请求。
      final first = await service.ask(question, confirmed: false);
      if (!mounted) return;
      if (first.isPreview && first.previewPayload != null) {
        final confirmed = await AiConsentSheet.show(
          context: context,
          payload: first.previewPayload!,
        );
        if (!mounted) return;
        if (!confirmed) {
          setState(() {
            _cloudLoading = false;
            _cloudDegraded = previousDegraded;
          });
          _showMessage(tr('已取消发送，仅展示本地分析。'));
          return;
        }
        final result = await service.ask(
          question,
          confirmed: true,
          remember: false,
        );
        if (!mounted) return;
        _applyCloudResult(result);
        return;
      }
      // 兜底：授权状态在预览后发生变化时，直接展示本地结果。
      _applyCloudResult(
        AiResult(
          source: first.source,
          text: first.text,
          disclaimer: first.disclaimer,
          degradedReason: first.degradedReason ?? tr('联网授权已关闭，已使用本地解读'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cloudLoading = false;
        _cloudDegraded = tr('云端分析暂不可用，已保留本地分析。');
      });
    }
  }

  /// 落盘一次云端/降级结果：仅在云端成功时尝试结构化解析。
  void _applyCloudResult(AiResult result) {
    final isCloud = result.source == AiSource.cloud;
    setState(() {
      _cloudLoading = false;
      _cloudSource = result.source;
      _cloudDegraded = result.degradedReason;
      _cloudAt = DateTime.now();
      _cloudModel = isCloud ? AIService.instance.modelName : null;
      _cloudAnalysis = isCloud ? CloudAnalysis.tryParse(result.text) : null;
      _cloudRawText = isCloud && _cloudAnalysis != null ? null : result.text;
    });
  }

  /// 导出 / 分享使用的云端正文：优先结构化文本，其次原始文本。
  String? get _cloudReportText {
    final analysis = _cloudAnalysis;
    if (analysis != null) return analysis.toPlainText();
    return _cloudRawText;
  }

  Future<void> _exportReport(AiAnalysisReport report) async {
    if (_reportBusy) return;
    setState(() => _reportBusy = true);
    try {
      final path = await AiAnalysisReportService.saveToFile(
        report: report,
        cloudText: _cloudReportText,
      );
      _showMessage(tr('报告已保存：{path}', {'path': path}));
    } catch (e) {
      _showMessage(tr('报告生成失败：{error}', {'error': e}));
    } finally {
      if (mounted) setState(() => _reportBusy = false);
    }
  }

  Future<void> _shareReport(AiAnalysisReport report) async {
    if (_reportBusy) return;
    setState(() => _reportBusy = true);
    String? path;
    try {
      // 先落盘：即使系统没有可用分享目标，也能把路径给到用户。
      path = await AiAnalysisReportService.saveToFile(
        report: report,
        cloudText: _cloudReportText,
      );
      final bytes = await File(path).readAsBytes();
      await Printing.sharePdf(
        bytes: bytes,
        filename: path.split(Platform.pathSeparator).last,
      );
    } catch (e) {
      if (path != null) {
        _showMessage(tr('分享失败，报告已保存到：{path}', {'path': path}));
      } else {
        _showMessage(tr('报告生成失败：{error}', {'error': e}));
      }
    } finally {
      if (mounted) setState(() => _reportBusy = false);
    }
  }

  /// 多轮追问：沿用 AI 顾问的「预览 → 确认 → 发送」链路。
  Future<void> _askFollowUp() async {
    final question = _followUpController.text.trim();
    if (question.isEmpty || _followUpSending) return;
    _followUpController.clear();
    setState(() => _followUpSending = true);
    final service = AIService.instance;
    try {
      AiResult result;
      if (service.cloudEnabled) {
        final first = await service.ask(question, confirmed: false);
        if (!mounted) return;
        if (first.isPreview && first.previewPayload != null) {
          final confirmed = await AiConsentSheet.show(
            context: context,
            payload: first.previewPayload!,
          );
          if (!mounted) return;
          if (!confirmed) {
            setState(() => _followUpSending = false);
            _showMessage(tr('已取消发送，仅展示本地分析。'));
            return;
          }
          result = await service.ask(
            question,
            confirmed: true,
            remember: false,
          );
        } else {
          result = first;
        }
      } else {
        result = await service.answerLocally(question);
      }
      if (!mounted) return;
      setState(() {
        _followUps.add(_FollowUpEntry(question: question, result: result));
        _followUpSending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _followUpSending = false);
      _showMessage(tr('追问失败，请稍后重试。'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        CycleService.instance,
        AIService.instance,
      ]),
      builder: (context, _) {
        final report = AiAnalysisEngine.analyze(
          _buildInput(CycleService.instance),
        );
        return Scaffold(
          backgroundColor: palette.bgPage,
          appBar: AppBar(
            backgroundColor: palette.bgPage,
            elevation: 0,
            title: Text(tr('AI 智能分析')),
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
                    _summaryCard(report, palette),
                    const SizedBox(height: AppSpacing.cardGap),
                    for (final section in report.sections) ...<Widget>[
                      _sectionCard(section, palette),
                      const SizedBox(height: AppSpacing.cardGap),
                    ],
                    _cloudCard(palette),
                    const SizedBox(height: AppSpacing.cardGap),
                    _followUpCard(palette),
                    const SizedBox(height: AppSpacing.cardGap),
                    _privacyNote(palette),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _summaryCard(AiAnalysisReport report, ColorPalette palette) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final time = DateFormat.yMMMd(locale).add_Hm().format(report.generatedAt);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sp16),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sp8,
            runSpacing: AppSpacing.sp4,
            children: <Widget>[
              _badge(
                tr('本地分析'),
                Icons.auto_awesome_outlined,
                palette.rosePrimary,
                palette.roseSoft,
              ),
              _badge(
                tr('置信度 {level}', {'level': report.confidenceLabel}),
                Icons.verified_outlined,
                AppColors.periwinkle,
                AppColors.softBackground(context, const Color(0xFFF1F5FC)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp12),
          Text(
            report.summary,
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              height: 1.6,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp8),
          Text(
            tr('已生成 · {time}', {'time': time}),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: palette.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reportBusy || !report.hasEnoughData
                      ? null
                      : () => _exportReport(report),
                  icon: const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: AppIconSize.sm,
                  ),
                  label: Text(tr('导出报告')),
                ),
              ),
              const SizedBox(width: AppSpacing.sp8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reportBusy || !report.hasEnoughData
                      ? null
                      : () => _shareReport(report),
                  icon: const Icon(
                    Icons.ios_share_outlined,
                    size: AppIconSize.sm,
                  ),
                  label: Text(tr('分享报告')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(AiAnalysisSection section, ColorPalette palette) {
    final (fg, bg) = _levelColors(section.level, palette);
    final icon = _levelIcon(section.level);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sp16),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
                ),
                child: Icon(icon, size: AppIconSize.sm, color: fg),
              ),
              const SizedBox(width: AppSpacing.leadGap),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                    fontSize: AppTypography.h3,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp8),
          Text(
            section.body,
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              height: 1.65,
              color: palette.textPrimary,
            ),
          ),
          if (section.chips.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            Wrap(
              spacing: AppSpacing.sp8,
              runSpacing: AppSpacing.sp4,
              children: <Widget>[
                for (final chip in section.chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sp8,
                      vertical: AppSpacing.sp4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.bgMuted,
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.pill,
                      ),
                    ),
                    child: Text(
                      chip,
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cloudCard(ColorPalette palette) {
    final enabled = AIService.instance.cloudEnabled;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sp16),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                enabled ? Icons.cloud_outlined : Icons.cloud_off_outlined,
                size: AppIconSize.md,
                color: enabled ? palette.rosePrimary : palette.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sp8),
              Expanded(
                child: Text(
                  tr('云端深度分析'),
                  style: TextStyle(
                    fontSize: AppTypography.h3,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (_cloudSource == AiSource.cloud)
                _badge(
                  tr('云端生成'),
                  Icons.cloud_done_outlined,
                  palette.rosePrimary,
                  palette.roseSoft,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp8),
          Text(
            enabled
                ? tr('仅发送脱敏聚合数据，发送前会再次预览确认。')
                : tr('开启联网增强后可获得更个性化的自然语言解读。'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              height: 1.5,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp12),
          if (enabled)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _cloudLoading ? null : _deepAnalyze,
                icon: _cloudLoading
                    ? const SizedBox(
                        width: AppIconSize.sm,
                        height: AppIconSize.sm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _hasCloudResult ? Icons.refresh : Icons.auto_awesome,
                        size: AppIconSize.sm,
                      ),
                label: Text(
                  _cloudLoading
                      ? tr('分析中…')
                      : (_hasCloudResult ? tr('重新生成') : tr('生成深度分析')),
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openAiSettings,
                icon: const Icon(Icons.settings_outlined, size: AppIconSize.sm),
                label: Text(tr('去开启联网增强')),
              ),
            ),
          if (_cloudDegraded != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sp12),
              decoration: BoxDecoration(
                color: AppColors.softBackground(
                  context,
                  const Color(0xFFFFF7EF),
                ),
                borderRadius: AppRadius.circular(context, AppRadiusToken.md),
              ),
              child: Text(
                _cloudDegraded!,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
          if (_cloudAnalysis != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            _cloudResultHeader(palette),
            const SizedBox(height: AppSpacing.sp8),
            _structuredCloud(_cloudAnalysis!, palette),
            const SizedBox(height: AppSpacing.sp8),
            Text(
              tr('AI 生成，仅供参考；如有不适请咨询医生。'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textTertiary,
              ),
            ),
          ] else if (_cloudRawText != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            _cloudResultHeader(palette),
            const SizedBox(height: AppSpacing.sp4),
            SelectableText(
              _cloudRawText!,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                height: 1.65,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sp8),
            Text(
              tr('AI 生成，仅供参考；如有不适请咨询医生。'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textTertiary,
              ),
            ),
          ] else if (enabled && !_cloudLoading) ...<Widget>[
            const SizedBox(height: AppSpacing.sp8),
            Text(
              tr('暂未生成云端分析'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool get _hasCloudResult => _cloudAnalysis != null || _cloudRawText != null;

  /// 结果标题 + 模型 / 生成时间（仅云端成功时展示模型）。
  Widget _cloudResultHeader(ColorPalette palette) {
    final meta = _cloudMeta;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Text(
            tr('深度分析结果'),
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ),
        if (meta != null)
          Flexible(
            child: Text(
              meta,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: AppTypography.micro,
                color: palette.textTertiary,
              ),
            ),
          ),
      ],
    );
  }

  String? get _cloudMeta {
    if (_cloudSource != AiSource.cloud) return null;
    final time = _cloudAt == null ? '' : _formatTime(_cloudAt!);
    final model = _cloudModel ?? '';
    if (model.isEmpty && time.isEmpty) return null;
    if (model.isEmpty) return tr('生成于 {time}', {'time': time});
    return tr('模型 {model} · 生成于 {time}', {'model': model, 'time': time});
  }

  String _formatTime(DateTime time) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMd(locale).add_Hm().format(time);
  }

  Widget _structuredCloud(CloudAnalysis analysis, ColorPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (analysis.summary.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sp12),
            decoration: BoxDecoration(
              color: palette.roseSoft,
              borderRadius: AppRadius.circular(context, AppRadiusToken.md),
            ),
            child: Text(
              analysis.summary,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                height: 1.6,
                fontWeight: FontWeight.w500,
                color: palette.textPrimary,
              ),
            ),
          ),
        for (final section in analysis.sections) ...<Widget>[
          const SizedBox(height: AppSpacing.sp12),
          Text(
            section.title,
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              fontWeight: FontWeight.w600,
              color: palette.rosePrimary,
            ),
          ),
          for (final point in section.points)
            _cloudBullet(point, palette, palette.textTertiary),
        ],
        if (analysis.attention.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sp12),
          Text(
            tr('需要关注'),
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              fontWeight: FontWeight.w600,
              color: AppColors.amber,
            ),
          ),
          for (final item in analysis.attention)
            _cloudBullet(item, palette, AppColors.amber),
        ],
        if (analysis.suggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sp12),
          Text(
            tr('日常建议'),
            style: TextStyle(
              fontSize: AppTypography.bodySm,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          for (final item in analysis.suggestions)
            _cloudBullet(item, palette, palette.textTertiary),
        ],
      ],
    );
  }

  Widget _cloudBullet(String text, ColorPalette palette, Color dot) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sp6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: AppSpacing.sp8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                height: 1.6,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _followUpCard(ColorPalette palette) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sp16),
      decoration: BoxDecoration(
        color: palette.bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.forum_outlined,
                size: AppIconSize.md,
                color: palette.rosePrimary,
              ),
              const SizedBox(width: AppSpacing.sp8),
              Expanded(
                child: Text(
                  tr('继续追问'),
                  style: TextStyle(
                    fontSize: AppTypography.h3,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp4),
          Text(
            tr('基于当前记录继续问，回答仅供参考'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: palette.textSecondary,
            ),
          ),
          if (_followUps.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sp12),
            for (final entry in _followUps) _followUpBubble(entry, palette),
          ],
          const SizedBox(height: AppSpacing.sp12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _followUpController,
                  enabled: !_followUpSending,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _askFollowUp(),
                  decoration: InputDecoration(
                    hintText: tr('输入追问…'),
                    isDense: true,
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
              ),
              const SizedBox(width: AppSpacing.sp8),
              IconButton.filled(
                tooltip: tr('发送'),
                onPressed: _followUpSending ? null : _askFollowUp,
                icon: _followUpSending
                    ? const SizedBox(
                        width: AppIconSize.sm,
                        height: AppIconSize.sm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined, size: AppIconSize.md),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _followUpBubble(_FollowUpEntry entry, ColorPalette palette) {
    final result = entry.result;
    final isCloud = result.source == AiSource.cloud;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sp12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.8,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sp12,
                vertical: AppSpacing.sp8,
              ),
              decoration: BoxDecoration(
                color: palette.roseSoft,
                borderRadius: AppRadius.circular(context, AppRadiusToken.md),
              ),
              child: Text(
                entry.question,
                style: TextStyle(
                  fontSize: AppTypography.bodySm,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sp8),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sp12),
            decoration: BoxDecoration(
              color: palette.bgMuted,
              borderRadius: AppRadius.circular(context, AppRadiusToken.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _badge(
                  isCloud ? tr('云端回答') : tr('本地回答'),
                  isCloud
                      ? Icons.cloud_done_outlined
                      : Icons.offline_bolt_outlined,
                  isCloud ? palette.rosePrimary : AppColors.periwinkle,
                  isCloud
                      ? palette.roseSoft
                      : AppColors.softBackground(
                          context,
                          const Color(0xFFF1F5FC),
                        ),
                ),
                const SizedBox(height: AppSpacing.sp8),
                Text(
                  result.text,
                  style: TextStyle(
                    fontSize: AppTypography.bodySm,
                    height: 1.6,
                    color: palette.textPrimary,
                  ),
                ),
                if (result.degradedReason != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sp8),
                  Text(
                    result.degradedReason!,
                    style: TextStyle(
                      fontSize: AppTypography.caption,
                      color: palette.textTertiary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sp6),
                Text(
                  result.disclaimer,
                  style: TextStyle(
                    fontSize: AppTypography.micro,
                    height: 1.4,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _privacyNote(ColorPalette palette) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.privacy_tip_outlined,
          size: AppIconSize.sm,
          color: palette.textTertiary,
        ),
        const SizedBox(width: AppSpacing.sp8),
        Expanded(
          child: Text(
            tr('本次分析基于本机记录；云端仅发送聚合统计，不含具体日期、备注、精确体重或自定义标签原文。'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              height: 1.5,
              color: palette.textTertiary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _badge(String text, IconData icon, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp8,
        vertical: AppSpacing.sp4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: AppSpacing.sp4),
          Text(
            text,
            style: TextStyle(
              fontSize: AppTypography.micro,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _levelColors(AiAnalysisLevel level, ColorPalette palette) {
    switch (level) {
      case AiAnalysisLevel.good:
        return (
          AppColors.sage,
          AppColors.softBackground(context, const Color(0xFFEFF7F2)),
        );
      case AiAnalysisLevel.info:
        return (
          AppColors.periwinkle,
          AppColors.softBackground(context, const Color(0xFFF1F5FC)),
        );
      case AiAnalysisLevel.watch:
        return (
          AppColors.amber,
          AppColors.softBackground(context, const Color(0xFFFFF7EF)),
        );
      case AiAnalysisLevel.alert:
        return (palette.roseAccent, palette.roseSoft);
    }
  }

  IconData _levelIcon(AiAnalysisLevel level) {
    switch (level) {
      case AiAnalysisLevel.good:
        return Icons.check_circle_outline;
      case AiAnalysisLevel.info:
        return Icons.info_outline;
      case AiAnalysisLevel.watch:
        return Icons.warning_amber_rounded;
      case AiAnalysisLevel.alert:
        return Icons.error_outline;
    }
  }
}

/// 一条追问记录（仅存在于当前页面内存）。
class _FollowUpEntry {
  final String question;
  final AiResult result;

  const _FollowUpEntry({required this.question, required this.result});
}
