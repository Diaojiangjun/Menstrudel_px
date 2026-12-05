import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/l10n/l10n.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/ai_analysis_engine.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';
import 'package:menstrudel/utils/insight_aggregator.dart';

AiAnalysisInput _input({
  int recordedDays = 90,
  int cycleCount = 6,
  int averageCycleLength = 28,
  int shortestCycleLength = 27,
  int longestCycleLength = 29,
  int averagePeriodLength = 5,
  int daysUntilDue = 4,
  int symptomDays = 8,
  List<TagCount>? symptoms,
  List<TagCount>? moods,
  List<TagCount>? pain,
  List<PhaseSymptomStat>? phaseSymptoms,
  List<CycleAnomaly>? anomalies,
  double? averageSleepHours = 7.5,
  double? averageBbt,
  List<CycleComparison>? cycleComparisons,
  double? sleepOnSymptomDays,
  double? sleepOnOtherDays,
  int lowMoodDays = 0,
  int highPainDays = 0,
  int highPainLowMoodDays = 0,
}) {
  return AiAnalysisInput(
    recordedDays: recordedDays,
    cycleCount: cycleCount,
    averageCycleLength: averageCycleLength,
    shortestCycleLength: shortestCycleLength,
    longestCycleLength: longestCycleLength,
    averagePeriodLength: averagePeriodLength,
    daysUntilDue: daysUntilDue,
    phase: CyclePhase.luteal,
    symptomDays: symptomDays,
    symptoms:
        symptoms ??
        <TagCount>[
          const TagCount(label: '腹胀', days: 6),
          const TagCount(label: '头痛', days: 3),
        ],
    moods: moods ?? <TagCount>[const TagCount(label: '焦虑', days: 5)],
    pain: pain ?? <TagCount>[const TagCount(label: '轻微', days: 4)],
    phaseSymptoms:
        phaseSymptoms ??
        <PhaseSymptomStat>[
          PhaseSymptomStat(
            phase: CyclePhase.luteal,
            counts: const <String, int>{'腹胀': 6, '头痛': 3},
            symptomDays: 8,
          ),
        ],
    anomalies: anomalies ?? const <CycleAnomaly>[],
    averageSleepHours: averageSleepHours,
    averageBbt: averageBbt,
    cycleComparisons: cycleComparisons ?? const <CycleComparison>[],
    sleepOnSymptomDays: sleepOnSymptomDays,
    sleepOnOtherDays: sleepOnOtherDays,
    lowMoodDays: lowMoodDays,
    highPainDays: highPainDays,
    highPainLowMoodDays: highPainLowMoodDays,
  );
}

AiAnalysisSection? _section(AiAnalysisReport report, String id) {
  for (final section in report.sections) {
    if (section.id == id) return section;
  }
  return null;
}

