import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/auth_service.dart';
import '../services/hive_key_store.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';
import '../utils/period_predictor.dart';
import '../utils/cycle_phase_predictor.dart';
import '../utils/insight_aggregator.dart';
import '../utils/symptom_trend.dart';

/// 周期数据编排层（单例 ChangeNotifier）。
///
/// 职责：从离线存储读取每日日志 -> 推导出历次经期 Period ->
/// 用 PeriodPredictor / CyclePhasePredictor 计算预测与当前阶段 ->
/// 供各屏幕直接消费。所有数据均来自本地，不上传任何服务器。
class CycleService extends ChangeNotifier {
  static final CycleService instance = CycleService._();
  CycleService._();

  final StorageService _storage = StorageService();

  List<DailyLog> _logs = [];
  Map<String, DailyLog> _logsByDay = {};
  List<Period> _periods = [];
  PeriodPredictionResult? _prediction;
  EnhancedPredictionResult? _enhancedPrediction;
  List<SymptomTrendHint> _symptomTrend = const [];
  PredictedCycle? _predictedCycle;
  CycleStats? _cycleStats;
  PeriodStats? _periodStats;
  bool _isLoading = true;

  List<DailyLog> get logs => _logs;
  List<Period> get periods => _periods;
  PeriodPredictionResult? get prediction => _prediction;

  /// 增强预测（并行计算，失败静默回退为 null，UI 用旧 prediction 兜底）。
  EnhancedPredictionResult? get enhancedPrediction => _enhancedPrediction;

  /// 症状趋势提示（历史高发阶段 + 免责声明）。
  List<SymptomTrendHint> symptomTrend() =>
      List<SymptomTrendHint>.unmodifiable(_symptomTrend);

  PredictedCycle? get predictedCycle => _predictedCycle;

  /// 当前周期排卵日的来源（预测 / 排卵试纸 / 基础体温）。
  OvulationSource get ovulationSource =>
      _predictedCycle?.ovulationSource ?? OvulationSource.predicted;

  /// 排卵日是否来自真实记录（排卵试纸 / 基础体温）。
  bool get isOvulationObserved => ovulationSource.isObserved;
  CycleStats? get cycleStats => _cycleStats;
  PeriodStats? get periodStats => _periodStats;
  bool get isLoading => _isLoading;

  DateTime get today =>
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  /// 仅保留「今天及之前」的日志：日历可编辑任意日期，晚于今天的录入不应计入
  /// 分析/周期推导，否则会污染趋势与预测。today 已截断到零点，按天比较可避免误删当天记录。
  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  List<DailyLog> get _analyticsLogs =>
      _logs.where((l) => !_dayKey(l.date).isAfter(today)).toList();

  /// 公开给 UI 用的「剔除未来」日志视图（日历可编辑任意日期，未来录入不计入分析）。
  List<DailyLog> get validLogs => _analyticsLogs;

  Future<void> init() async {
    await _storage.init();
    await NotificationService.instance.init();
    await refresh();
  }

  /// 重新计算所有派生数据。
  Future<void> refresh() async {
    _logs = _storage.getAllLogs();
    _logsByDay = {
      for (final log in _logs) _dayKey(log.date).toIso8601String(): log,
    };
    _derivePeriods();
    _computePredictions();
    await _scheduleNotifications();
    _isLoading = false;
    notifyListeners();
  }

