import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../models/cycle_models.dart';
import '../utils/ai_payload_builder.dart';
import '../utils/insight_aggregator.dart';

/// 智能分析条目的重要程度。
enum AiAnalysisLevel {
  /// 趋势平稳 / 正向。
  good,

  /// 中性补充信息。
  info,

  /// 建议留意。
  watch,

  /// 建议关注并考虑就医。
  alert,
}

/// 一条智能分析结论。
class AiAnalysisSection {
  final String id;
  final String title;
  final String body;
  final AiAnalysisLevel level;
  final List<String> chips;

  const AiAnalysisSection({
    required this.id,
    required this.title,
    required this.body,
    required this.level,
    this.chips = const <String>[],
  });
}

/// 智能分析的输入（全部为聚合值，不含逐日记录 / 日期 / 备注）。
class AiAnalysisInput {
  final int recordedDays;
  final int cycleCount;
  final int averageCycleLength;
  final int shortestCycleLength;
  final int longestCycleLength;
  final int averagePeriodLength;
  final int daysUntilDue;
  final CyclePhase phase;
  final int symptomDays;
  final List<TagCount> symptoms;
  final List<TagCount> moods;
  final List<TagCount> pain;
  final List<PhaseSymptomStat> phaseSymptoms;
  final List<CycleAnomaly> anomalies;
  final double? averageSleepHours;
  final double? averageBbt;

  /// 已结束周期长度（按首日升序），用于近期 / 早期趋势对比。
  final List<CycleComparison> cycleComparisons;

  /// 有症状记录日的平均睡眠（小时）。
  final double? sleepOnSymptomDays;

  /// 无症状记录日的平均睡眠（小时）。
  final double? sleepOnOtherDays;

  /// 记录到低落 / 焦虑 / 易怒情绪的天数。
  final int lowMoodDays;

  /// 记录到中度及以上痛感的天数。
  final int highPainDays;

  /// 同时出现中重度痛感与低落 / 焦虑 / 易怒的天数。
  final int highPainLowMoodDays;

  const AiAnalysisInput({
    this.recordedDays = 0,
    this.cycleCount = 0,
    this.averageCycleLength = 0,
    this.shortestCycleLength = 0,
    this.longestCycleLength = 0,
    this.averagePeriodLength = 0,
    this.daysUntilDue = 0,
    this.phase = CyclePhase.unknown,
    this.symptomDays = 0,
    this.symptoms = const <TagCount>[],
    this.moods = const <TagCount>[],
    this.pain = const <TagCount>[],
    this.phaseSymptoms = const <PhaseSymptomStat>[],
    this.anomalies = const <CycleAnomaly>[],
    this.averageSleepHours,
    this.averageBbt,
    this.cycleComparisons = const <CycleComparison>[],
    this.sleepOnSymptomDays,
    this.sleepOnOtherDays,
    this.lowMoodDays = 0,
    this.highPainDays = 0,
    this.highPainLowMoodDays = 0,
  });

  /// 是否具备给出有意义分析的最小数据量。
  bool get hasEnoughData =>
      cycleCount >= 2 || symptoms.isNotEmpty || moods.isNotEmpty;
}

/// 一次智能分析的完整结果（只存在于内存，不落盘）。
class AiAnalysisReport {
  final List<AiAnalysisSection> sections;
  final String summary;
  final String confidenceLabel;
  final String disclaimer;
  final bool hasEnoughData;
  final int recordedDays;
  final DateTime generatedAt;

  const AiAnalysisReport({
    required this.sections,
    required this.summary,
    required this.confidenceLabel,
    required this.disclaimer,
    required this.hasEnoughData,
    required this.recordedDays,
    required this.generatedAt,
  });
}

/// 本地智能分析引擎（纯规则、零网络）。
///
/// 输入仅为聚合值；输出结构化结论 + 等级 + 免责声明。
/// 数据不足时诚实返回空态，不编造数字。
class AiAnalysisEngine {
  AiAnalysisEngine._();