void main() {
  tearDown(() => L10n.apply('zh'));

  test('数据不足时诚实空态，不编造周期数字', () {
    final report = AiAnalysisEngine.analyze(
      const AiAnalysisInput(recordedDays: 3),
    );
    expect(report.hasEnoughData, isFalse);
    expect(report.sections, hasLength(1));
    expect(report.sections.single.title, contains('数据还不足'));
    expect(report.summary, contains('不足以生成可靠分析'));
    expect(report.confidenceLabel, '数据不足');
    expect(report.disclaimer, isNotEmpty);
  });

  test('规律周期：良好等级 + 平均/波动/预测文案', () {
    final report = AiAnalysisEngine.analyze(_input());
    final section = _section(report, 'regularity');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.good);
    expect(section.body, contains('28 天'));
    expect(section.body, contains('2 天'));
    expect(section.body, contains('预计下次经期约在 4 天后'));
    expect(section.chips, contains('平均 28 天'));
    expect(section.chips, contains('波动 2 天'));
    expect(report.summary, contains('周期整体规律'));
    expect(report.confidenceLabel, '较高');
  });

  test('波动偏大：提醒等级，摘要提示咨询医生', () {
    final report = AiAnalysisEngine.analyze(
      _input(shortestCycleLength: 21, longestCycleLength: 40, cycleCount: 4),
    );
    final section = _section(report, 'regularity');
    expect(section!.level, AiAnalysisLevel.alert);
    expect(section.body, contains('波动偏大'));
    expect(report.summary, contains('周期波动偏大'));
    expect(report.summary, contains('咨询医生'));
    expect(report.confidenceLabel, '一般');
  });

  test('症状与阶段：取记录最多的阶段与高频症状，并保留非因果说明', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        phaseSymptoms: <PhaseSymptomStat>[
          PhaseSymptomStat(
            phase: CyclePhase.luteal,
            counts: const <String, int>{'腹胀': 6, '头痛': 3},
            symptomDays: 9,
          ),
          PhaseSymptomStat(
            phase: CyclePhase.menstruation,
            counts: const <String, int>{'腹痛': 2},
            symptomDays: 2,
          ),
        ],
      ),
    );
    final section = _section(report, 'phase-symptoms');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.info);
    expect(section.body, contains('黄体期'));
    expect(section.body, contains('腹胀'));
    expect(section.body, contains('不代表确定因果'));
    expect(section.chips, containsAll(<String>['黄体期', '腹胀', '头痛']));
  });

  test('中重度痛感 ≥ 3 天：情绪与痛感进入留意等级', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        pain: <TagCount>[
          const TagCount(label: '中度', days: 3),
          const TagCount(label: '轻微', days: 2),
        ],
      ),
    );
    final section = _section(report, 'mood-pain');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.watch);
    expect(section.body, contains('中度及以上痛感'));
    expect(section.chips, contains('中重度痛感 3 天'));
  });

  test('睡眠不足：生活方式提醒，附带睡眠与 BBT 数值', () {
    final report = AiAnalysisEngine.analyze(
      _input(averageSleepHours: 5.5, averageBbt: 36.5),
    );
    final section = _section(report, 'lifestyle');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.watch);
    expect(section.body, contains('5.5 小时'));
    expect(section.body, contains('偏少'));
    expect(section.body, contains('36.50'));
    expect(section.chips, contains('睡眠 5.5 小时'));
    expect(section.chips, contains('基础体温 36.50 ℃'));
  });

  test('存在异常：健康提醒展示异常内容并按严重度升级', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        anomalies: <CycleAnomaly>[
          CycleAnomaly(
            id: 'cycle-long',
            title: '周期偏长',
            detail: '最长周期 40 天（正常 21–35 天）。',
            serious: true,
          ),
        ],
      ),
    );
    final section = _section(report, 'concerns');
    expect(section!.level, AiAnalysisLevel.alert);
    expect(section.body, contains('周期偏长'));
    expect(section.body, contains('40 天'));
    expect(section.chips, contains('1 条提醒'));
    expect(report.summary, contains('关注异常提示'));
  });

  test('无异常：健康提醒为平稳等级', () {
    final report = AiAnalysisEngine.analyze(_input());
    final section = _section(report, 'concerns');
    expect(section!.level, AiAnalysisLevel.good);
    expect(section.body, contains('未发现明显的周期异常信号'));
    expect(section.chips, contains('暂无异常提示'));
  });

  test('周期趋势：近期与早期均值相差 ≥3 天时进入留意', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        cycleComparisons: <CycleComparison>[
          CycleComparison(startDate: DateTime(2026, 1, 1), length: 27),
          CycleComparison(startDate: DateTime(2026, 1, 29), length: 28),
          CycleComparison(startDate: DateTime(2026, 2, 27), length: 31),
          CycleComparison(startDate: DateTime(2026, 3, 29), length: 32),
        ],
      ),
    );
    final section = _section(report, 'cycle-trend');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.watch);
    expect(section.body, contains('31'));
    expect(section.body, contains('27'));
    expect(section.body, contains('4'));
    expect(section.chips, contains('近期 31 天'));
    expect(section.chips, contains('此前 27 天'));
  });

  test('周期趋势数据不足 4 个周期时不构建', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        cycleComparisons: <CycleComparison>[
          CycleComparison(startDate: DateTime(2026, 1, 1), length: 27),
          CycleComparison(startDate: DateTime(2026, 1, 29), length: 28),
        ],
      ),
    );
    expect(_section(report, 'cycle-trend'), isNull);
  });

  test('睡眠与症状：有症状日睡眠明显更少时进入留意', () {
    final report = AiAnalysisEngine.analyze(
      _input(sleepOnSymptomDays: 5.5, sleepOnOtherDays: 7.5),
    );
    final section = _section(report, 'sleep-symptoms');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.watch);
    expect(section.body, contains('5.5'));
    expect(section.body, contains('7.5'));
    expect(section.body, contains('2.0'));
    expect(section.chips, contains('有症状日 5.5 小时'));
    expect(section.chips, contains('无症状日 7.5 小时'));
  });

  test('痛感与情绪共现：占比与天数写入结论并升为留意', () {
    final report = AiAnalysisEngine.analyze(
      _input(
        pain: <TagCount>[const TagCount(label: '中度', days: 5)],
        highPainDays: 5,
        lowMoodDays: 4,
        highPainLowMoodDays: 3,
      ),
    );
    final section = _section(report, 'mood-pain');
    expect(section, isNotNull);
    expect(section!.level, AiAnalysisLevel.watch);
    expect(section.body, contains('共现不代表因果'));
    expect(section.body, contains('60%'));
    expect(section.chips, contains('痛感+情绪低落 3 天'));
  });

  test('英文模式：结论与摘要使用英文且占位符已替换', () {
    L10n.apply('en');
    final report = AiAnalysisEngine.analyze(
      _input(
        pain: <TagCount>[const TagCount(label: '中度', days: 5)],
        highPainDays: 5,
        lowMoodDays: 4,
        highPainLowMoodDays: 3,
        sleepOnSymptomDays: 5.5,
        sleepOnOtherDays: 7.5,
        cycleComparisons: <CycleComparison>[
          CycleComparison(startDate: DateTime(2026, 1, 1), length: 27),
          CycleComparison(startDate: DateTime(2026, 1, 29), length: 28),
          CycleComparison(startDate: DateTime(2026, 2, 27), length: 31),
          CycleComparison(startDate: DateTime(2026, 3, 29), length: 32),
        ],
      ),
    );
    final section = _section(report, 'regularity');
    expect(section, isNotNull);
    expect(section!.title, 'Cycle regularity');
    expect(section.body, isNot(contains('\u4e00')));
    expect(section.body, contains('28'));
    expect(section.body, isNot(contains('{')));
    expect(report.summary, isNot(contains('\u4e00')));
    expect(report.summary, isNot(contains('{')));
    expect(report.confidenceLabel, 'High');
    for (final item in report.sections) {
      expect(item.title, isNot(contains('\u4e00')), reason: item.id);
      expect(item.body, isNot(contains('\u4e00')), reason: item.id);
      expect(
        item.chips.every((c) => !c.contains('\u4e00')),
        isTrue,
        reason: item.id,
      );
    }
  });
}