  /// 依据预测结果与用户设置重新排程本地提醒。
  Future<void> _scheduleNotifications() async {
    final settings = _storage.getSettings();
    if (_prediction == null || _predictedCycle == null) {
      await NotificationService.instance.cancelAll();
    } else {
      final pc = _predictedCycle!;
      await NotificationService.instance.schedulePeriodReminder(
        _prediction!.estimatedStartDate,
        daysBefore: settings.reminderDaysBefore,
        enabled: settings.reminderEnabled,
      );
      await NotificationService.instance.scheduleFertilityReminder(
        pc.fertileWindowStart,
        enabled: settings.fertilityReminderEnabled,
      );
      await NotificationService.instance.schedulePeriodDayReminder(
        _prediction!.estimatedStartDate,
        enabled: settings.periodDayReminderEnabled,
      );
      await NotificationService.instance.scheduleOvulationReminder(
        pc.ovulationDay,
        enabled: settings.ovulationReminderEnabled,
      );
      await NotificationService.instance.schedulePmsReminder(
        pc.lutealStart,
        enabled: settings.pmsReminderEnabled,
      );
      await NotificationService.instance.scheduleDailyTip(
        enabled: settings.dailyTipReminderEnabled,
        phase: currentPhase,
      );
    }
    // 记录提醒与预测无关：即使还不能预测也要生效。
    await NotificationService.instance.scheduleLogReminder(
      enabled: settings.logReminderEnabled,
      hasLogToday: getLog(today) != null,
      hour: settings.logReminderHour,
      minute: settings.logReminderMinute,
      quietHoursEnabled: settings.quietHoursEnabled,
      quietStartHour: settings.quietStartHour,
      quietEndHour: settings.quietEndHour,
    );
    // 服药提醒同样与周期预测无关。
    await NotificationService.instance.scheduleMedicationReminders(
      medications: settings.medications,
      quietHoursEnabled: settings.quietHoursEnabled,
      quietStartHour: settings.quietStartHour,
      quietEndHour: settings.quietEndHour,
    );
  }

  /// 保存设置并立即重新排程提醒（供设置页调用）。
  Future<void> updateSettings(CycleSettings settings) async {
    // 语言可能随本次保存变化：先刷新全局语言，保证通知 / 日期格式用对语言。
    L10n.apply(settings.language);
    Intl.defaultLocale = L10n.localeTag;
    await _storage.saveSettings(settings);
    await _scheduleNotifications();
    notifyListeners();
  }

  /// 外部直接改写设置（如 PIN 凭据变更）后，通知订阅者用最新持久化状态重建。
  ///
  /// 只做一次轻量广播：不回写设置、不重排通知。
  /// `AuthService.disableLock()` / `setPin()` 只写存储、不经过本服务，
  /// 页面若停留在异步间隙前的旧快照上，就会出现「已关闭但仍显示已开启」。
  /// 凭据变更与周期预测无关，因此不调用 [refresh]（那会重算预测并重排提醒）。
  void notifySettingsChanged() => notifyListeners();