  static const Set<String> _highPainLabels = <String>{'中度', '严重', '剧烈'};

  static String get _disclaimer => tr('以上分析基于你的历史记录自动生成，仅供健康参考，不构成医疗诊断或治疗建议。');

  static AiAnalysisReport analyze(AiAnalysisInput input, {DateTime? now}) {
    final generatedAt = now ?? DateTime.now();
    if (!input.hasEnoughData) {
      return AiAnalysisReport(
        sections: <AiAnalysisSection>[
          AiAnalysisSection(
            id: 'empty',
            title: tr('数据还不足'),
            body: tr('连续记录至少两个完整周期后，这里会生成更可靠的分析；先从记录今天的状态开始吧。'),
            level: AiAnalysisLevel.info,
            chips: <String>[
              tr('已记录 {n} 天', {'n': input.recordedDays}),
            ],
          ),
        ],
        summary: tr('记录还不足以生成可靠分析，建议先积累至少两个完整周期。'),
        confidenceLabel: tr('数据不足'),
        disclaimer: _disclaimer,
        hasEnoughData: false,
        recordedDays: input.recordedDays,
        generatedAt: generatedAt,
      );
    }

    final sections = <AiAnalysisSection>[];
    void add(AiAnalysisSection? section) {
      if (section != null) sections.add(section);
    }

    add(_regularity(input));
    add(_cycleTrend(input));
    add(_phaseSymptoms(input));
    add(_moodPain(input));
    add(_sleepSymptoms(input));
    add(_lifestyle(input));
    sections.add(_concerns(input));

    return AiAnalysisReport(
      sections: sections,
      summary: _summary(input, sections),
      confidenceLabel: _confidence(input),
      disclaimer: _disclaimer,
      hasEnoughData: true,
      recordedDays: input.recordedDays,
      generatedAt: generatedAt,
    );
  }

  static AiAnalysisSection? _regularity(AiAnalysisInput input) {
    if (input.cycleCount < 2 || input.averageCycleLength <= 0) return null;
    final spread = (input.longestCycleLength - input.shortestCycleLength).clamp(
      0,
      999,
    );
    final level = spread <= 7
        ? AiAnalysisLevel.good
        : spread <= 14
        ? AiAnalysisLevel.watch
        : AiAnalysisLevel.alert;

    final buffer = StringBuffer();
    if (level == AiAnalysisLevel.good) {
      buffer.write(
        tr('最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，整体比较规律。', {
          'count': input.cycleCount,
          'avg': input.averageCycleLength,
          'spread': spread,
        }),
      );
    } else if (level == AiAnalysisLevel.watch) {
      buffer.write(
        tr('最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，存在一定波动，建议继续记录观察。', {
          'count': input.cycleCount,
          'avg': input.averageCycleLength,
          'spread': spread,
        }),
      );
    } else {
      buffer.write(
        tr('最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，波动偏大；如持续不规律，建议咨询医生。', {
          'count': input.cycleCount,
          'avg': input.averageCycleLength,
          'spread': spread,
        }),
      );
    }

    if (input.daysUntilDue > 0) {
      buffer.write(tr('预计下次经期约在 {days} 天后。', {'days': input.daysUntilDue}));
    } else if (input.daysUntilDue < 0) {
      buffer.write(
        tr('按记录推算，经期可能已延迟约 {days} 天。', {'days': input.daysUntilDue.abs()}),
      );
    } else {
      buffer.write(tr('今天接近预计经期。'));
    }

    return AiAnalysisSection(
      id: 'regularity',
      title: tr('周期规律'),
      body: buffer.toString(),
      level: level,
      chips: <String>[
        tr('平均 {avg} 天', {'avg': input.averageCycleLength}),
        tr('波动 {spread} 天', {'spread': spread}),
        if (input.averagePeriodLength > 0)
          tr('平均经期 {period} 天', {'period': input.averagePeriodLength}),
      ],
    );
  }

