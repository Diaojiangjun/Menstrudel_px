import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';

CycleSnapshot _snapshot({List<TagCount>? symptoms}) => CycleSnapshot(
      averageCycleLength: 29,
      shortestCycleLength: 26,
      longestCycleLength: 32,
      averagePeriodLength: 5,
      cycleCount: 6,
      daysUntilDue: 3,
      phaseKey: 'luteal',
      phaseLabel: '黄体期',
      symptoms: symptoms ?? const [TagCount(label: '头痛', days: 3)],
      moods: const [TagCount(label: '焦虑', days: 2)],
      pain: const [TagCount(label: '轻微', days: 4)],
      bmiBand: '正常',
    );

void main() {
  group('脱敏白名单', () {
    test('内置标签一致性：枚举 label 全部放行', () {
      for (final m in Mood.values) {
        expect(AiPayloadBuilder.isBuiltinLabel(m.label), isTrue, reason: m.label);
      }
      for (final s in Symptom.values) {
        expect(AiPayloadBuilder.isBuiltinLabel(s.label), isTrue, reason: s.label);
      }
      for (final p in PainLevel.values) {
        expect(AiPayloadBuilder.isBuiltinLabel(p.label), isTrue, reason: p.label);
      }
    });

    test('自定义标签原文一律被过滤', () {
      expect(AiPayloadBuilder.isBuiltinLabel('我的私密标签'), isFalse);
      final payload = AiPayloadBuilder.build(
        _snapshot(symptoms: [
          const TagCount(label: '头痛', days: 3),
          const TagCount(label: '我的私密标签', days: 9),
        ]),
        '我头痛怎么办',
      );
      final labels =
          payload.symptoms.map((e) => e.label).toList();
      expect(labels, ['头痛']);
      expect(labels, isNot(contains('我的私密标签')));
    });

    test('payload 只含白名单字段，黑名单字段零命中', () {
      final payload = AiPayloadBuilder.build(_snapshot(), '为什么经前会头痛');
      final json = payload.toJson();

      // 顶层白名单字段全集
      expect(json.keys.toSet(), {
        'schema',
        'cycle',
        'phase',
        'symptoms',
        'moods',
        'pain',
        'bmiBand',
        'question',
      });
      // cycle 仅聚合值，不含日期
      expect((json['cycle'] as Map).keys, isNot(contains('date')));
      // 序列化后检索黑名单关键词，全部零命中
      final serialized = json.toString();
      for (final banned in [
        'pin',
        'PIN',
        'salt',
        'hash',
        'dek',
        'kek',
        'apiKey',
        'note',
        'weight',
        'nickname',
        '2026-',
      ]) {
        expect(
          serialized.toLowerCase().contains(banned.toLowerCase()),
          isFalse,
          reason: '黑名单字段 $banned 不应出现在 payload',
        );
      }
    });

    test('preview 与 toJson 白名单一致（同源）', () {
      final payload = AiPayloadBuilder.build(_snapshot(), '经前头痛正常吗');
      final preview = AiPayloadBuilder.preview(payload);
      // 预览出现的聚合值、标签、阶段、问题文本均与 toJson 一致
      expect(preview, contains('29'));
      expect(preview, contains('luteal'));
      expect(preview, contains('头痛'));
      expect(preview, contains('焦虑'));
      expect(preview, contains('轻微'));
      expect(preview, contains('正常'));
      expect(preview, contains('经前头痛正常吗'));
      // 不含黑名单
      expect(preview, isNot(contains('我的私密标签')));
      expect(preview, isNot(contains('2026-')));
      expect(payload.toPreviewText(), preview);
    });
  });
}
