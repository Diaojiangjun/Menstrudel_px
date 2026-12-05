import 'package:flutter/material.dart';
import '../utils/ai_payload_builder.dart';
import 'personalization.dart';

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

/// 宫颈粘液性状（备孕观察项，可选）。
enum CervicalMucus {
  dry,
  sticky,
  creamy,
  eggWhite;

  String get label {
    switch (this) {
      case CervicalMucus.dry:
        return '干爽';
      case CervicalMucus.sticky:
        return '粘稠';
      case CervicalMucus.creamy:
        return '乳状';
      case CervicalMucus.eggWhite:
        return '蛋清样';
    }
  }

  int get intValue => index;
}

/// 排卵试纸结果（可选）。
enum LhTest {
  negative,
  positive,
  peak;

  String get label {
    switch (this) {
      case LhTest.negative:
        return '阴性';
      case LhTest.positive:
        return '阳性';
      case LhTest.peak:
        return '强阳';
    }
  }

  int get intValue => index;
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
///
/// 新增项一律**追加在末尾**：旧数据可能存枚举下标，插队会导致历史记录错位。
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
  nausea, // 恶心
  abdominalPain, // 腹痛
  jointPain, // 关节痛
  diarrhea, // 腹泻
  constipation, // 便秘
  hotFlash, // 潮热
  palpitations, // 心悸
  edema; // 水肿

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
      case Symptom.abdominalPain:
        return '腹痛';
      case Symptom.jointPain:
        return '关节痛';
      case Symptom.diarrhea:
        return '腹泻';
      case Symptom.constipation:
        return '便秘';
      case Symptom.hotFlash:
        return '潮热';
      case Symptom.palpitations:
        return '心悸';
      case Symptom.edema:
        return '水肿';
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
      case Symptom.abdominalPain:
        return const Color(0xFFD96A8A);
      case Symptom.jointPain:
        return const Color(0xFFA98BC9);
      case Symptom.diarrhea:
        return const Color(0xFFE0A15D);
      case Symptom.constipation:
        return const Color(0xFF8FA6C9);
      case Symptom.hotFlash:
        return const Color(0xFFE5775D);
      case Symptom.palpitations:
        return const Color(0xFFC06A9B);
      case Symptom.edema:
        return const Color(0xFF7FA8B5);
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

/// 症状强度文案：0 无 / 1 轻 / 2 中 / 3 重。
String symptomIntensityLabel(int value) {
  switch (value.clamp(0, 3)) {
    case 0:
      return '无';
    case 1:
      return '轻';
    case 2:
      return '中';
    default:
      return '重';
  }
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

/// 使用模式：普通周期管理 / 备孕 / 避孕。
///
/// 同一套数据、三种视角；切换只影响首页与洞察的展示，不隐藏历史记录。
enum AppMode {
  normal,
  tryingToConceive,
  avoidingPregnancy;

  /// 中文名称。
  String get label {
    switch (this) {
      case AppMode.normal:
        return '普通';
      case AppMode.tryingToConceive:
        return '备孕';
      case AppMode.avoidingPregnancy:
        return '避孕';
    }
  }

  /// 一行说明（设置页副标题）。
  String get description {
    switch (this) {
      case AppMode.normal:
        return '只做周期管理与记录';
      case AppMode.tryingToConceive:
        return '高亮易孕窗口与排卵日，建议配合基础体温 / 排卵试纸';
      case AppMode.avoidingPregnancy:
        return '仅展示风险评估，不能替代任何避孕手段';
    }
  }

  /// 解析设置中的字符串键；未知值回落 [normal]，不抛异常。
  static AppMode parse(String? key) {
    for (final mode in AppMode.values) {
      if (mode.name == key) return mode;
    }
    return AppMode.normal;
  }
}

/// 避孕模式强制免责声明（首页 / 洞察 / 设置页共用同一文案）。
const String avoidingModeDisclaimer = '安全期避孕失败率较高，本预测不能替代任何避孕手段。';

/// 一天的日志记录。流量为 [FlowRate.none] 表示当天不在经期。
class DailyLog {
  final DateTime date;
  final FlowRate flow;
  final PainLevel painLevel;
  final Set<String> moods;
  final Set<String> symptoms;

  /// 症状强度：标签 → 1 轻 / 2 中 / 3 重；缺省视为 1。
  final Map<String, int> symptomIntensity;
  final double? weight;
  final String? note;

  /// 是否有血块（经期观察项）。
  final bool clots;

  /// 基础体温（℃，备孕观察项）。
  final double? bbt;

  /// 睡眠时长（小时）。
  final double? sleepHours;

  /// 宫颈粘液性状（备孕观察项）。
  final CervicalMucus? cervicalMucus;

  /// 排卵试纸结果（备孕观察项）。
  final LhTest? lhTest;

  final DateTime createdAt;

  DailyLog({
    required this.date,
    this.flow = FlowRate.none,
    this.painLevel = PainLevel.none,
    this.moods = const {},
    this.symptoms = const {},
    this.symptomIntensity = const {},
    this.weight,
    this.note,
    this.clots = false,
    this.bbt,
    this.sleepHours,
    this.cervicalMucus,
    this.lhTest,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPeriod => flow != FlowRate.none;

  /// 某症状的强度（1–3）；未记录强度时按「轻」处理。
  int intensityOf(String symptom) =>
      (symptomIntensity[symptom] ?? 1).clamp(0, 3);

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'flow': flow.intValue,
    'painLevel': painLevel.intValue,
    'moods': moods.toList(),
    'symptoms': symptoms.toList(),
    'symptomIntensity': symptomIntensity,
    'weight': weight,
    'note': note,
    'clots': clots,
    'bbt': bbt,
    'sleepHours': sleepHours,
    'cervicalMucus': cervicalMucus?.intValue,
    'lhTest': lhTest?.intValue,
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
    symptomIntensity: _safeIntMap(
      json,
      'symptomIntensity',
    ).map((k, v) => MapEntry(k, v.clamp(0, 3))),
    weight: (json['weight'] as num?)?.toDouble(),
    note: json['note'] as String?,
    clots: json['clots'] == true,
    bbt: (json['bbt'] as num?)?.toDouble(),
    sleepHours: (json['sleepHours'] as num?)?.toDouble(),
    cervicalMucus: _safeEnumByIndex<CervicalMucus>(
      CervicalMucus.values,
      json,
      'cervicalMucus',
    ),
    lhTest: _safeEnumByIndex<LhTest>(LhTest.values, json, 'lhTest'),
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

/// 排卵日的来源：算法预测 / 排卵试纸 / 基础体温。
enum OvulationSource {
  predicted,
  lhTest,
  bbt;

  /// 是否为真实记录推导（非纯预测）。
  bool get isObserved => this != OvulationSource.predicted;
}

/// 基于最近一次经期推算出的整轮周期（含各阶段关键日）。
class PredictedCycle {
  final DateTime menstruationStart;
  final DateTime follicularStart;
  final DateTime fertileWindowStart;
  final DateTime ovulationDay;
  final DateTime lutealStart;
  final DateTime nextPeriodStart;

  /// 排卵日的来源；默认纯预测。
  final OvulationSource ovulationSource;

  PredictedCycle({
    required this.menstruationStart,
    required this.follicularStart,
    required this.fertileWindowStart,
    required this.ovulationDay,
    required this.lutealStart,
    required this.nextPeriodStart,
    this.ovulationSource = OvulationSource.predicted,
  });

  /// 排卵日是否来自排卵试纸 / 基础体温记录。
  bool get isOvulationObserved => ovulationSource.isObserved;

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

/// 服药提醒（仅本地通知，不上传）。
class Medication {
  final String id;
  String name;
  String dose;
  int hour;
  int minute;
  bool enabled;

  Medication({
    required this.id,
    required this.name,
    this.dose = '',
    this.hour = 8,
    this.minute = 0,
    this.enabled = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dose': dose,
    'hour': hour,
    'minute': minute,
    'enabled': enabled,
  };

  factory Medication.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String? ?? '').trim();
    if (name.isEmpty) throw const FormatException('药品名称缺失');
    final rawId = json['id'];
    return Medication(
      id: rawId is String && rawId.trim().isNotEmpty
          ? rawId
          : DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      dose: json['dose'] is String ? (json['dose'] as String).trim() : '',
      hour: ((json['hour'] as num?)?.toInt() ?? 8).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
    );
  }
}

/// 安全读取服药提醒列表：单条坏数据只丢该条。
List<Medication> _safeMedicationList(Map<String, dynamic> json, String key) {
  try {
    final raw = json[key];
    if (raw is! List) return <Medication>[];
    final out = <Medication>[];
    for (final e in raw) {
      if (e is! Map) continue;
      try {
        out.add(Medication.fromJson(Map<String, dynamic>.from(e)));
      } catch (_) {
        // 单条坏数据只丢弃该条。
      }
    }
    return out;
  } catch (_) {
    return <Medication>[];
  }
}

/// 用户设置（锁屏、默认周期长度、提醒等）。
/// 单字段安全读取：类型不符时返回 null，由调用方回落到该字段的默认值。
///
/// 背景（QA 报告 D3）：`CycleSettings.fromJson` 早期对每个字段直接 `as int`，
/// 任何一个字段类型不符就抛异常 → `StorageService.getSettings()` 的 catch
/// 分支静默返回**全默认**对象 → 任何一次「读出来再整体写回」都会把用户
/// 的全部偏好清零（含头像）。改为**逐字段容错**后，坏字段只坏自己。
T? _safeField<T>(Map<String, dynamic> json, String key) {
  try {
    final value = json[key];
    if (value == null) return null;
    if (value is T) return value;
    if (T == int && value is num) return value.toInt() as T;
    if (T == double && value is num) return value.toDouble() as T;
    if (T == bool && value is String) {
      if (value == 'true') return true as T;
      if (value == 'false') return false as T;
    }
    if (T == String && (value is num || value is bool)) {
      return value.toString() as T;
    }
    return null;
  } catch (_) {
    return null;
  }
}

/// 安全读取字符串列表：元素非字符串时**丢弃坏元素**，保留其余。
List<String> _safeStringList(Map<String, dynamic> json, String key) {
  try {
    final raw = json[key];
    if (raw is! List) return const <String>[];
    return raw.whereType<String>().toList(growable: false);
  } catch (_) {
    return const <String>[];
  }
}

/// 安全读取 bool→Map：值非 bool 时丢弃该条目（其余保留）。
Map<String, bool> _safeBoolMap(Map<String, dynamic> json, String key) {
  try {
    final raw = json[key];
    if (raw is! Map) return const <String, bool>{};
    final out = <String, bool>{};
    raw.forEach((k, v) {
      if (k is String && v is bool) out[k] = v;
    });
    return out;
  } catch (_) {
    return const <String, bool>{};
  }
}

/// 安全读取 int→Map：值非 int 时丢弃该条目（其余保留）。
Map<String, int> _safeIntMap(Map<String, dynamic> json, String key) {
  try {
    final raw = json[key];
    if (raw is! Map) return const <String, int>{};
    final out = <String, int>{};
    raw.forEach((k, v) {
      if (k is String && v is int) out[k] = v;
    });
    return out;
  } catch (_) {
    return const <String, int>{};
  }
}

/// 安全读取枚举索引：类型不符或越界时返回 null（调用方回落默认）。
T? _safeEnumByIndex<T>(List<T> values, Map<String, dynamic> json, String key) {
  final index = _safeField<int>(json, key);
  if (index == null || index < 0 || index >= values.length) return null;
  return values[index];
}

class CycleSettings {
  int defaultCycleLength;
  int defaultPeriodLength;
  bool usePinLock;

  /// 是否允许用系统生物识别快速解锁（需先设置数字密码，PIN 始终可兜底）。
  bool biometricLockEnabled;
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

  /// 每日记录提醒：当天未记录时在设定时间提醒一次。
  bool logReminderEnabled;
  int logReminderHour;
  int logReminderMinute;

  /// 静默时段：开启后，落在该时段内的提醒顺延到结束时刻，避免夜间打扰。
  bool quietHoursEnabled;
  int quietStartHour;
  int quietEndHour;

  /// 用户选择「不再提示」的周期异常 id。
  List<String> dismissedAnomalyIds;

  /// 服药提醒列表（本地通知）。
  List<Medication> medications;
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

  // —— 本轮新增：主题与 AI 授权（均为非敏感项，可进备份；API Key 绝不在此类）——
  /// 'system' | 'light' | 'dark'，默认跟随系统。
  String themeMode;

  /// 联网授权总开关，默认 false（严格离线优先）。
  bool aiCloudEnabled;

  /// OpenAI 兼容端点，默认 DeepSeek。
  String aiBaseUrl;

  /// 使用的模型 id，默认 deepseek-chat。
  String aiModel;

  // —— 本轮新增：个性化偏好（均为非敏感项，可进备份）——

  /// 强调色键：'rose' | 'lavender' | 'periwinkle' | 'sage' | 'peach' | 'graphite'。
  String accentTheme;

  /// 字号档位键：'small' | 'standard' | 'large'。
  String fontScale;

  /// 形状档位键：'sharp' | 'standard' | 'round'。
  String shapeStyle;

  /// 首页模块开关，键见 [HomeModule]；周期卡恒为 true。
  Map<String, bool> homeModules;

  /// 使用模式键：'normal' | 'tryingToConceive' | 'avoidingPregnancy'。
  String appMode;

  /// 头像键，见 `AvatarCatalog`；null 表示未选择（展示默认头像）。
  String? avatarId;

  // —— 本轮新增：WebDAV 云同步（凭据密码不在此类，只存系统安全存储）——
  /// WebDAV 目录地址（不含文件名），例如 `https://dav.example.com/zhixu`。
  String webdavUrl;

  /// WebDAV 用户名；密码保存在系统安全存储。
  String webdavUsername;

  /// 上次成功上传 / 恢复的本地时间（epoch 毫秒）；null 表示从未同步。
  int? webdavLastSyncEpochMs;

  // —— 本轮新增：界面语言 ——
  /// 'system' | 'zh' | 'zh_TW' | 'en'，默认简体中文。
  String language;

  CycleSettings({
    this.defaultCycleLength = 28,
    this.defaultPeriodLength = 5,
    this.usePinLock = true,
    this.biometricLockEnabled = false,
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
    this.logReminderEnabled = false,
    this.logReminderHour = 21,
    this.logReminderMinute = 0,
    this.quietHoursEnabled = true,
    this.quietStartHour = 22,
    this.quietEndHour = 8,
    this.dismissedAnomalyIds = const [],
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
    this.themeMode = 'system',
    this.aiCloudEnabled = false,
    this.aiBaseUrl = 'https://api.deepseek.com/v1',
    this.aiModel = 'deepseek-chat',
    this.accentTheme = 'rose',
    this.fontScale = 'standard',
    this.shapeStyle = 'standard',
    this.homeModules = const {},
    this.appMode = 'normal',
    this.avatarId,
    this.webdavUrl = '',
    this.webdavUsername = '',
    this.webdavLastSyncEpochMs,
    this.language = 'zh',
    List<Medication>? medications,
  }) : medications = medications ?? <Medication>[];

  /// 归一化后的首页模块开关（周期卡恒为 true）。
  Map<String, bool> get normalizedHomeModules =>
      HomeModule.normalized(homeModules);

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
    'biometricLockEnabled': biometricLockEnabled,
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
    'logReminderEnabled': logReminderEnabled,
    'logReminderHour': logReminderHour,
    'logReminderMinute': logReminderMinute,
    'quietHoursEnabled': quietHoursEnabled,
    'quietStartHour': quietStartHour,
    'quietEndHour': quietEndHour,
    'dismissedAnomalyIds': dismissedAnomalyIds,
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
    'themeMode': themeMode,
    'aiCloudEnabled': aiCloudEnabled,
    'aiBaseUrl': aiBaseUrl,
    'aiModel': aiModel,
    'accentTheme': accentTheme,
    'fontScale': fontScale,
    'shapeStyle': shapeStyle,
    'homeModules': HomeModule.normalized(homeModules),
    'appMode': appMode,
    'medications': medications.map((m) => m.toJson()).toList(),
    'avatarId': avatarId,
    'webdavUrl': webdavUrl,
    'webdavUsername': webdavUsername,
    'webdavLastSyncEpochMs': webdavLastSyncEpochMs,
    'language': language,
  };

  /// 从 JSON 还原设置。
  ///
  /// **逐字段容错**：任何单个字段的类型不符 / 越界都只让**该字段**回落默认值，
  /// 绝不丢弃整份对象（否则一次坏字段就会清空用户的全部个性化偏好，见 QA 报告 D3）。
  factory CycleSettings.fromJson(Map<String, dynamic> json) {
    final s = CycleSettings();
    s.defaultCycleLength =
        _safeField<int>(json, 'defaultCycleLength') ?? s.defaultCycleLength;
    s.defaultPeriodLength =
        _safeField<int>(json, 'defaultPeriodLength') ?? s.defaultPeriodLength;
    s.usePinLock = _safeField<bool>(json, 'usePinLock') ?? s.usePinLock;
    s.biometricLockEnabled =
        _safeField<bool>(json, 'biometricLockEnabled') ??
        s.biometricLockEnabled;
    s.pinCode = _safeField<String>(json, 'pinCode');
    s.pinConfigured =
        _safeField<bool>(json, 'pinConfigured') ?? s.pinConfigured;
    s.pinSalt = _safeField<String>(json, 'pinSalt');
    s.pinHash = _safeField<String>(json, 'pinHash');
    s.pinVersion = _safeField<int>(json, 'pinVersion');
    s.pinFailedAttempts =
        _safeField<int>(json, 'pinFailedAttempts') ?? s.pinFailedAttempts;
    s.pinLockedUntilEpochMs = _safeField<int>(json, 'pinLockedUntilEpochMs');
    s.reminderEnabled =
        _safeField<bool>(json, 'reminderEnabled') ?? s.reminderEnabled;
    s.reminderDaysBefore =
        _safeField<int>(json, 'reminderDaysBefore') ?? s.reminderDaysBefore;
    s.fertilityReminderEnabled =
        _safeField<bool>(json, 'fertilityReminderEnabled') ??
        s.fertilityReminderEnabled;
    s.periodDayReminderEnabled =
        _safeField<bool>(json, 'periodDayReminderEnabled') ??
        s.periodDayReminderEnabled;
    s.ovulationReminderEnabled =
        _safeField<bool>(json, 'ovulationReminderEnabled') ??
        s.ovulationReminderEnabled;
    s.pmsReminderEnabled =
        _safeField<bool>(json, 'pmsReminderEnabled') ?? s.pmsReminderEnabled;
    s.dailyTipReminderEnabled =
        _safeField<bool>(json, 'dailyTipReminderEnabled') ??
        s.dailyTipReminderEnabled;
    s.logReminderEnabled =
        _safeField<bool>(json, 'logReminderEnabled') ?? s.logReminderEnabled;
    s.logReminderHour =
        _safeField<int>(json, 'logReminderHour') ?? s.logReminderHour;
    s.logReminderMinute =
        _safeField<int>(json, 'logReminderMinute') ?? s.logReminderMinute;
    s.quietHoursEnabled =
        _safeField<bool>(json, 'quietHoursEnabled') ?? s.quietHoursEnabled;
    s.quietStartHour =
        _safeField<int>(json, 'quietStartHour') ?? s.quietStartHour;
    s.quietEndHour = _safeField<int>(json, 'quietEndHour') ?? s.quietEndHour;
    s.dismissedAnomalyIds = _safeStringList(json, 'dismissedAnomalyIds');
    s.onboardingDone =
        _safeField<bool>(json, 'onboardingDone') ?? s.onboardingDone;
    s.username = _safeField<String>(json, 'username');
    s.heightCm = _safeField<double>(json, 'heightCm');
    s.lastFlowRate = _safeEnumByIndex<FlowRate>(
      FlowRate.values,
      json,
      'lastFlowRate',
    );
    s.lastPainLevel = _safeEnumByIndex<PainLevel>(
      PainLevel.values,
      json,
      'lastPainLevel',
    );
    s.favoriteMythIds = _safeStringList(json, 'favoriteMythIds');
    s.customMoods = _safeStringList(json, 'customMoods');
    s.customSymptoms = _safeStringList(json, 'customSymptoms');
    s.privacyAccepted =
        _safeField<bool>(json, 'privacyAccepted') ?? s.privacyAccepted;
    s.mythFeedback = _safeIntMap(json, 'mythFeedback');
    // 新字段带默认值：旧备份恢复后回落 system / false，绝不覆盖 PIN。
    s.themeMode = _safeField<String>(json, 'themeMode') ?? s.themeMode;
    s.aiCloudEnabled =
        _safeField<bool>(json, 'aiCloudEnabled') ?? s.aiCloudEnabled;
    s.aiBaseUrl = _safeField<String>(json, 'aiBaseUrl') ?? s.aiBaseUrl;
    s.aiModel = _safeField<String>(json, 'aiModel') ?? s.aiModel;
    // 个性化字段同样带默认值 + 容错：旧备份缺这 5 个键时全部回落默认，
    // 未知值不报错（由解析层 AccentTheme / FontScale / ShapeStyle 回落）。
    s.accentTheme = _safeField<String>(json, 'accentTheme') ?? s.accentTheme;
    s.fontScale = _safeField<String>(json, 'fontScale') ?? s.fontScale;
    s.shapeStyle = _safeField<String>(json, 'shapeStyle') ?? s.shapeStyle;
    s.homeModules = HomeModule.normalized(_safeBoolMap(json, 'homeModules'));
    s.appMode = _safeField<String>(json, 'appMode') ?? s.appMode;
    s.medications = _safeMedicationList(json, 'medications');
    s.avatarId = _safeField<String>(json, 'avatarId');
    // WebDAV：地址 / 用户名可进备份；密码只存系统安全存储，绝不写入 JSON。
    s.webdavUrl = _safeField<String>(json, 'webdavUrl') ?? s.webdavUrl;
    s.webdavUsername =
        _safeField<String>(json, 'webdavUsername') ?? s.webdavUsername;
    s.webdavLastSyncEpochMs = _safeField<int>(json, 'webdavLastSyncEpochMs');
    s.language = _safeField<String>(json, 'language') ?? s.language;
    return s;
  }
}

/// 增强预测结果的置信度等级。
enum PredictionConfidence { high, medium, low }

/// 保守增强后的下次经期预测结果。
///
/// 与旧 [PeriodPredictionResult] 并行存在：失败时 UI 回退旧 prediction。
/// [rangeStartOffset] / [rangeEndOffset] 为相对预测首日的可能区间（天）。
class EnhancedPredictionResult {
  final DateTime estimatedStartDate;
  final DateTime estimatedEndDate;
  final int daysUntilDue;
  final int averageCycleLength;
  final int rangeStartOffset;
  final int rangeEndOffset;
  final String confidence;
  final int basisCount;
  final String explanation;

  EnhancedPredictionResult({
    required this.estimatedStartDate,
    required this.estimatedEndDate,
    required this.daysUntilDue,
    required this.averageCycleLength,
    required this.rangeStartOffset,
    required this.rangeEndOffset,
    required this.confidence,
    required this.basisCount,
    required this.explanation,
  });
}

/// 症状「历史高发阶段」提示，仅作趋势描述，非医学预测。
class SymptomTrendHint {
  final CyclePhase phase;
  final String symptomLabel;
  final int days;
  final int totalSymptomDays;
  final String disclaimer;

  SymptomTrendHint({
    required this.phase,
    required this.symptomLabel,
    required this.days,
    required this.totalSymptomDays,
    required this.disclaimer,
  });
}

/// AI 回答来源：本地规则解读 / 云端 LLM。
enum AiSource { local, cloud }

/// 一条 AI 对话消息（仅存在于内存会话，不落盘）。
class ChatMessage {
  final String role;
  final String content;
  final DateTime at;

  ChatMessage({required this.role, required this.content, DateTime? at})
    : at = at ?? DateTime.now();
}

/// AI 内存会话：退出 AI 页面时 [clear] 由 AIService 调用。
class AiSession {
  final List<ChatMessage> messages = <ChatMessage>[];

  bool get isEmpty => messages.isEmpty;

  void add(ChatMessage msg) => messages.add(msg);

  void clear() => messages.clear();
}

/// AI 问答结果。
///
/// [degradedReason] 非空表示云端调用失败已降级为本地版；[isPreview] 表示
/// 本次仅产出脱敏预览、尚未发起任何网络请求，UI 据此弹出二次确认。
class AiResult {
  final AiSource source;
  final String text;
  final String disclaimer;
  final String? degradedReason;
  final bool isPreview;

  /// [isPreview] 时携带待确认的脱敏负载，供授权弹窗展示「本次将发送的数据」。
  final AiPayload? previewPayload;

  AiResult({
    required this.source,
    required this.text,
    required this.disclaimer,
    this.degradedReason,
    this.isPreview = false,
    this.previewPayload,
  });

  bool get isDegraded => degradedReason != null;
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

/// 周期异常 / 健康提醒统一免责声明（文案层不再重复拼接）。
const String anomalyDisclaimer = '仅供参考，不构成医疗诊断。';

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