  /// 仅更新外观 / 个性化偏好：只落盘 + 只广播，不重排本地通知。
  ///
  /// 与 [updateSettings] 的区别：后者会额外调用 `_scheduleNotifications()`，
  /// 个性化页每点一次就重排一遍通知是纯浪费且可能抖动；外观 ≠ 提醒。
  Future<void> updateAppearance(CycleSettings settings) async {
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  /// **局部更新**设置：只写回 [mutate] 触碰到的字段。
  ///
  /// 背景（QA 报告 D3）：个性化页 / 头像页早期用 initState 的**整份快照**
  /// 整体回写，期间由其它入口写入的字段（如 avatarId）会被旧快照抹掉。
  /// 本方法先从存储读**最新**值，再让 [mutate] 只改自己关心的字段，
  /// 因此不同入口之间不会互相覆盖。
  ///
  /// 返回落盘后的完整设置，供调用方同步本地草稿。
  Future<CycleSettings> patchSettings(
    void Function(CycleSettings settings) mutate,
  ) async {
    final latest = _storage.getSettings();
    mutate(latest);
    await _storage.saveSettings(latest);
    notifyListeners();
    return latest;
  }

  /// 切换主题模式并持久化。ZhixuApp 订阅本服务，主题即时生效。
  Future<void> setThemeMode(String mode) async {
    final settings = _storage.getSettings();
    settings.themeMode = mode == 'light' || mode == 'dark' ? mode : 'system';
    await updateSettings(settings);
  }

  /// 科普库收藏状态。
  bool isFavoriteMyth(String id) =>
      _storage.getSettings().favoriteMythIds.contains(id);

  /// 已收藏的科普 id 列表。
  List<String> get favoriteMythIds =>
      List<String>.from(_storage.getSettings().favoriteMythIds);

  /// 切换某条科普的收藏（持久化到设置）。
  Future<void> toggleFavoriteMyth(String id) async {
    final s = _storage.getSettings();
    final set = Set<String>.from(s.favoriteMythIds);
    if (set.contains(id)) {
      set.remove(id);
    } else {
      set.add(id);
    }
    s.favoriteMythIds = set.toList();
    await _storage.saveSettings(s);
    notifyListeners();
  }

  /// 某条科普的反馈：1=有用，-1=没用，0=未反馈。
  int mythFeedbackFor(String id) =>
      _storage.getSettings().mythFeedback[id] ?? 0;

  /// 记录/清除某条科普的反馈（持久化到设置）。
  Future<void> setMythFeedback(String id, int value) async {
    final s = _storage.getSettings();
    if (value == 0) {
      s.mythFeedback.remove(id);
    } else {
      s.mythFeedback[id] = value;
    }
    await _storage.saveSettings(s);
    notifyListeners();
  }

  /// 从每日日志推导经期：连续（间隔 ≤ 1 天）且有流量的日子归为同一经期。
  void _derivePeriods() {
    final flowing = _analyticsLogs.where((l) => l.isPeriod).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    _periods = [];
    if (flowing.isEmpty) return;

    DateTime runStart = _dayKey(flowing.first.date);
    DateTime prev = runStart;
    for (int i = 1; i < flowing.length; i++) {
      // 统一截断到当天零点再比较，避免记录时分秒导致跨天间隔被 inDays 截断。
      final cur = _dayKey(flowing[i].date);
      if (cur.difference(prev).inDays > 1) {
        _periods.add(Period.fromDays(runStart, prev));
        runStart = cur;
      }
      prev = cur;
    }
    _periods.add(Period.fromDays(runStart, prev));
  }

  void _computePredictions() {
    final recent = _periods
        .where(
          (p) => p.startDate.isAfter(today.subtract(const Duration(days: 365))),
        )
        .toList();

    _prediction = PeriodPredictor.estimateNextPeriod(recent, DateTime.now());
    _cycleStats = PeriodPredictor.getCycleStats(recent);
    _periodStats = PeriodPredictor.getPeriodStats(recent);

    // 并行计算增强预测与症状趋势；任一失败静默回退，绝不影响旧 prediction。
    try {
      _enhancedPrediction = PeriodPredictor.estimateNextPeriodEnhanced(
        recent,
        DateTime.now(),
      );
    } catch (_) {
      _enhancedPrediction = null;
    }
    try {
      _symptomTrend = SymptomTrendBuilder.build(symptomPhaseStats());
    } catch (_) {
      _symptomTrend = const [];
    }

    if (_periods.isNotEmpty) {
      final settings = _storage.getSettings();
      // 已有 2+ 轮真实经期：用统计出的平均值；只记录一轮时：用用户在引导页/设置里填写的默认值，
      // 让日历在首次记录后就能显示预测阶段标记（首页倒计时仍诚实提示数据不足）。
      final cycleLength =
          _prediction?.averageCycleLength ??
          settings.defaultCycleLength.clamp(21, 60);
      final periodDuration =
          _prediction?.averagePeriodDuration ??
          settings.defaultPeriodLength.clamp(2, 10);

      _predictedCycle = CyclePhasePredictor.predictCycle(
        lastPeriodStartDate: _periods.last.startDate,
        averageCycleLength: cycleLength,
        averagePeriodDuration: periodDuration,
        logs: _analyticsLogs,
      );
    } else {
      _predictedCycle = null;
    }
  }

  DailyLog? getLog(DateTime date) {
    return _logsByDay[_dayKey(date).toIso8601String()];
  }

  Future<void> saveLog(DailyLog log) async {
    await _storage.saveLog(log);
    await refresh();
  }

  Future<void> deleteLog(DateTime date) async {
    await _storage.deleteLog(date);
    await refresh();
  }

  /// 批量导入日志（来自本地 CSV / JSON 备份），写入后只刷新一次。
  Future<int> importLogs(List<DailyLog> logs) async {
    await _storage.saveLogs(logs);
    await refresh();
    return logs.length;
  }

  /// 恢复备份：先批量写日志，再保存设置，最后统一刷新。
  Future<void> restoreBackup(
    CycleSettings settings,
    List<DailyLog> logs,
  ) async {
    // PIN 属于本机安全设置，不随备份恢复。
    final current = _storage.getSettings();
    settings
      ..pinConfigured = current.pinConfigured
      ..pinCode = current.pinCode
      ..pinSalt = current.pinSalt
      ..pinHash = current.pinHash
      ..pinVersion = current.pinVersion
      ..pinFailedAttempts = current.pinFailedAttempts
      ..pinLockedUntilEpochMs = current.pinLockedUntilEpochMs;

    await _storage.saveLogs(logs);
    await _storage.saveSettings(settings);
    await refresh();
    // 备份可能来自其他设备：清理本机不存在的生物识别密钥副本。
    try {
      await AuthService().reconcileBiometric();
    } catch (e) {
      debugPrint('恢复后对齐生物识别状态失败: $e');
    }
  }

  /// 清空全部本地数据：取消通知、清空 Hive 并刷新派生状态。
  Future<void> clearAllData() async {
    await NotificationService.instance.cancelAll();
    // 清空数据后不再需要 PIN 保护：先把 DEK 改回设备密钥包装，再删除凭据。
    try {
      await HiveKeyStore.instance.wrapWithDevice();
    } catch (e) {
      debugPrint('Hive 密钥切换为设备密钥失败: $e');
    }
    await AuthService().clearCredentials();
    await _storage.clearAll();
    await refresh();
  }

  /// 当前所处的周期阶段。
  CyclePhase get currentPhase {
    if (_predictedCycle == null) {
      return isPeriodOngoing ? CyclePhase.menstruation : CyclePhase.unknown;
    }
    return _predictedCycle!.getPhaseForDate(DateTime.now());
  }

  /// 当前周期的第几天（1 起）。
  int get cycleDay {
    if (_periods.isEmpty) return 0;
    final last = _periods.last.startDate;
    final start = DateTime(last.year, last.month, last.day);
    final diff = today.difference(start).inDays + 1;
    return diff.clamp(1, _prediction?.averageCycleLength ?? 28);
  }

  /// 今天是否处于经期。
  bool get isPeriodOngoing => getLog(today)?.isPeriod ?? false;

  /// 为趋势图准备“(月份标签, 周期长度)”序列（最近若干轮）。
  /// [from] 指定起始日期（含），只保留「后一个」经期首日不早于该日的周期段；
  /// 为空则返回全部（既有调用行为完全不变）。
  List<(String, int)> cycleLengthTrend({DateTime? from}) {
    final sorted = List<Period>.from(_periods)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final out = <(String, int)>[];
    for (int i = 0; i < sorted.length - 1; i++) {
      final d = sorted[i + 1].startDate;
      if (from != null && d.isBefore(from)) continue;
      final days = d.difference(sorted[i].startDate).inDays;
      if (days >= minValidCycleLength && days <= maxValidCycleLength) {
        out.add(('${DateFormat.MMM(L10n.localeTag).format(d)}', days));
      }
    }
    return out;
  }

  /// 周期对比数据：每个已结束周期的首日与长度，供柱状图展示。
  List<CycleComparison> cycleComparisons() => buildCycleComparisons(_periods);

  /// 症状 × 周期阶段统计：按实际历史周期推导阶段，给出各阶段高频症状。
  List<PhaseSymptomStat> symptomPhaseStats() {
    final settings = _storage.getSettings();
    return buildSymptomPhaseStats(
      periods: _periods,
      logs: _analyticsLogs,
      fallbackCycleLength:
          _prediction?.averageCycleLength ?? settings.defaultCycleLength,
      fallbackPeriodLength:
          _prediction?.averagePeriodDuration ?? settings.defaultPeriodLength,
    );
  }

  /// 各症状出现的天数（按天数降序）。同一天内重复勾选同一症状只计 1 天。
  /// 返回「标签文本, 天数」，内置与用户自定义症状一视同仁。
  /// [from] 指定起始日期（含），为空则返回全部（既有调用行为完全不变）。
  List<(String, int)> symptomFrequencies({DateTime? from}) {
    final days = <String, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      if (from != null && day.isBefore(from)) continue;
      for (final s in log.symptoms) {
        days.putIfAbsent(s, () => {}).add(day);
      }
    }
    final entries = days.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return entries.map((e) => (e.key, e.value.length)).toList();
  }

