import 'package:flutter/material.dart';

/// 流量强度：无 / 点滴 / 量少 / 中等 / 量多。
/// 参考 Menstrudel 的 FlowRate 枚举，颜色与文案改为本 App 的中文体系。
enum FlowRate {
  none,
  spotting,
  light,
  medium,
  heavy;

  /// 用于表示一次真实经期的流量档位（排除“无”）。
  static List<FlowRate> get periodFlows =>
      values.where((f) => f != FlowRate.none).toList();

  String get label {
    switch (this) {
      case FlowRate.none:
        return '无';
      case FlowRate.spotting:
        return '点滴';
      case FlowRate.light:
        return '量少';
      case FlowRate.medium:
        return '中等';
      case FlowRate.heavy:
        return '量多';
    }
  }

  int get intValue => index;

  Color get color {
    switch (this) {
      case FlowRate.none:
        return const Color(0xFF9DB4E8);
      case FlowRate.spotting:
        return const Color(0xFFFBD3E0);
      case FlowRate.light:
        return const Color(0xFFF3A6BC);
      case FlowRate.medium:
        return const Color(0xFFE15F86);
      case FlowRate.heavy:
        return const Color(0xFFB23A63);
    }
  }
}

/// 痛感等级：无痛 / 轻微 / 中度 / 严重 / 剧烈。
enum PainLevel {
  none,
  mild,
  moderate,
  severe,
  unbearable;

  String get label {
    switch (this) {
      case PainLevel.none:
        return '无痛';
      case PainLevel.mild:
        return '轻微';
      case PainLevel.moderate:
        return '中度';
      case PainLevel.severe:
        return '严重';
      case PainLevel.unbearable:
        return '剧烈';
    }
  }

  int get intValue => index;

  IconData get icon {
    switch (this) {
      case PainLevel.none:
        return Icons.sentiment_very_satisfied_outlined;
      case PainLevel.mild:
        return Icons.sentiment_satisfied_outlined;
      case PainLevel.moderate:
        return Icons.sentiment_neutral_outlined;
      case PainLevel.severe:
        return Icons.sentiment_dissatisfied_outlined;
      case PainLevel.unbearable:
        return Icons.sentiment_very_dissatisfied_outlined;
    }
  }

  Color get color {
    switch (this) {
      case PainLevel.none:
        return const Color(0xFF9DB4E8);
      case PainLevel.mild:
        return const Color(0xFF7FC8B0);
      case PainLevel.moderate:
        return const Color(0xFFF5B360);
      case PainLevel.severe:
        return const Color(0xFFE15F86);
      case PainLevel.unbearable:
        return const Color(0xFFB896DE);
    }
  }
}

/// 情绪标签。
enum Mood {
  calm,
  happy,
  sad,
  anxious,
  irritable,
  tired,
  sensitive,
  energetic;

  String get label {
    switch (this) {
      case Mood.calm:
        return '平静';
      case Mood.happy:
        return '开心';
      case Mood.sad:
        return '低落';
      case Mood.anxious:
        return '焦虑';
      case Mood.irritable:
        return '易怒';
      case Mood.tired:
        return '疲惫';
      case Mood.sensitive:
        return '敏感';
      case Mood.energetic:
        return '精力充沛';
    }
  }

  Color get color {
    switch (this) {
      case Mood.calm:
        return const Color(0xFF9DB4E8);
      case Mood.happy:
        return const Color(0xFFF5B360);
      case Mood.sad:
        return const Color(0xFF9DB4E8);
      case Mood.anxious:
        return const Color(0xFFB896DE);
      case Mood.irritable:
        return const Color(0xFFE15F86);
      case Mood.tired:
        return const Color(0xFF9FB8A6);
      case Mood.sensitive:
        return const Color(0xFFF3A6BC);
      case Mood.energetic:
        return const Color(0xFF7FC8B0);
    }
  }
}

/// 身体症状（可多选）。
enum Symptom {
  breastTenderness, // 乳房胀痛
  headache, // 头痛
  acne, // 痘痘
  bloating, // 腹胀
  fatigue, // 乏力
  insomnia, // 失眠
  cravings, // 食欲增加
  backache, // 腰酸
  dizziness, // 头晕
  nausea; // 恶心

