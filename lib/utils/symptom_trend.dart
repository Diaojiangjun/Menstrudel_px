import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../models/cycle_models.dart';
import 'insight_aggregator.dart';

/// 症状趋势提示构建器（纯函数）。
///
/// 只输出「历史高发阶段提示」+ 免责声明，不做诊断式断言、不预测具体日期
/// （架构裁决 7）。数据不足时返回空列表，由 UI 展示空态而非错误。
class SymptomTrendBuilder {
  SymptomTrendBuilder._();

  /// 统一免责声明（架构 §7.6 约定措辞）。
  static String get disclaimer =>
      tr('基于历史记录的趋势，非医学预测；如有不适请咨询医生。');

  /// 触发一条提示所需的最小出现天数，避免 1 次记录就被当成「高发」。
  static const int _minDays = 2;

  /// 从各阶段症状统计中提炼「历史高发阶段」提示。
  ///
  /// 每个阶段最多取出现天数最高的 1 个症状；天数不足时跳过该阶段。
  static List<SymptomTrendHint> build(List<PhaseSymptomStat> stats) {
    final out = <SymptomTrendHint>[];
    for (final stat in stats) {
      if (stat.counts.isEmpty || stat.symptomDays < _minDays) continue;
      final entries = stat.counts.entries.toList()
        ..sort((a, b) {
          final byCount = b.value.compareTo(a.value);
          return byCount != 0 ? byCount : a.key.compareTo(b.key);
        });
      final top = entries.first;
      if (top.value < _minDays) continue;
      out.add(
        SymptomTrendHint(
          phase: stat.phase,
          symptomLabel: top.key,
          days: top.value,
          totalSymptomDays: stat.symptomDays,
          disclaimer: disclaimer,
        ),
      );
    }
    return out;
  }

  /// 一条提示的可读文案（供 UI / 报告复用，措辞非诊断）。
  static String describe(SymptomTrendHint hint) =>
      tr('过去记录中，{phase}「{symptom}」出现较多（{days}/{total} 天）。{disclaimer}', {
        'phase': hint.phase.l10nLabel,
        'symptom': tr(hint.symptomLabel),
        'days': hint.days,
        'total': hint.totalSymptomDays,
        'disclaimer': hint.disclaimer,
      });
}
