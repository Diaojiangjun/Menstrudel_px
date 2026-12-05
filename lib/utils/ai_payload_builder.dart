/// 联网 payload 的唯一出口：脱敏白名单纯函数模块。
///
/// 设计约束（安全红线）：
/// - 本文件**不 import flutter/\*、不 import hive**，是纯 Dart，便于单测断言黑名单零命中。
/// - 内置标签白名单以 const 集合声明（与 Mood/Symptom/PainLevel 枚举 label 对齐），
///   `ai_payload_builder_test.dart` 会断言二者完全一致，防止枚举变更后漂移。
/// - 发送体只能由 [AiPayloadBuilder.build] 产出；[AiPayload.toJson] 与
///   [AiPayloadBuilder.preview] 展示同一份白名单数据，保证「预览即发送」。
///
/// 绝不上传（黑名单）：PIN/salt/hash/DEK/KEK、API Key、逐日日志（note/精确体重/
/// 具体日期）、昵称、自定义标签原文、备份/CSV/PDF 全文、设备标识与推送 token。
library;

import '../l10n/l10n.dart';

/// 内置标签 + 出现天数（仅标签文本与计数，不含日期）。
class TagCount {
  final String label;
  final int days;

  const TagCount({required this.label, required this.days});

  Map<String, dynamic> toJson() => {'label': label, 'days': days};
}

/// 已聚合的周期快照（纯值对象，由 AIService 从 CycleService 组装）。
///
/// 所有字段均为脱敏后的聚合值或枚举 key，不含任何逐日记录或身份信息。
class CycleSnapshot {
  final int averageCycleLength;
  final int shortestCycleLength;
  final int longestCycleLength;
  final int averagePeriodLength;
  final int cycleCount;
  final int daysUntilDue;

  /// 当前阶段枚举 key，如 'luteal'（非中文 label，避免自然语言歧义）。
  final String phaseKey;

  /// 当前阶段中文展示名，仅用于本地解读文案，不进 payload。
  final String phaseLabel;

  /// 症状/情绪/痛感的「标签 + 天数」聚合，可能含自定义标签，构建时会被过滤。
  final List<TagCount> symptoms;
  final List<TagCount> moods;
  final List<TagCount> pain;

  /// BMI 区间分类（如 '正常' / '偏瘦' / '未提供'），非精确体重。
  final String bmiBand;

  /// 该阶段有症状记录的总天数，供本地趋势叙述使用。
  final int symptomDays;

  const CycleSnapshot({
    this.averageCycleLength = 0,
    this.shortestCycleLength = 0,
    this.longestCycleLength = 0,
    this.averagePeriodLength = 0,
    this.cycleCount = 0,
    this.daysUntilDue = 0,
    this.phaseKey = 'unknown',
    this.phaseLabel = '未知',
    this.symptoms = const <TagCount>[],
    this.moods = const <TagCount>[],
    this.pain = const <TagCount>[],
    this.bmiBand = '未提供',
    this.symptomDays = 0,
  });

  /// 是否具备给出有意义本地解读的最小数据量。
  bool get hasEnoughData =>
      cycleCount >= 2 || symptoms.isNotEmpty || moods.isNotEmpty;
}

/// 脱敏后的联网请求负载。字段集合即白名单全集。
class AiPayload {
  final int schema;

  /// 周期聚合值（平均/最长/最短周期、平均经期、周期数），**不含任何日期**。
  final Map<String, dynamic> cycle;

  /// 当前阶段枚举 key。
  final String phase;

  /// 症状/情绪/痛感频率，label 必为内置标签。
  final List<TagCount> symptoms;
  final List<TagCount> moods;
  final List<TagCount> pain;

  /// BMI 区间分类，非精确体重。
  final String bmiBand;

  /// 用户当次主动输入的问题文本。
  final String question;

  const AiPayload({
    required this.schema,
    required this.cycle,
    required this.phase,
    required this.symptoms,
    required this.moods,
    required this.pain,
    required this.bmiBand,
    required this.question,
  });

  /// 实际发送的 JSON。字段集合与 [AiPayloadBuilder.preview] 完全一致。
  ///
  /// 仅标签文本 / BMI 区间按当前语言输出，字段名与结构保持不变。
  Map<String, dynamic> toJson() => {
    'schema': schema,
    'cycle': cycle,
    'phase': phase,
    'symptoms': _tagsJson(symptoms),
    'moods': _tagsJson(moods),
    'pain': _tagsJson(pain),
    'bmiBand': tr(bmiBand),
    'question': question,
  };

  static List<Map<String, dynamic>> _tagsJson(List<TagCount> tags) => tags
      .map((e) => TagCount(label: tr(e.label), days: e.days).toJson())
      .toList();

