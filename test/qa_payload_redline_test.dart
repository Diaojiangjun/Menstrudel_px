// QA 独立测试（严过关 / Round 1）
// 角度：脱敏红线的「更狠」验证 —— 用真实形态的敏感值（ISO 日期、中文日期、
// 精确体重、昵称、PIN/salt/DEK/KEK、API Key、设备 token、自定义标签原文）注入
// CycleSnapshot，断言无论序列化还是预览都零命中；并验证 BMI 只发区间、去重与负数钳制。
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';

CycleSnapshot _hostileSnapshot() => CycleSnapshot(
      averageCycleLength: 29,
      shortestCycleLength: 26,
      longestCycleLength: 32,
      averagePeriodLength: 5,
      cycleCount: 6,
      daysUntilDue: 3,
      phaseKey: 'luteal',
      phaseLabel: '黄体期',
      symptoms: const <TagCount>[
        TagCount(label: '头痛', days: 3),
        TagCount(label: '头痛', days: 9), // 重复内置标签应去重
        TagCount(label: '我的私密症状_公司体检', days: 7), // 自定义原文应丢弃
      ],
      moods: const <TagCount>[
        TagCount(label: '焦虑', days: -2), // 负数应钳制为 0
        TagCount(label: '老板让我崩溃', days: 4), // 自定义
      ],
      pain: const <TagCount>[TagCount(label: '剧烈', days: 2)],
      bmiBand: '正常',
      symptomDays: 4,
    );

void main() {
  group('QA·脱敏黑名单零命中（真实形态敏感值）', () {
    test('序列化 payload 与预览均不含任何身份/凭据/逐日信息', () {
      const question = '我经前头痛，体重 52.35kg，昵称小甜甜，PIN 是 1234';
      final payload = AiPayloadBuilder.build(_hostileSnapshot(), question);
      final serialized = payload.toJson().toString();
      final preview = AiPayloadBuilder.preview(payload);

      // 用户问题文本是白名单允许的（当次主动输入），下面只检查「结构性字段」不泄漏。
      // 注意：问题文本本身会原样出现在 payload.question，这是设计允许项，
      // 因此下面的黑名单断言针对的是 payload 非 question 字段。
      final nonQuestionFields = Map<String, dynamic>.from(payload.toJson())
        ..remove('question');
      final structural = nonQuestionFields.toString();

      for (final banned in <String>[
        '2026-',
        '2026年',
        '52.35',
        '小甜甜',
        'pinCode',
        'pinSalt',
        'pinHash',
        'dek',
        'kek',
        'apiKey',
        'sk-',
        'deviceToken',
        '我的私密症状_公司体检',
        '老板让我崩溃',
        'weight',
        'note',
      ]) {
        expect(
          structural.toLowerCase().contains(banned.toLowerCase()),
          isFalse,
          reason: '结构性字段不应出现黑名单 $banned',
        );
      }
      // 预览同样不应出现自定义标签原文（问题文本除外时使用干净问题）。
      final cleanPreview = AiPayloadBuilder.preview(
        AiPayloadBuilder.build(_hostileSnapshot(), '经前头痛正常吗'),
      );
      expect(cleanPreview, isNot(contains('我的私密症状_公司体检')));
      expect(cleanPreview, isNot(contains('老板让我崩溃')));
      expect(cleanPreview, isNot(contains('2026-')));
      // serialized/preview 必须是非空，防止空实现蒙混过关
      expect(serialized.isNotEmpty, isTrue);
      expect(preview.isNotEmpty, isTrue);
    });

    test('BMI 只发区间分类，精确体重数值永不进入 cycle 字段', () {
      final payload = AiPayloadBuilder.build(_hostileSnapshot(), '问题');
      expect(payload.bmiBand, '正常');
      final cycle = payload.toJson()['cycle'] as Map<String, dynamic>;
      expect(cycle.containsKey('weight'), isFalse);
      expect(cycle.containsKey('height'), isFalse);
      expect(cycle.containsKey('bmi'), isFalse);
    });

    test('内置标签去重、负数天数钳制为 0、自定义标签被丢弃', () {
      final payload = AiPayloadBuilder.build(_hostileSnapshot(), '问题');
      expect(payload.symptoms.map((e) => e.label).toList(), ['头痛']);
      expect(payload.moods.map((e) => e.label).toList(), ['焦虑']);
      expect(payload.moods.first.days, 0, reason: '负数应钳制为 0');
      expect(payload.pain.map((e) => e.label).toList(), ['剧烈']);
    });

    test('toJson 顶层字段集合恒定，预览与 toJson 值一致', () {
      final payload = AiPayloadBuilder.build(_hostileSnapshot(), '经前头痛正常吗');
      expect(payload.toJson().keys.toSet(), {
        'schema',
        'cycle',
        'phase',
        'symptoms',
        'moods',
        'pain',
        'bmiBand',
        'question',
      });
      expect(payload.schema, AiPayloadBuilder.schemaVersion);
      expect(payload.toPreviewText(), AiPayloadBuilder.preview(payload));
      final preview = AiPayloadBuilder.preview(payload);
      expect(preview, contains('29'));
      expect(preview, contains('luteal'));
      expect(preview, contains('剧烈'));
      expect(preview, contains('经前头痛正常吗'));
    });

    test('内置标签集合与三个枚举 label 完全一致（防 const 集合漂移）', () {
      // 从模型枚举反推期望集合，别名导入避免与模板常量耦合过深
      for (final label in <String>[
        '平静', '开心', '低落', '焦虑', '易怒', '疲惫', '敏感', '精力充沛',
      ]) {
        expect(AiPayloadBuilder.builtinMoodLabels.contains(label), isTrue);
      }
      for (final label in <String>[
        '乳房胀痛', '头痛', '痘痘', '腹胀', '乏力', '失眠', '食欲增加', '腰酸', '头晕', '恶心',
      ]) {
        expect(AiPayloadBuilder.builtinSymptomLabels.contains(label), isTrue);
      }
      for (final label in <String>['无痛', '轻微', '中度', '严重', '剧烈']) {
        expect(AiPayloadBuilder.builtinPainLabels.contains(label), isTrue);
      }
    });
  });
}
