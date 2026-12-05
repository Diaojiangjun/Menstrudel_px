import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';
import 'package:menstrudel/utils/local_insight.dart';

void main() {
  group('本地解读（纯离线）', () {
    test('数据不足时返回空态而非伪造解读', () {
      final answer = LocalInsight.answer(
        const CycleSnapshot(),
        '我这个月怎么样',
      );
      expect(answer, contains('记录还比较少'));
      expect(answer, isNot(contains('平均周期')));
    });

    test('有数据时给出周期规律与免责声明', () {
      final answer = LocalInsight.answer(
        CycleSnapshot(
          averageCycleLength: 29,
          shortestCycleLength: 26,
          longestCycleLength: 32,
          averagePeriodLength: 5,
          cycleCount: 6,
          daysUntilDue: 3,
          phaseLabel: '黄体期',
          symptoms: const [TagCount(label: '头痛', days: 3)],
          symptomDays: 4,
        ),
        '经前头痛正常吗',
      );
      expect(answer, contains('平均周期约 29 天'));
      expect(answer, contains('头痛'));
      expect(answer, contains(LocalInsight.disclaimer));
    });

    test('文案无疗效承诺词', () {
      final snapshots = [
        const CycleSnapshot(),
        CycleSnapshot(
          cycleCount: 6,
          averageCycleLength: 28,
          symptoms: const [TagCount(label: '头痛', days: 3)],
          symptomDays: 3,
          phaseLabel: '黄体期',
        ),
      ];
      final questions = ['痛经能治好吗', '怎么根治', '一定有效吗'];
      final text = snapshots
          .expand((s) => questions.map((q) => LocalInsight.answer(s, q)))
          .join('\n');
      for (final banned in ['治好', '根治', '一定能']) {
        expect(text.contains(banned), isFalse, reason: '不应出现疗效承诺「$banned」');
      }
    });

    test('科普关键词匹配命中辟谣 truth', () {
      final hit = LocalInsight.mythLookup('经期真的不能洗头吗');
      expect(hit, isNotNull);
      expect(hit, contains('可以洗'));
      expect(LocalInsight.mythLookup('今天天气怎么样'), isNull);
    });
  });
}