  /// 近期周期与更早周期的均值对比（至少 4 个已结束周期）。
  static AiAnalysisSection? _cycleTrend(AiAnalysisInput input) {
    final comparisons = List<CycleComparison>.from(input.cycleComparisons)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    if (comparisons.length < 4) return null;
    final mid = comparisons.length ~/ 2;
    final earlier = comparisons.sublist(0, mid);
    final recent = comparisons.sublist(mid);
    int avgOf(List<CycleComparison> list) {
      final total = list.fold<int>(0, (sum, c) => sum + c.length);
      return total ~/ list.length;
    }

    final earlierAvg = avgOf(earlier);
    final recentAvg = avgOf(recent);
    final diff = (recentAvg - earlierAvg).abs();
    final level = diff >= 3 ? AiAnalysisLevel.watch : AiAnalysisLevel.good;

    final body = level == AiAnalysisLevel.watch
        ? tr(
            '最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，相差约 {diff} 天，建议继续观察周期变化。',
            {
              'n': recent.length,
              'm': earlier.length,
              'recent': recentAvg,
              'earlier': earlierAvg,
              'diff': diff,
            },
          )
        : tr('最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，整体基本一致。', {
            'n': recent.length,
            'm': earlier.length,
            'recent': recentAvg,
            'earlier': earlierAvg,
          });

    return AiAnalysisSection(
      id: 'cycle-trend',
      title: tr('周期趋势'),
      body: body,
      level: level,
      chips: <String>[
        tr('近期 {n} 天', {'n': recentAvg}),
        tr('此前 {n} 天', {'n': earlierAvg}),
      ],
    );
  }

