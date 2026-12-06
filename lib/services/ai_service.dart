import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/ai_credential_store.dart';
import '../services/cycle_service.dart';
import '../services/llm_client.dart';
import '../services/storage_service.dart';
import '../utils/ai_payload_builder.dart';
import '../utils/local_insight.dart';

/// AI 编排单例。
///
/// 职责：授权状态 + 仅内存会话 + 本地/云端路由 + 全链路降级 + 撤销授权。
/// 严格离线优先：默认 `aiCloudEnabled=false`，有效联网 = 开关开启 && Key 非空。
/// `confirmed:false` 时 [ask] 只产出脱敏预览，绝不发起任何网络请求。
class AIService extends ChangeNotifier {
  static final AIService instance = AIService._();
  AIService._();

  final AiCredentialStore _store = SecureAiCredentialStore();
  LlmClient? _client;
  final AiSession _session = AiSession();

  bool _cloudEnabled = false;
  bool _keyPresent = false;
  String _baseUrl = 'https://api.deepseek.com/v1';
  String _model = 'deepseek-chat';

  /// 读取云开关 + Key 状态，构造/释放 client。启动与设置变更后调用。
  ///
  /// 完成后 [notifyListeners] 广播一次：设置页与 AI 接口页据此刷新状态文案，
  /// 避免冷启动时两处显示不一致（QA 报告 D2）。
  Future<void> init() async {
    try {
      final settings = StorageService().getSettings();
      _cloudEnabled = settings.aiCloudEnabled;
      _baseUrl = settings.aiBaseUrl.isEmpty
          ? 'https://api.deepseek.com/v1'
          : settings.aiBaseUrl;
      _model = settings.aiModel.isEmpty ? 'deepseek-chat' : settings.aiModel;
      _keyPresent = await _store.readKey() != null;
    } catch (_) {
      _cloudEnabled = false;
      _keyPresent = false;
    }
    _rebuildClient();
    _initialized = true;
    notifyListeners();
  }

  /// 是否已完成过一次 [init]（UI 用它区分「尚未加载」与「已加载但未授权」）。
  bool get initialized => _initialized;
  bool _initialized = false;

  void _rebuildClient() {
    // 仅「开关开启且 Key 存在」时才持有 client；本地路径永不持有网络客户端。
    if (_cloudEnabled && _keyPresent) {
      _client = OpenAiCompatClient(baseUrl: _baseUrl, model: _model);
    } else {
      _client = null;
    }
  }

  /// 有效联网开关（开关 && Key 存在）。
  bool get cloudEnabled => _cloudEnabled && _keyPresent;

  /// 当前模型标识（仅用于界面展示来源，不含 Key 或端点凭据）。
  String get modelName => _model;

  /// 是否有进行中的内存会话。
  bool get sessionActive => !_session.isEmpty;

  /// UI 展示用：是否保存过 Key（不暴露 Key 明文）。
  bool get hasApiKey => _keyPresent;

  /// 授权状态文案（**设置页与 AI 接口页共用同一份数据源与措辞**）。
  ///
  /// 之前两处各读各的：冷启动时设置页在 `AIService.init()` 完成前恒显
  /// 「未配置」，而接口页显示「已配置·联网已关闭」，同机两处矛盾（QA 报告 D2）。
  /// 现在统一取本服务的状态，且 init() 完成后会广播，UI 随即刷新。
  String get statusText {
    if (!_initialized) return tr('读取中…');
    if (!_keyPresent) return tr('未配置 · 完全本地解读');
    if (_cloudEnabled && _keyPresent) return tr('已配置 · 联网增强已开启');
    return tr('已配置 · 联网已关闭');
  }

  /// 是否具备联网条件。为遵守「确认前零网络请求」，此处只做开关 + Key 的
  /// 轻量判断；真实可达性在 [ask] 的请求阶段验证并优雅降级。
  Future<bool> isCloudReady() async => cloudEnabled;

  /// 构建脱敏 payload 预览，不发送、不落盘。
  AiPayload buildPreview(String question) =>
      AiPayloadBuilder.build(_snapshot(), question);

