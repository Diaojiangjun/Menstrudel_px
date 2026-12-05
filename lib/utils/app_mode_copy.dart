import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';

/// 备孕 / 避孕模式的展示文案（纯函数，便于单测）。

/// 备孕模式提示。
String get tryingModeTip =>
    tr('建议连续记录基础体温与排卵试纸；体温升高 0.3–0.5℃ 常提示已排卵。');

/// 排卵日来源文案。
String ovulationSourceLabel(OvulationSource source) {
  switch (source) {
    case OvulationSource.predicted:
      return tr('预测');
    case OvulationSource.lhTest:
      return tr('排卵试纸已测');
    case OvulationSource.bbt:
      return tr('体温已确认');
  }
}

/// 易孕窗口文案，如「易孕期 12/13–12/18 · 排卵日 12/17」。
///
/// 无预测时给出记录引导，不展示任何推测日期；排卵日来自真实记录时
/// 追加「排卵试纸已测 / 体温已确认」。
String fertileWindowText(PredictedCycle? cycle) {
  if (cycle == null) {
    return tr('记录两次经期后，这里会显示易孕期与排卵日推算。');
  }
  final fmt = L10n.isEnglish
      ? DateFormat('MMM d', 'en_US')
      : DateFormat('M/d');
  final start = fmt.format(cycle.fertileWindowStart);
  // 易孕期持续到黄体期开始前一天。
  final end = fmt.format(cycle.lutealStart.subtract(const Duration(days: 1)));
  final ovulation = fmt.format(cycle.ovulationDay);
  final source = cycle.isOvulationObserved
      ? ' · ${ovulationSourceLabel(cycle.ovulationSource)}'
      : '';
  return tr('易孕期 {start}–{end} · 排卵日 {ovulation}{source}', {
    'start': start,
    'end': end,
    'ovulation': ovulation,
    'source': source,
  });
}
