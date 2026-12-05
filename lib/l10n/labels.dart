import '../models/cycle_models.dart';
import 'l10n.dart';

/// 枚举的本地化展示标签。
///
/// **不要修改枚举自身的 `label`**：情绪 / 症状的 `label` 同时是历史数据存储 key，
/// 改动会让旧记录无法匹配。UI 展示统一改用 `xxx.l10nLabel`。
extension FlowRateL10n on FlowRate {
  String get l10nLabel => tr(label);
}

extension PainLevelL10n on PainLevel {
  String get l10nLabel => tr(label);
}

extension CervicalMucusL10n on CervicalMucus {
  String get l10nLabel => tr(label);
}

extension LhTestL10n on LhTest {
  String get l10nLabel => tr(label);
}

extension MoodL10n on Mood {
  String get l10nLabel => tr(label);
}

extension SymptomL10n on Symptom {
  String get l10nLabel => tr(label);
}

extension CyclePhaseL10n on CyclePhase {
  String get l10nLabel => tr(label);
}
