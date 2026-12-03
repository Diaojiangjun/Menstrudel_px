import 'package:flutter/material.dart';
import '../models/cycle_models.dart';
import '../services/auth_service.dart';
import '../services/hive_key_store.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';
import '../utils/period_predictor.dart';
import '../utils/cycle_phase_predictor.dart';
import '../utils/insight_aggregator.dart';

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
  PredictedCycle? _predictedCycle;
  CycleStats? _cycleStats;
  PeriodStats? _periodStats;
  bool _isLoading = true;

  List<DailyLog> get logs => _logs;
  List<Period> get periods => _periods;
  PeriodPredictionResult? get prediction => _prediction;
  PredictedCycle? get predictedCycle => _predictedCycle;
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
      return;
    }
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
    );
  }

  /// 保存设置并立即重新排程提醒（供设置页调用）。
  Future<void> updateSettings(CycleSettings settings) async {
    await _storage.saveSettings(settings);
    await _scheduleNotifications();
    notifyListeners();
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
  List<(String, int)> cycleLengthTrend() {
    final sorted = List<Period>.from(_periods)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final out = <(String, int)>[];
    for (int i = 0; i < sorted.length - 1; i++) {
      final days = sorted[i + 1].startDate
          .difference(sorted[i].startDate)
          .inDays;
      if (days >= minValidCycleLength && days <= maxValidCycleLength) {
        final d = sorted[i + 1].startDate;
        out.add(('${d.month}月', days));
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
  List<(String, int)> symptomFrequencies() {
    final days = <String, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      for (final s in log.symptoms) {
        days.putIfAbsent(s, () => {}).add(day);
      }
    }
    final entries = days.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return entries.map((e) => (e.key, e.value.length)).toList();
  }

  /// 各情绪标签出现的天数（按天数降序）。同一天内重复记录同一情绪只计 1 天。
  List<(String, int)> moodFrequencies() {
    final days = <String, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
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
  List<(PainLevel, int)> painFrequencies() {
    final days = <PainLevel, Set<DateTime>>{};
    for (final log in _analyticsLogs) {
      if (log.painLevel == PainLevel.none) continue;
      final day = DateTime(log.date.year, log.date.month, log.date.day);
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
  List<CycleAnomaly> get anomalies {
    final out = <CycleAnomaly>[];
    if (_periods.isEmpty) return out;

    if (_cycleStats != null) {
      if (_cycleStats!.shortestCycleLength < 21) {
        out.add(
          CycleAnomaly(
            id: 'cycle-short',
            title: '周期偏短',
            detail:
                '最短周期 ${_cycleStats!.shortestCycleLength} 天（正常 21–35 天），建议留意压力、作息与营养。',
            serious: _cycleStats!.shortestCycleLength < 18,
          ),
        );
      }
      if (_cycleStats!.longestCycleLength > 35) {
        out.add(
          CycleAnomaly(
            id: 'cycle-long',
            title: '周期偏长',
            detail:
                '最长周期 ${_cycleStats!.longestCycleLength} 天（正常 21–35 天），如伴随闭经建议就医评估。',
            serious: _cycleStats!.longestCycleLength > 45,
          ),
        );
      }
    }

    if (_periodStats != null) {
      if (_periodStats!.longestLength > 8) {
        out.add(
          CycleAnomaly(
            id: 'period-long',
            title: '经期偏长',
            detail:
                '最长一次经期 ${_periodStats!.longestLength} 天（通常 2–8 天），持续出血偏久建议记录并咨询医生。',
            serious: _periodStats!.longestLength > 10,
          ),
        );
      }
      if (_periodStats!.shortestLength < 2) {
        out.add(
          CycleAnomaly(
            id: 'period-short',
            title: '经期偏短',
            detail:
                '最短一次经期仅 ${_periodStats!.shortestLength} 天，点滴出血也可能是排卵期出血，注意观察。',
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
            title: '出血偏多',
            detail:
                '${p.startDate.month}月${p.startDate.day}日 那次经期有 $heavy 天记录为「量多」，如影响生活建议就医。',
            serious: heavy >= 6,
          ),
        );
        break;
      }
    }
    return out;
  }
}