  static AiAnalysisSection? _phaseSymptoms(AiAnalysisInput input) {
    final candidates = input.phaseSymptoms
        .where((p) => p.counts.isNotEmpty)
        .toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final byDays = b.symptomDays.compareTo(a.symptomDays);
      if (byDays != 0) return byDays;
      return b.total.compareTo(a.total);
    });
    final top = candidates.first;
    final entries = top.counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final picked = entries.take(2).toList();
    final sep = L10n.isEnglish ? ', ' : '、';
    final list = picked
        .map(
          (e) => tr('{label}（{days} 天）', {'label': tr(e.key), 'days': e.value}),
        )
        .join(sep);

    return AiAnalysisSection(
      id: 'phase-symptoms',
      title: tr('症状与阶段'),
      body: tr('在「{phase}」阶段，你记录较多的症状是 {list}。这是历史记录中的共现趋势，不代表确定因果。', {
        'phase': top.phase.l10nLabel,
        'list': list,
      }),
      level: AiAnalysisLevel.info,
      chips: <String>[top.phase.l10nLabel, ...picked.map((e) => tr(e.key))],
    );
  }

  static AiAnalysisSection? _moodPain(AiAnalysisInput input) {
    final hasMood = input.moods.isNotEmpty;
    final hasPain = input.pain.isNotEmpty;
    if (!hasMood && !hasPain) return null;

    final parts = <String>[];
    final chips = <String>[];
    TagCount? topMood;
    var highPainDays = 0;
    var totalPainDays = 0;

    if (hasMood) {
      final moods = List<TagCount>.from(input.moods)
        ..sort((a, b) => b.days.compareTo(a.days));
      topMood = moods.first;
      parts.add(
        tr('出现较多的情绪是「{mood}」（{days} 天）。', {
          'mood': tr(topMood.label),
          'days': topMood.days,
        }),
      );
      chips.add(tr(topMood.label));
    }

    if (hasPain) {
      for (final pain in input.pain) {
        totalPainDays += pain.days;
        if (_highPainLabels.contains(pain.label)) {
          highPainDays += pain.days;
        }
      }
      final effectiveHighPain = highPainDays > 0
          ? highPainDays
          : input.highPainDays;
      if (effectiveHighPain >= 3) {
        parts.add(
          tr('有 {days} 天记录到中度及以上痛感；如果痛感影响日常生活，建议咨询医生。', {
            'days': effectiveHighPain,
          }),
        );
      } else if (totalPainDays > 0) {
        parts.add(tr('痛感记录以轻度为主，继续观察即可。'));
      }
      chips.add(tr('中重度痛感 {days} 天', {'days': effectiveHighPain}));

      // 痛感 × 情绪共现：仅描述记录中的同现趋势，不推断因果。
      if (input.highPainLowMoodDays >= 2 && input.highPainDays > 0) {
        final pct = (input.highPainLowMoodDays * 100 / input.highPainDays)
            .round()
            .clamp(0, 100);
        parts.add(
          tr(
            '其中 {n} 天同时记录到中度及以上痛感与低落/焦虑/易怒情绪，占高痛感日的 {pct}%。共现不代表因果，可留意两者是否相互影响。',
            {'n': input.highPainLowMoodDays, 'pct': pct},
          ),
        );
        chips.add(tr('痛感+情绪低落 {n} 天', {'n': input.highPainLowMoodDays}));
        return AiAnalysisSection(
          id: 'mood-pain',
          title: tr('情绪与痛感'),
          body: parts.join(L10n.isEnglish ? ' ' : ''),
          level: AiAnalysisLevel.watch,
          chips: chips,
        );
      }
    }

    return AiAnalysisSection(
      id: 'mood-pain',
      title: tr('情绪与痛感'),
      body: parts.join(L10n.isEnglish ? ' ' : ''),
      level: highPainDays >= 3 ? AiAnalysisLevel.watch : AiAnalysisLevel.good,
      chips: chips,
    );
  }

  /// 睡眠 × 症状关联：比较有症状日与无症状日的平均睡眠。
  static AiAnalysisSection? _sleepSymptoms(AiAnalysisInput input) {
    final onSymptom = input.sleepOnSymptomDays;
    final onOther = input.sleepOnOtherDays;
    if (onSymptom == null || onOther == null) return null;

    final symptomHours = onSymptom.toStringAsFixed(1);
    final otherHours = onOther.toStringAsFixed(1);
    final diffText = (onOther - onSymptom).abs().toStringAsFixed(1);
    final level = onSymptom < onOther - 0.5
        ? AiAnalysisLevel.watch
        : AiAnalysisLevel.info;

    final body = level == AiAnalysisLevel.watch
        ? tr(
            '有症状的日子平均睡眠 {a} 小时，无症状日 {b} 小时，相差约 {diff} 小时；睡眠不足可能放大不适感，建议优先保证睡眠。',
            {'a': symptomHours, 'b': otherHours, 'diff': diffText},
          )
        : tr('有症状日平均睡眠 {a} 小时，无症状日 {b} 小时；暂未发现睡眠不足与症状加重的明显关联。', {
            'a': symptomHours,
            'b': otherHours,
          });

    return AiAnalysisSection(
      id: 'sleep-symptoms',
      title: tr('睡眠与症状'),
      body: body,
      level: level,
      chips: <String>[
        tr('有症状日 {a} 小时', {'a': symptomHours}),
        tr('无症状日 {b} 小时', {'b': otherHours}),
      ],
    );
  }

  static AiAnalysisSection? _lifestyle(AiAnalysisInput input) {
    final sleep = input.averageSleepHours;
    final bbt = input.averageBbt;
    if (sleep == null && bbt == null) return null;

    final parts = <String>[];
    final chips = <String>[];
    var level = AiAnalysisLevel.info;

    if (sleep != null) {
      final hours = sleep.toStringAsFixed(1);
      if (sleep < 6.5) {
        level = AiAnalysisLevel.watch;
        parts.add(
          tr('平均睡眠约 {hours} 小时，偏少；睡眠不足可能影响情绪与周期稳定，建议尽量保证 7–8 小时。', {
            'hours': hours,
          }),
        );
      } else if (sleep > 9) {
        parts.add(tr('平均睡眠约 {hours} 小时，偏多；如长期嗜睡并伴随乏力，可以留意。', {'hours': hours}));
      } else {
        level = AiAnalysisLevel.good;
        parts.add(tr('平均睡眠约 {hours} 小时，处于较合适范围。', {'hours': hours}));
      }
      chips.add(tr('睡眠 {hours} 小时', {'hours': hours}));
    }

    if (bbt != null && bbt > 34 && bbt < 39) {
      final value = bbt.toStringAsFixed(2);
      parts.add(tr('基础体温均值约 {bbt} ℃，可用于观察排卵后的升温趋势。', {'bbt': value}));
      chips.add(tr('基础体温 {bbt} ℃', {'bbt': value}));
    }

    return AiAnalysisSection(
      id: 'lifestyle',
      title: tr('生活方式'),
      body: parts.join(L10n.isEnglish ? ' ' : ''),
      level: level,
      chips: chips,
    );
  }

  static AiAnalysisSection _concerns(AiAnalysisInput input) {
    if (input.anomalies.isEmpty) {
      return AiAnalysisSection(
        id: 'concerns',
        title: tr('健康提醒'),
        body: tr('本次分析未发现明显的周期异常信号，继续保持记录即可。'),
        level: AiAnalysisLevel.good,
        chips: <String>[tr('暂无异常提示')],
      );
    }
    final top = input.anomalies.take(2).toList();
    final body = top.map((a) => '· ${a.title}：${a.detail}').join('\n');
    final serious = input.anomalies.any((a) => a.serious);
    return AiAnalysisSection(
      id: 'concerns',
      title: tr('健康提醒'),
      body: body,
      level: serious ? AiAnalysisLevel.alert : AiAnalysisLevel.watch,
      chips: <String>[
        tr('{n} 条提醒', {'n': input.anomalies.length}),
      ],
    );
  }

  static String _summary(
    AiAnalysisInput input,
    List<AiAnalysisSection> sections,
  ) {
    final level = _maxLevel(sections);
    final String finding;
    if (input.cycleCount >= 2 && input.averageCycleLength > 0) {
      final spread = input.longestCycleLength - input.shortestCycleLength;
      if (spread <= 7) {
        finding = tr('周期整体规律');
      } else if (spread <= 14) {
        finding = tr('周期有一定波动');
      } else {
        finding = tr('周期波动偏大');
      }
    } else if (input.symptoms.isNotEmpty) {
      finding = tr('症状记录是当前最值得关注的信息');
    } else {
      finding = tr('记录仍在积累');
    }

    final suggestion = switch (level) {
      AiAnalysisLevel.alert => tr('建议关注异常提示，必要时咨询医生。'),
      AiAnalysisLevel.watch => tr('建议继续记录并留意变化。'),
      _ => tr('整体趋势平稳，继续保持记录。'),
    };

    return tr('基于 {days} 天记录与 {cycles} 轮周期：{finding} {suggestion}', {
      'days': input.recordedDays,
      'cycles': input.cycleCount,
      'finding': finding,
      'suggestion': suggestion,
    });
  }

  static String _confidence(AiAnalysisInput input) {
    if (input.cycleCount >= 6) return tr('较高');
    if (input.cycleCount >= 2) return tr('一般');
    return tr('较低');
  }

  static AiAnalysisLevel _maxLevel(List<AiAnalysisSection> sections) {
    var max = AiAnalysisLevel.good;
    for (final s in sections) {
      if (_levelWeight(s.level) > _levelWeight(max)) max = s.level;
    }
    return max;
  }

  static int _levelWeight(AiAnalysisLevel level) {
    switch (level) {
      case AiAnalysisLevel.good:
        return 0;
      case AiAnalysisLevel.info:
        return 1;
      case AiAnalysisLevel.watch:
        return 2;
      case AiAnalysisLevel.alert:
        return 3;
    }
  }
}