  /// 可读预览，内容与 [toJson] 同源，杜绝「看到的和发出的不一致」。
  String toPreviewText() => AiPayloadBuilder.preview(this);
}

class AiPayloadBuilder {
  AiPayloadBuilder._();

  /// payload 协议版本，便于服务端兼容演进。
  static const int schemaVersion = 1;

  /// 内置情绪标签白名单（对齐 Mood.values.label）。
  static const Set<String> builtinMoodLabels = <String>{
    '平静',
    '开心',
    '低落',
    '焦虑',
    '易怒',
    '疲惫',
    '敏感',
    '精力充沛',
  };

  /// 内置症状标签白名单（对齐 Symptom.values.label）。
  static const Set<String> builtinSymptomLabels = <String>{
    '乳房胀痛',
    '头痛',
    '痘痘',
    '腹胀',
    '乏力',
    '失眠',
    '食欲增加',
    '腰酸',
    '头晕',
    '恶心',
    '腹痛',
    '关节痛',
    '腹泻',
    '便秘',
    '潮热',
    '心悸',
    '水肿',
  };

  /// 内置痛感标签白名单（对齐 PainLevel.values.label）。
  static const Set<String> builtinPainLabels = <String>{
    '无痛',
    '轻微',
    '中度',
    '严重',
    '剧烈',
  };

  /// 仅放行 Mood / Symptom / PainLevel 的内置 label；自定义标签一律丢弃。
  static bool isBuiltinLabel(String label) =>
      builtinMoodLabels.contains(label) ||
      builtinSymptomLabels.contains(label) ||
      builtinPainLabels.contains(label);

  /// 构建脱敏 payload。所有联网请求的唯一合法出口。
  static AiPayload build(CycleSnapshot snapshot, String question) {
    return AiPayload(
      schema: schemaVersion,
      cycle: <String, dynamic>{
        'avgCycleLength': snapshot.averageCycleLength,
        'minCycleLength': snapshot.shortestCycleLength,
        'maxCycleLength': snapshot.longestCycleLength,
        'avgPeriodLength': snapshot.averagePeriodLength,
        'cycleCount': snapshot.cycleCount,
      },
      phase: snapshot.phaseKey,
      symptoms: _filter(snapshot.symptoms),
      moods: _filter(snapshot.moods),
      pain: _filter(snapshot.pain),
      bmiBand: snapshot.bmiBand,
      question: question,
    );
  }

  /// 过滤掉自定义标签，并去掉负数/异常天数，只保留 label + days。
  static List<TagCount> _filter(List<TagCount> source) {
    final seen = <String>{};
    final out = <TagCount>[];
    for (final item in source) {
      if (!isBuiltinLabel(item.label)) continue;
      if (!seen.add(item.label)) continue;
      out.add(TagCount(label: item.label, days: item.days < 0 ? 0 : item.days));
    }
    return out;
  }

  /// 中文可读预览。直接遍历 [AiPayload.toJson]，从机制上保证与发送体一致。
  static String preview(AiPayload payload) {
    final json = payload.toJson();
    final cycle = Map<String, dynamic>.from(json['cycle'] as Map);
    final buffer = StringBuffer()
      ..writeln(tr('本次将发送以下数据（仅为脱敏后的聚合信息）：'))
      ..writeln(tr(
        '· 周期统计：平均 {avg} 天 / 最短 {min} 天 / 最长 {max} 天 / '
        '平均经期 {period} 天 / 共 {count} 轮',
        {
          'avg': cycle['avgCycleLength'],
          'min': cycle['minCycleLength'],
          'max': cycle['maxCycleLength'],
          'period': cycle['avgPeriodLength'],
          'count': cycle['cycleCount'],
        },
      ))
      ..writeln(tr('· 当前阶段：{phase}', {'phase': json['phase']}))
      ..writeln(tr('· BMI 区间：{band}', {'band': json['bmiBand']}))
      ..writeln(tr('· 症状频率：{tags}', {'tags': _formatTags(json['symptoms'])}))
      ..writeln(tr('· 情绪频率：{tags}', {'tags': _formatTags(json['moods'])}))
      ..writeln(tr('· 痛感频率：{tags}', {'tags': _formatTags(json['pain'])}))
      ..writeln(tr('· 你的问题：{question}', {'question': json['question']}))
      ..writeln(tr('（不含具体日期、备注、精确体重、自定义标签原文或任何身份信息）'));
    return buffer.toString();
  }

  static String _formatTags(dynamic raw) {
    final list = (raw as List?) ?? const [];
    if (list.isEmpty) return tr('无');
    return list
        .map((e) {
          final map = Map<String, dynamic>.from(e as Map);
          return tr('{label} {days} 天', {
            'label': map['label'],
            'days': map['days'],
          });
        })
        .join(tr('、'));
  }
}
