import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/utils/prediction_copy.dart';

EnhancedPredictionResult _result({
  String confidence = 'high',
  int offset = 3,
  int basis = 6,
  int avg = 29,
}) {
  final start = DateTime(2026, 12, 18);
  return EnhancedPredictionResult(
    estimatedStartDate: start,
    estimatedEndDate: start.add(const Duration(days: 4)),
    daysUntilDue: 13,
    averageCycleLength: avg,
    rangeStartOffset: offset,
    rangeEndOffset: offset,
    confidence: confidence,
    basisCount: basis,
    explanation: '根据你最近 $basis 次周期',
  );
}

void main() {
  group('预测可靠性文案', () {
    test('置信度映射为中文档位，未知值回落低', () {
      expect(confidenceLabel('high'), '高');
      expect(confidenceLabel('medium'), '中');
      expect(confidenceLabel('low'), '低');
      expect(confidenceLabel('unknown'), '低');
      expect(confidenceHint('high'), contains('样本充足'));
    });

    test('区间文案包含日期与 ± 天数', () {
      expect(predictionRangeText(_result()), '预计 12月18日 · ±3 天');
      expect(predictionRangeText(_result(offset: 5)), contains('±5 天'));
    });

    test('依据文案解释样本数量与浮动范围', () {
      expect(predictionBasisText(_result()), '根据你最近 6 次周期推算，前后可能浮动 3 天');
    });
  });
}