  String get label {
    switch (this) {
      case Symptom.breastTenderness:
        return '乳房胀痛';
      case Symptom.headache:
        return '头痛';
      case Symptom.acne:
        return '痘痘';
      case Symptom.bloating:
        return '腹胀';
      case Symptom.fatigue:
        return '乏力';
      case Symptom.insomnia:
        return '失眠';
      case Symptom.cravings:
        return '食欲增加';
      case Symptom.backache:
        return '腰酸';
      case Symptom.dizziness:
        return '头晕';
      case Symptom.nausea:
        return '恶心';
    }
  }

  Color get color {
    switch (this) {
      case Symptom.breastTenderness:
        return const Color(0xFFE15F86);
      case Symptom.headache:
        return const Color(0xFFB896DE);
      case Symptom.acne:
        return const Color(0xFFF5B360);
      case Symptom.bloating:
        return const Color(0xFF9DB4E8);
      case Symptom.fatigue:
        return const Color(0xFF7FB79A);
      case Symptom.insomnia:
        return const Color(0xFF8A7FB5);
      case Symptom.cravings:
        return const Color(0xFFF3A6BC);
      case Symptom.backache:
        return const Color(0xFFC9436B);
      case Symptom.dizziness:
        return const Color(0xFF9FB8A6);
      case Symptom.nausea:
        return const Color(0xFFE08A5D);
    }
  }
}

/// 自定义标签（情绪/症状）确定性配色：同一文本始终映射同一颜色。
const List<int> _tagPalette = <int>[
  0xFFE15F86, // 玫瑰
  0xFF9DB4E8, // 蓝
  0xFFF5B360, // 琥珀
  0xFFB896DE, // 紫
  0xFF7FC8B0, // 青
  0xFFF3A6BC, // 粉
  0xFF9FB8A6, // 灰绿
  0xFF8A7FB5, // 靛
  0xFFE08A5D, // 橙
  0xFFC9436B, // 深玫瑰
];

Color _deriveTagColor(String key) {
  if (key.isEmpty) return const Color(0xFFB3A9B5);
  var hash = 0;
  for (final r in key.runes) {
    hash = (hash * 31 + r) & 0x7fffffff;
  }
  return Color(_tagPalette[hash % _tagPalette.length]);
}

/// 把情绪存储键（= 标签文本）解析为展示用的 (label, color)。
/// 命中内置枚举则与 App 原配色一致；自定义标签使用确定性配色。
(String label, Color color) resolveMood(String key) {
  for (final m in Mood.values) {
    if (m.label == key) return (m.label, m.color);
  }
  return (key, _deriveTagColor(key));
}

(String label, Color color) resolveSymptom(String key) {
  for (final s in Symptom.values) {
    if (s.label == key) return (s.label, s.color);
  }
  return (key, _deriveTagColor(key));
}

/// 兼容旧版（存枚举 index）与新版（存标签文本）的标签列表解析。
Set<String> _parseTagList(
  dynamic raw,
  int enumLen,
  String Function(int) labelOf,
) {
  final list = (raw as List<dynamic>?) ?? [];
  final out = <String>{};
  for (final e in list) {
    if (e is int) {
      if (e >= 0 && e < enumLen) out.add(labelOf(e));
    } else if (e is String && e.isNotEmpty) {
      out.add(e);
    }
  }
  return out;
}

/// 月经周期阶段。
enum CyclePhase {
  menstruation, // 经期
  follicular, // 卵泡期
  fertileWindow, // 易孕期
  ovulation, // 排卵日
  luteal, // 黄体期
  late, // 经期延迟
  unknown; // 未知

  String get label {
    switch (this) {
      case CyclePhase.menstruation:
        return '经期';
      case CyclePhase.follicular:
        return '卵泡期';
      case CyclePhase.fertileWindow:
        return '易孕期';
      case CyclePhase.ovulation:
        return '排卵日';
      case CyclePhase.luteal:
        return '黄体期';
      case CyclePhase.late:
        return '经期延迟';
      case CyclePhase.unknown:
        return '未知';
    }
  }

  Color get color {
    switch (this) {
      case CyclePhase.menstruation:
        return const Color(0xFFE15F86);
      case CyclePhase.follicular:
        return const Color(0xFF9DB4E8);
      case CyclePhase.fertileWindow:
        return const Color(0xFFF5B360);
      case CyclePhase.ovulation:
        return const Color(0xFFF5B360);
      case CyclePhase.luteal:
        return const Color(0xFFB896DE);
      case CyclePhase.late:
        return const Color(0xFFF08A5D);
      case CyclePhase.unknown:
        return const Color(0xFFB3A9B5);
    }
  }
}

/// 一次完整的经期（由连续的“有流量”日子推导而来）。
class Period {
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;

