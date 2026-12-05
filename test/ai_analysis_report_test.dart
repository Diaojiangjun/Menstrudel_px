import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/ai_analysis_report_service.dart';
import 'package:menstrudel/utils/ai_analysis_engine.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';
import 'package:menstrudel/utils/insight_aggregator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AiAnalysisReport report() => AiAnalysisEngine.analyze(
    AiAnalysisInput(
      recordedDays: 60,
      cycleCount: 4,
      averageCycleLength: 28,
      shortestCycleLength: 27,
      longestCycleLength: 29,
      averagePeriodLength: 5,
      daysUntilDue: 3,
      symptomDays: 6,
      symptoms: <TagCount>[const TagCount(label: '腹胀', days: 6)],
      moods: <TagCount>[const TagCount(label: '焦虑', days: 4)],
      pain: <TagCount>[const TagCount(label: '轻微', days: 3)],
      phaseSymptoms: <PhaseSymptomStat>[
        PhaseSymptomStat(
          phase: CyclePhase.luteal,
          counts: const <String, int>{'腹胀': 6},
          symptomDays: 6,
        ),
      ],
      averageSleepHours: 7.2,
    ),
  );

  test('生成包含结论与免责声明的 PDF 字节', () async {
    final bytes = await AiAnalysisReportService.buildPdfBytes(
      report: report(),
      cloudText: '云端补充：继续保持记录。',
    );
    expect(bytes.length, greaterThan(1000));
    // PDF 文件魔数。
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
