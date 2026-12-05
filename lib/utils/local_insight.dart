/// 离线规则解读纯函数模块（零网络、零 Flutter/Hive 依赖）。
///
/// 数据不足时返回诚实的空态文案；所有文案均为非诊断措辞，禁用「治好/一定/根治」
/// 等疗效承诺，并附统一免责声明。
library;

import '../data/myth_data.dart';
import '../l10n/l10n.dart';
import 'ai_payload_builder.dart';

class LocalInsight {
  LocalInsight._();

  /// 统一免责声明（趋势/解读均附）。
  static String get disclaimer =>
      tr('以上内容基于历史记录的趋势，非医学预测；如有不适请咨询医生。');

  /// 本地解读入口：按问题关键词综合周期规律、症状关联与科普匹配。
  static String answer(CycleSnapshot snapshot, String question) {
    if (!snapshot.hasEnoughData) {
      return _emptyState();
    }

    final parts = <String>[
      cycleNarrative(snapshot),
      symptomAssociation(snapshot),
      trendSummary(snapshot),
    ].where((s) => s.isNotEmpty).toList();

    final myth = mythLookup(question);
    if (myth != null) parts.add(myth);

    if (parts.isEmpty) parts.add(_emptyState());
    parts.add(disclaimer);
    return parts.join('\n\n');
  }

  /// 周期规律叙述。
  static String cycleNarrative(CycleSnapshot snapshot) {
    if (snapshot.cycleCount < 2 || snapshot.averageCycleLength <= 0) return '';
    final buffer = StringBuffer()
      ..write(
        tr(
          '根据你最近 {count} 轮记录，平均周期约 {avg} 天（范围 {min}–{max} 天），平均经期约 {period} 天。',
          {
            'count': snapshot.cycleCount,
            'avg': snapshot.averageCycleLength,
            'min': snapshot.shortestCycleLength,
            'max': snapshot.longestCycleLength,
            'period': snapshot.averagePeriodLength,
          },
        ),
      );
    if (snapshot.daysUntilDue > 0) {
      buffer.write(
        tr('按此规律，下次经期大约在 {days} 天后。', {
          'days': snapshot.daysUntilDue,
        }),
      );
    } else if (snapshot.daysUntilDue < 0) {
      buffer.write(tr('当前记录显示经期可能已延迟，建议留意身体变化。'));
    }
    return buffer.toString();
  }

  /// 症状关联叙述（基于历史共现，非因果判断）。
  static String symptomAssociation(CycleSnapshot snapshot) {
    if (snapshot.symptoms.isEmpty) return '';
    final top = List<TagCount>.from(snapshot.symptoms)
      ..sort((a, b) => b.days.compareTo(a.days));
    final sep = L10n.isEnglish ? ', ' : '、';
    final leading = top
        .take(3)
        .map(
          (e) => tr('{label}（{days} 天）', {
            'label': tr(e.label),
            'days': e.days,
          }),
        )
        .join(sep);
    return tr(
      '历史记录中出现较多的症状是：{list}。在「{phase}」阶段尤其可以留意它们与身体状态的关系；这只是记录中的共现现象，不代表确定因果。',
      {'list': leading, 'phase': tr(snapshot.phaseLabel)},
    );
  }

  /// 趋势摘要（阶段 + 高频症状）。
  static String trendSummary(CycleSnapshot snapshot) {
    if (snapshot.symptomDays <= 0 && snapshot.symptoms.isEmpty) return '';
    if (snapshot.symptoms.isEmpty) return '';
    final top = snapshot.symptoms.first;
    return tr(
      '从已有记录看，你在「{phase}」阶段记录到症状约 {days} 天，其中「{symptom}」出现较多。持续记录会让这些提示更贴近你的真实情况。',
      {
        'phase': tr(snapshot.phaseLabel),
        'days': snapshot.symptomDays,
        'symptom': tr(top.label),
      },
    );
  }

  /// 口语化关键词 -> 科普 id 映射。用户提问常用口语复述误区，
  /// 用高辨识度短词匹配比整句匹配更符合真实用法。
  static const Map<String, String> _keywordToMythId = <String, String>{
    '洗头': 'wash-hair',
    '洗澡': 'wash-hair',
    '冰': 'cold-drink',
    '冷饮': 'cold-drink',
    '运动': 'exercise',
    '卧床': 'exercise',
    '同房': 'sex',
    '辣': 'spicy',
    '同步': 'period-sync',
    '排毒': 'detox',
    '游泳': 'swim',
    '咖啡': 'coffee',
    '28天': 'regular-28',
    '经前综合征': 'pms-imagine',
    '怀孕': 'cannot-get-pregnant',
    '痛经': 'pain-normal',
    '巧克力': 'chocolate-cure',
    '泡澡': 'no-bath',
    '长高': 'stop-growing',
    '红糖': 'brown-sugar',
    '水果': 'no-fruit',
    '海鲜': 'no-fruit',
    '大补': 'big-tonic',
    '豆制品': 'soy-hormone',
    '喝酒': 'alcohol-pain',
    '茶': 'tea-iron',
  };

  /// 科普关键词匹配：命中问题中的口语关键词则返回对应辟谣 truth，否则 null。
  ///
  /// 只返回 truth（非诊断措辞），不拼接 myth 原文中的疗效词。
  static String? mythLookup(String question) {
    final q = question.trim();
    if (q.isEmpty) return null;
    final matchedIds = <String>{};
    for (final entry in _keywordToMythId.entries) {
      if (q.contains(entry.key)) matchedIds.add(entry.value);
    }
    // 兜底：整句命中常见说法（用户复述原句时）。
    for (final myth in myths) {
      if (q.contains(myth.myth)) matchedIds.add(myth.id);
    }
    if (matchedIds.isEmpty) return null;
    final byId = {for (final m in myths) m.id: m};
    final sep = L10n.isEnglish ? ': ' : '：';
    // 最多展示两条，避免长篇堆砌。
    final picked = matchedIds
        .take(2)
        .map((id) => '${tr(byId[id]!.category)}$sep${tr(byId[id]!.truth)}')
        .join(' ');
    return tr('关于你问到的问题，科普资料里提到——{picked}', {'picked': picked});
  }

  static String _emptyState() =>
      tr('你目前的记录还比较少，暂时给不出可靠的解读。坚持记录几次周期与身体感受后，我会在这里给出基于你自己的趋势提示。');
}