  Period({
    required this.startDate,
    required this.endDate,
    required this.totalDays,
  });

  factory Period.fromDays(DateTime start, DateTime end) {
    final a = DateTime(start.year, start.month, start.day);
    final b = DateTime(end.year, end.month, end.day);
    return Period(
      startDate: a,
      endDate: b,
      totalDays: b.difference(a).inDays + 1,
    );
  }
}

/// 一天的日志记录。流量为 [FlowRate.none] 表示当天不在经期。
class DailyLog {
  final DateTime date;
  final FlowRate flow;
  final PainLevel painLevel;
  final Set<String> moods;
  final Set<String> symptoms;
  final double? weight;
  final String? note;
  final DateTime createdAt;

  DailyLog({
    required this.date,
    this.flow = FlowRate.none,
    this.painLevel = PainLevel.none,
    this.moods = const {},
    this.symptoms = const {},
    this.weight,
    this.note,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPeriod => flow != FlowRate.none;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'flow': flow.intValue,
    'painLevel': painLevel.intValue,
    'moods': moods.toList(),
    'symptoms': symptoms.toList(),
    'weight': weight,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DailyLog.fromJson(Map<String, dynamic> json) => DailyLog(
    date: DateTime.parse(json['date'] as String),
    flow: FlowRate.values[(json['flow'] as int? ?? 0).clamp(0, 4)],
    painLevel: PainLevel.values[(json['painLevel'] as int? ?? 0).clamp(0, 4)],
    moods: _parseTagList(
      json['moods'],
      Mood.values.length,
      (i) => Mood.values[i].label,
    ),
    symptoms: _parseTagList(
      json['symptoms'],
      Symptom.values.length,
      (i) => Symptom.values[i].label,
    ),
    weight: (json['weight'] as num?)?.toDouble(),
    note: json['note'] as String?,
    createdAt: DateTime.parse(
      json['createdAt'] as String? ?? DateTime.now().toIso8601String(),
    ),
  );
}

/// 下次经期预测结果。
class PeriodPredictionResult {
  final DateTime estimatedStartDate;
  final DateTime estimatedEndDate;
  final int daysUntilDue;
  final int averageCycleLength;
  final int averagePeriodDuration;

  PeriodPredictionResult({
    required this.estimatedStartDate,
    required this.estimatedEndDate,
    required this.daysUntilDue,
    required this.averageCycleLength,
    required this.averagePeriodDuration,
  });
}

/// 基于最近一次经期推算出的整轮周期（含各阶段关键日）。
class PredictedCycle {
  final DateTime menstruationStart;
  final DateTime follicularStart;
  final DateTime fertileWindowStart;
  final DateTime ovulationDay;
  final DateTime lutealStart;
  final DateTime nextPeriodStart;

  PredictedCycle({
    required this.menstruationStart,
    required this.follicularStart,
    required this.fertileWindowStart,
    required this.ovulationDay,
    required this.lutealStart,
    required this.nextPeriodStart,
  });

  /// 某一天处于哪个周期阶段。
  CyclePhase getPhaseForDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    if (d.isBefore(menstruationStart)) return CyclePhase.unknown;
    if (d.isBefore(follicularStart)) return CyclePhase.menstruation;
    if (d.isBefore(fertileWindowStart)) return CyclePhase.follicular;
    if (d.isBefore(ovulationDay)) return CyclePhase.fertileWindow;
    if (d == ovulationDay) return CyclePhase.ovulation;
    if (d.isBefore(lutealStart)) return CyclePhase.fertileWindow;
    if (d.isBefore(nextPeriodStart)) return CyclePhase.luteal;
    return CyclePhase.late;
  }

  /// 距离某阶段结束还有几天。
  int getDaysLeft(DateTime date, CyclePhase phase) {
    final d = DateTime(date.year, date.month, date.day);
    switch (phase) {
      case CyclePhase.menstruation:
        return follicularStart.difference(d).inDays;
      case CyclePhase.follicular:
        return fertileWindowStart.difference(d).inDays;
      case CyclePhase.fertileWindow:
        return d.isBefore(ovulationDay)
            ? ovulationDay.difference(d).inDays
            : lutealStart.difference(d).inDays;
      case CyclePhase.ovulation:
        return lutealStart.difference(d).inDays;
      case CyclePhase.luteal:
        return nextPeriodStart.difference(d).inDays;
      default:
        return 0;
    }
  }

  /// 受孕概率（仅用于“高/中/低”分级提示，不直接展示百分比）。
  double getPregnancyChance(DateTime date) {
    final phase = getPhaseForDate(date);
    if (phase != CyclePhase.fertileWindow && phase != CyclePhase.ovulation) {
      return 0.05;
    }
    final daysToOvulation = ovulationDay.difference(date).inDays;
    switch (daysToOvulation) {
      case 5:
        return 0.10;
      case 4:
        return 0.15;
      case 3:
        return 0.20;
      case 2:
        return 0.25;
      case 1:
        return 0.30;
      case 0:
        return 0.33;
      case -1:
        return 0.10;
      default:
        return 0.05;
    }
  }

  String fertilityLevel(DateTime date) {
    final chance = getPregnancyChance(date);
    if (chance >= 0.25) return '高';
    if (chance >= 0.10) return '中';
    return '低';
  }
}

/// 周期长度统计。
class CycleStats {
  final int averageCycleLength;
  final int shortestCycleLength;
  final int longestCycleLength;
  final int numberOfCycles;
  final List<int> cycleLengths;