  /// 问答主入口。
  ///
  /// `confirmed:false`：仅生成脱敏预览（cloud 开启）或直接本地解读（未授权），
  /// 绝不发起网络请求。`confirmed:true`：走云端并在失败时降级本地。
  /// [remember] 为 false 时不写入内存会话（智能分析等一次性请求使用）。
  Future<AiResult> ask(
    String question, {
    required bool confirmed,
    bool remember = true,
  }) async {
    final snapshot = _snapshot();

    if (!confirmed) {
      if (cloudEnabled) {
        final payload = AiPayloadBuilder.build(snapshot, question);
        return AiResult(
          source: AiSource.local,
          text: AiPayloadBuilder.preview(payload),
          disclaimer: LocalInsight.disclaimer,
          isPreview: true,
          previewPayload: payload,
        );
      }
      // 默认路径：未授权 / 无 Key，零网络请求直接本地解读。
      return _local(snapshot, question);
    }

    // 确认发送：再次校验授权（防止预览后撤销授权）。
    if (!await isCloudReady() || _client == null) {
      return _local(
        snapshot,
        question,
        degradedReason: tr('联网授权已关闭或 Key 缺失，已使用本地解读'),
      );
    }

    final key = await _store.readKey();
    if (key == null || key.isEmpty) {
      _keyPresent = false;
      _rebuildClient();
      return _local(
        snapshot,
        question,
        degradedReason: tr('未找到有效的 API Key，已使用本地解读'),
      );
    }

    final payload = AiPayloadBuilder.build(snapshot, question);
    try {
      final answer = await _client!.chat(payload, key);
      // 会话仅存内存，退出页面由 clearSession() 清空，绝不落盘。
      if (remember) {
        _session.add(ChatMessage(role: 'user', content: question.trim()));
        _session.add(ChatMessage(role: 'assistant', content: answer));
      }
      return AiResult(
        source: AiSource.cloud,
        text: answer,
        disclaimer: tr('AI 生成，仅供参考；如有不适请咨询医生。'),
      );
    } catch (e) {
      final reason = e is LlmException ? e.reason : tr('云端解读暂不可用，已使用本地解读');
      return _local(snapshot, question, degradedReason: reason);
    }
  }

  /// 本地解读（离线降级统一出口）。
  Future<AiResult> answerLocally(String question) async =>
      _local(_snapshot(), question);

  AiResult _local(
    CycleSnapshot snapshot,
    String question, {
    String? degradedReason,
  }) {
    return AiResult(
      source: AiSource.local,
      text: LocalInsight.answer(snapshot, question),
      disclaimer: LocalInsight.disclaimer,
      degradedReason: degradedReason,
    );
  }

  /// 从 CycleService 组装脱敏快照。读取失败时返回空快照，保证不崩溃。
  CycleSnapshot _snapshot() {
    try {
      final svc = CycleService.instance;
      final phase = svc.currentPhase;
      final cs = svc.cycleStats;
      final ps = svc.periodStats;
      final bmi = svc.currentBmi;
      final phaseStat = svc.symptomPhaseStats().where((s) => s.phase == phase);
      final symptomDays = phaseStat.isEmpty ? 0 : phaseStat.first.symptomDays;
      return CycleSnapshot(
        averageCycleLength: cs?.averageCycleLength ?? 0,
        shortestCycleLength: cs?.shortestCycleLength ?? 0,
        longestCycleLength: cs?.longestCycleLength ?? 0,
        averagePeriodLength: ps?.averageLength ?? 0,
        cycleCount: cs?.numberOfCycles ?? 0,
        daysUntilDue: svc.prediction?.daysUntilDue ?? 0,
        phaseKey: phase.name,
        phaseLabel: phase.label,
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
        bmiBand: tr(bmi?.category ?? '未提供'),
        symptomDays: symptomDays,
      );
    } catch (_) {
      return const CycleSnapshot();
    }
  }

  /// 保存 BYOK Key（仅安全存储），保存后同步授权状态。
  Future<void> saveApiKey(String key) async {
    try {
      await _store.writeKey(key);
      _keyPresent = await _store.readKey() != null;
    } catch (_) {
      _keyPresent = false;
    }
    _rebuildClient();
    notifyListeners();
  }

  /// 开/关联网授权并持久化到非敏感设置，随后重建 client。
  ///
  /// 只写回 `aiCloudEnabled` 一个字段（局部更新，不覆盖其它入口的写入）。
  Future<void> setCloudEnabled(bool enabled) async {
    try {
      await CycleService.instance.patchSettings(
        (stored) => stored.aiCloudEnabled = enabled,
      );
      _cloudEnabled = enabled;
    } catch (_) {
      _cloudEnabled = false;
    }
    _rebuildClient();
    notifyListeners();
  }

  /// 更新服务端点（BaseURL / model）并持久化，随后重建 client。
  ///
  /// 只写回 `aiBaseUrl` / `aiModel` 两个字段（局部更新）。
  Future<void> updateEndpoint({String? baseUrl, String? model}) async {
    try {
      final patched = await CycleService.instance.patchSettings((stored) {
        if (baseUrl != null) stored.aiBaseUrl = baseUrl.trim();
        if (model != null) stored.aiModel = model.trim();
      });
      _baseUrl = patched.aiBaseUrl;
      _model = patched.aiModel;
    } catch (_) {
      // 保留内存中的旧值，不因配置失败让 App 崩溃。
    }
    _rebuildClient();
    notifyListeners();
  }

  /// 撤销授权：关开关 + 删 Key + clearSession + 释放 client。
  Future<void> revokeAuthorization() async {
    _cloudEnabled = false;
    _keyPresent = false;
    _client = null;
    _session.clear();
    try {
      await _store.deleteKey();
      await CycleService.instance.patchSettings(
        (stored) => stored.aiCloudEnabled = false,
      );
    } catch (_) {
      // 即使持久化失败，内存态已回到「未授权」，本次运行立即回本地版。
    }
    notifyListeners();
  }

  /// 退出 AI 页时清空内存会话（不落盘）。
  void clearSession() => _session.clear();
}
