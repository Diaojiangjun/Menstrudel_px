import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';

/// 预测可靠性文案（纯函数，便于单测）。
///
/// 数据来自 [EnhancedPredictionResult]；接口失败时 UI 回退旧 prediction，
/// 不会展示这些文案。

/// 置信度中文档位。
String confidenceLabel(String confidence) {
  switch (confidence) {
    case 'high':
      return tr('高');
    case 'medium':
      return tr('中');
    default:
      return tr('低');
  }
}

/// 置信度的一句话解释（显示在「为什么是这个日期」里）。
String confidenceHint(String confidence) {
  switch (confidence) {
    case 'high':
      return tr('样本充足、周期波动小');
    case 'medium':
      return tr('周期有一定波动');
    default:
      return tr('样本较少或波动较大');
  }
}

/// 预测区间文案，如「预计 12月18日 · ±3 天」。
String predictionRangeText(EnhancedPredictionResult result) {
  // 单测环境未初始化 zh 日期数据，简体沿用默认 locale 的字面量模式。
  final day = L10n.isEnglish
      ? DateFormat('MMM d', 'en_US').format(result.estimatedStartDate)
      : DateFormat('M月d日').format(result.estimatedStartDate);
  return tr('预计 {day} · ±{days} 天', {
    'day': day,
    'days': result.rangeStartOffset,
  });
}

/// 预测依据文案，如「根据你最近 6 次周期推算，前后可能浮动 3 天」。
String predictionBasisText(EnhancedPredictionResult result) {
  return tr('根据你最近 {n} 次周期推算，前后可能浮动 {days} 天', {
    'n': result.basisCount,
    'days': result.rangeStartOffset,
  });
}