  CycleStats({
    required this.averageCycleLength,
    required this.shortestCycleLength,
    required this.longestCycleLength,
    required this.numberOfCycles,
    required this.cycleLengths,
  });
}

/// 经期长度统计。
class PeriodStats {
  final int averageLength;
  final int shortestLength;
  final int longestLength;
  final int numberOfPeriods;

  PeriodStats({
    required this.averageLength,
    required this.shortestLength,
    required this.longestLength,
    required this.numberOfPeriods,
  });
}

/// 用户设置（锁屏、默认周期长度、提醒等）。
class CycleSettings {
  int defaultCycleLength;
  int defaultPeriodLength;
  bool usePinLock;
  String? pinCode;
  bool pinConfigured;
  String? pinSalt;
  String? pinHash;
  int? pinVersion;
  int pinFailedAttempts;
  int? pinLockedUntilEpochMs;
  bool reminderEnabled;
  int reminderDaysBefore;
  bool fertilityReminderEnabled;
  bool periodDayReminderEnabled;
  bool ovulationReminderEnabled;
  bool pmsReminderEnabled;
  bool dailyTipReminderEnabled;
  bool onboardingDone;
  String? username;
  double? heightCm;
  FlowRate? lastFlowRate;
  PainLevel? lastPainLevel;
  List<String> favoriteMythIds;
  List<String> customMoods;
  List<String> customSymptoms;
  bool privacyAccepted;
  Map<String, int> mythFeedback;

  CycleSettings({
    this.defaultCycleLength = 28,
    this.defaultPeriodLength = 5,
    this.usePinLock = true,
    this.pinCode,
    this.pinConfigured = false,
    this.pinSalt,
    this.pinHash,
    this.pinVersion,
    this.pinFailedAttempts = 0,
    this.pinLockedUntilEpochMs,
    this.reminderEnabled = true,
    this.reminderDaysBefore = 3,
    this.fertilityReminderEnabled = true,
    this.periodDayReminderEnabled = true,
    this.ovulationReminderEnabled = false,
    this.pmsReminderEnabled = false,
    this.dailyTipReminderEnabled = false,
    this.onboardingDone = false,
    this.username,
    this.heightCm,
    this.lastFlowRate,
    this.lastPainLevel,
    this.favoriteMythIds = const [],
    this.customMoods = const [],
    this.customSymptoms = const [],
    this.privacyAccepted = false,
    this.mythFeedback = const {},
  });

  /// 是否已设置 PIN。
  ///
  /// 新版凭据保存在系统安全存储中，由 `pinConfigured` 标记；
  /// 同时兼容旧版 Hive `pinHash` 与更早的明文 `pinCode`。
  bool get hasPin =>
      pinConfigured ||
      (pinHash?.isNotEmpty ?? false) ||
      (pinCode?.isNotEmpty ?? false);