  /// 各情绪标签出现的天数（按天数降序）。同一天内重复记录同一情绪只计 1 天。
  /// [from] 指定起始日期（含），为空则返回全部（既有调用行为完全不变）。
  List<(String, int)> moodFrequencies({DateTime? from}) {
    final days = <String, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      if (from != null && day.isBefore(from)) continue;
      for (final m in log.moods) {
        days.putIfAbsent(m, () => {}).add(day);
      }
    }
    final entries = days.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return entries.map((e) => (e.key, e.value.length)).toList();
  }

  /// 最近 [days] 天（含今天）每天记录的情绪，按日期升序返回。
  /// 无记录的日期返回空列表，便于画连续的堆叠柱状图；每天内情绪按标签去重排序，
  /// 保证堆叠段的颜色顺序在各天之间一致、不跳动。
  List<(DateTime, List<String>)> moodStackByDay({int days = 7}) {
    final today = DateTime.now();
    final buckets = <DateTime, List<String>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      final list = buckets.putIfAbsent(day, () => <String>[]);
      for (final m in log.moods) {
        if (!list.contains(m)) list.add(m);
      }
    }
    final result = <(DateTime, List<String>)>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: i));
      final moods = List<String>.from(buckets[day] ?? const <String>[])
        ..sort((a, b) => resolveMood(a).$1.compareTo(resolveMood(b).$1));
      result.add((day, moods));
    }
    return result;
  }

  /// 最近 [days] 天（含今天）每天记录的症状，按日期升序返回。
  /// 无记录的日期返回空列表，便于画连续的堆叠柱状图；每天内症状按标签去重排序，
  /// 保证堆叠段的颜色顺序在各天之间一致、不跳动。
  List<(DateTime, List<String>)> symptomStackByDay({int days = 7}) {
    final today = DateTime.now();
    final buckets = <DateTime, List<String>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      final list = buckets.putIfAbsent(day, () => <String>[]);
      for (final s in log.symptoms) {
        if (!list.contains(s)) list.add(s);
      }
    }
    final result = <(DateTime, List<String>)>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: i));
      final symptoms = List<String>.from(buckets[day] ?? const <String>[])
        ..sort((a, b) => resolveSymptom(a).$1.compareTo(resolveSymptom(b).$1));
      result.add((day, symptoms));
    }
    return result;
  }

  /// 痛感等级分布：按等级升序（无痛 -> 剧烈），按天数统计（同一天只计 1 次）。
  /// [from] 指定起始日期（含），为空则返回全部（既有调用行为完全不变）。
  List<(PainLevel, int)> painFrequencies({DateTime? from}) {
    final days = <PainLevel, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      if (log.painLevel == PainLevel.none) continue;
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      if (from != null && day.isBefore(from)) continue;
      days.putIfAbsent(log.painLevel, () => {}).add(day);
    }
    return PainLevel.values
        .where((p) => days.containsKey(p))
        .map((p) => (p, days[p]!.length))
        .toList();
  }

  /// 体重记录时间序列（按日期升序），仅含填了体重的日子。
  /// [from] 指定起始日期（含），用于分析页「时间维度」筛选；为空则返回全部。
  List<(DateTime, double)> weightTrend({DateTime? from}) {
    final sorted = List<DailyLog>.from(_analyticsLogs)
      ..sort((a, b) => a.date.compareTo(b.date));
    return sorted
        .where(
          (l) => l.weight != null && (from == null || !l.date.isBefore(from)),
        )
        .map(
          (l) => (DateTime(l.date.year, l.date.month, l.date.day), l.weight!),
        )
        .toList();
  }

  /// 基于最新一次体重与设置中的身高计算当前 BMI；数据不足返回 null。
  BmiResult? get currentBmi {
    final height = _storage.getSettings().heightCm;
    final trend = weightTrend();
    if (trend.isEmpty) return null;
    return BmiResult.from(trend.last.$2, height);
  }

  /// 周期异常检测：返回需要提醒用户的条目（可能为空）。
  ///
  /// 所有条目都带统一免责声明；用户「不再提示」过的 id 会被过滤。
  List<CycleAnomaly> get anomalies {
    final out = <CycleAnomaly>[];
    if (_periods.isEmpty) return out;
    final dismissed = _storage.getSettings().dismissedAnomalyIds;

    if (_cycleStats != null) {
      if (_cycleStats!.shortestCycleLength < 21) {
        out.add(
          CycleAnomaly(
            id: 'cycle-short',
            title: tr('周期偏短'),
            detail: _withDisclaimer(
              tr('最短周期 {n} 天（正常 21–35 天），建议留意压力、作息与营养。', {
                'n': _cycleStats!.shortestCycleLength,
              }),
            ),
            serious: _cycleStats!.shortestCycleLength < 18,
          ),
        );
      }
      if (_cycleStats!.longestCycleLength > 35) {
        out.add(
          CycleAnomaly(
            id: 'cycle-long',
            title: tr('周期偏长'),
            detail: _withDisclaimer(
              tr('最长周期 {n} 天（正常 21–35 天），如伴随闭经建议就医评估。', {
                'n': _cycleStats!.longestCycleLength,
              }),
            ),
            serious: _cycleStats!.longestCycleLength > 45,
          ),
        );
      }
      // 相邻两次周期差值 > 7 天：提示周期不规律。
      if (_cycleStats!.cycleLengths.length >= 2) {
        final lengths = _cycleStats!.cycleLengths;
        var maxDiff = 0;
        for (var i = 1; i < lengths.length; i++) {
          final diff = (lengths[i] - lengths[i - 1]).abs();
          if (diff > maxDiff) maxDiff = diff;
        }
        if (maxDiff > 7) {
          out.add(
            CycleAnomaly(
              id: 'cycle-fluctuation',
              title: tr('周期波动较大'),
              detail: _withDisclaimer(
                tr('相邻两次周期最长相差 {n} 天（通常波动不超过 7 天），注意作息、压力与体重变化。', {
                  'n': maxDiff,
                }),
              ),
              serious: maxDiff >= 14,
            ),
          );
        }
      }
    }

    if (_periodStats != null) {
      if (_periodStats!.longestLength > 8) {
        out.add(
          CycleAnomaly(
            id: 'period-long',
            title: tr('经期偏长'),
            detail: _withDisclaimer(
              tr('最长一次经期 {n} 天（通常 2–8 天），持续出血偏久建议记录并咨询医生。', {
                'n': _periodStats!.longestLength,
              }),
            ),
            serious: _periodStats!.longestLength > 10,
          ),
        );
      }
      if (_periodStats!.shortestLength < 2) {
        out.add(
          CycleAnomaly(
            id: 'period-short',
            title: tr('经期偏短'),
            detail: _withDisclaimer(
              tr('最短一次经期仅 {n} 天，点滴出血也可能是排卵期出血，注意观察。', {
                'n': _periodStats!.shortestLength,
              }),
            ),
          ),
        );
      }
    }

    // 出血偏多：任意一轮经期内「量多」天数 ≥ 4（仅提示一次避免刷屏）
    for (final p in _periods) {
      final heavy = _analyticsLogs.where((l) {
        final d = DateTime(l.date.year, l.date.month, l.date.day);
        return !d.isBefore(p.startDate) &&
            !d.isAfter(p.endDate) &&
            l.flow == FlowRate.heavy;
      }).length;
      if (heavy >= 4) {
        out.add(
          CycleAnomaly(
            id: 'heavy-${p.startDate.toIso8601String().split('T').first}',
            title: tr('出血偏多'),
            detail: _withDisclaimer(
              tr('{date} 那次经期有 {days} 天记录为「量多」，如影响生活建议就医。', {
                'date': DateFormat.MMMd(L10n.localeTag).format(p.startDate),
                'days': heavy,
              }),
            ),
            serious: heavy >= 6,
          ),
        );
        break;
      }
    }

    // 长期无记录：距上次经期首日 > 90 天，排除怀孕 / 闭经可能。
    final lastStart = _periods
        .map((p) => p.startDate)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final last = DateTime(lastStart.year, lastStart.month, lastStart.day);
    final gapDays = today.difference(last).inDays;
    if (gapDays > 90) {
      out.add(
        CycleAnomaly(
          id: 'long-gap',
          title: tr('长期无经期记录'),
          detail: _withDisclaimer(
            tr('距上次经期已 {days} 天，如已怀孕或出现闭经，建议咨询医生。', {'days': gapDays}),
          ),
          serious: gapDays > 180,
        ),
      );
    }

    return out.where((a) => !dismissed.contains(a.id)).toList();
  }

  /// 统一给异常文案追加免责声明。
  static String _withDisclaimer(String text) =>
      tr('{text}（仅供参考，不构成医疗诊断。）', {'text': text});

  /// 忽略指定异常提醒：写入设置后立即广播，首页 / 洞察同步隐藏。
  Future<void> dismissAnomalies(Iterable<String> ids) async {
    final settings = _storage.getSettings();
    final merged = <String>{...settings.dismissedAnomalyIds, ...ids}.toList();
    settings.dismissedAnomalyIds = merged;
    await updateSettings(settings);
  }
}