  Map<String, dynamic> toJson() => {
    'defaultCycleLength': defaultCycleLength,
    'defaultPeriodLength': defaultPeriodLength,
    'usePinLock': usePinLock,
    'pinCode': pinCode,
    'pinConfigured': pinConfigured,
    'pinSalt': pinSalt,
    'pinHash': pinHash,
    'pinVersion': pinVersion,
    'pinFailedAttempts': pinFailedAttempts,
    'pinLockedUntilEpochMs': pinLockedUntilEpochMs,
    'reminderEnabled': reminderEnabled,
    'reminderDaysBefore': reminderDaysBefore,
    'fertilityReminderEnabled': fertilityReminderEnabled,
    'periodDayReminderEnabled': periodDayReminderEnabled,
    'ovulationReminderEnabled': ovulationReminderEnabled,
    'pmsReminderEnabled': pmsReminderEnabled,
    'dailyTipReminderEnabled': dailyTipReminderEnabled,
    'onboardingDone': onboardingDone,
    'username': username,
    'heightCm': heightCm,
    'lastFlowRate': lastFlowRate?.index,
    'lastPainLevel': lastPainLevel?.index,
    'favoriteMythIds': favoriteMythIds,
    'customMoods': customMoods,
    'customSymptoms': customSymptoms,
    'privacyAccepted': privacyAccepted,
    'mythFeedback': mythFeedback,
  };

  factory CycleSettings.fromJson(Map<String, dynamic> json) => CycleSettings(
    defaultCycleLength: json['defaultCycleLength'] as int? ?? 28,
    defaultPeriodLength: json['defaultPeriodLength'] as int? ?? 5,
    usePinLock: json['usePinLock'] as bool? ?? true,
    pinCode: json['pinCode'] as String?,
    pinConfigured: json['pinConfigured'] as bool? ?? false,
    pinSalt: json['pinSalt'] as String?,
    pinHash: json['pinHash'] as String?,
    pinVersion: (json['pinVersion'] as num?)?.toInt(),
    pinFailedAttempts: (json['pinFailedAttempts'] as num?)?.toInt() ?? 0,
    pinLockedUntilEpochMs: (json['pinLockedUntilEpochMs'] as num?)?.toInt(),
    reminderEnabled: json['reminderEnabled'] as bool? ?? true,
    reminderDaysBefore: json['reminderDaysBefore'] as int? ?? 3,
    fertilityReminderEnabled: json['fertilityReminderEnabled'] as bool? ?? true,
    periodDayReminderEnabled: json['periodDayReminderEnabled'] as bool? ?? true,
    ovulationReminderEnabled:
        json['ovulationReminderEnabled'] as bool? ?? false,
    pmsReminderEnabled: json['pmsReminderEnabled'] as bool? ?? false,
    dailyTipReminderEnabled: json['dailyTipReminderEnabled'] as bool? ?? false,
    onboardingDone: json['onboardingDone'] as bool? ?? false,
    username: json['username'] as String?,
    heightCm: (json['heightCm'] as num?)?.toDouble(),
    lastFlowRate: json['lastFlowRate'] == null
        ? null
        : FlowRate.values[json['lastFlowRate'] as int],
    lastPainLevel: json['lastPainLevel'] == null
        ? null
        : PainLevel.values[json['lastPainLevel'] as int],
    favoriteMythIds: ((json['favoriteMythIds'] as List<dynamic>?) ?? [])
        .map((e) => e as String)
        .toList(),
    customMoods: ((json['customMoods'] as List<dynamic>?) ?? [])
        .map((e) => e as String)
        .toList(),
    customSymptoms: ((json['customSymptoms'] as List<dynamic>?) ?? [])
        .map((e) => e as String)
        .toList(),
    privacyAccepted: json['privacyAccepted'] as bool? ?? false,
    mythFeedback: (json['mythFeedback'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, v as int),
    ),
  );
}

/// BMI 计算结果与分类（采用中国成人标准）。
class BmiResult {
  final double value;
  final String category;
  final Color color;

  BmiResult({required this.value, required this.category, required this.color});

  /// 根据身高(cm)与体重(kg)计算 BMI 并分类；数据不足时返回 null。
  static BmiResult? from(double? weightKg, double? heightCm) {
    if (weightKg == null || heightCm == null || heightCm <= 0) return null;
    final h = heightCm / 100;
    final v = weightKg / (h * h);
    final (category, color) = _classify(v);
    return BmiResult(value: v, category: category, color: color);
  }

  static (String, Color) _classify(double v) {
    if (v < 18.5) {
      return ('偏瘦', const Color(0xFF9DB4E8));
    } else if (v < 24) {
      return ('正常', const Color(0xFF7FB79A));
    } else if (v < 28) {
      return ('超重', const Color(0xFFF5B360));
    } else {
      return ('肥胖', const Color(0xFFE15F86));
    }
  }
}

/// 周期异常提醒条目。
class CycleAnomaly {
  final String id;
  final String title;
  final String detail;
  final bool serious;

  CycleAnomaly({
    required this.id,
    required this.title,
    required this.detail,
    this.serious = false,
  });
}
