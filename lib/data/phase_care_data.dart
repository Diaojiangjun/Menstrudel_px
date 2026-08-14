import 'package:flutter/material.dart';
import '../models/cycle_models.dart';

/// 每个周期阶段的关怀建议（饮食 / 运动 / 情绪 / 睡眠）。
///
/// 内容定位为「通用健康小贴士」，非医疗诊断；如有不适请以医生意见为准。
class PhaseCare {
  final String diet;
  final String exercise;
  final String mood;
  final String sleep;
  final String highlight;

  const PhaseCare({
    required this.diet,
    required this.exercise,
    required this.mood,
    required this.sleep,
    required this.highlight,
  });
}

/// 四阶段关怀映射；其余阶段（易孕期/延迟/未知）回退到 [fallback]。
const Map<CyclePhase, PhaseCare> phaseCareMap = {
  CyclePhase.menstruation: PhaseCare(
    diet: '适当补充铁与蛋白质：瘦肉、动物肝脏、菠菜、红枣；温热饮食，少辛辣生冷。',
    exercise: '以舒缓为主：散步、瑜伽、拉伸；避免高强度与倒立动作。',
    mood: '激素波动易烦躁或低落，给自己留点独处时间，别硬撑。',
    sleep: '保证 7–8 小时，腹部保暖、热水袋可缓解痉挛。',
    highlight: '身体在“大扫除”，好好休息比什么都重要。',
  ),
  CyclePhase.follicular: PhaseCare(
    diet: '均衡营养、多蔬果与优质碳水，为卵泡发育储备能量。',
    exercise: '精力回升，适合加入有氧与力量训练，状态正佳。',
    mood: '情绪趋于平稳积极，适合推进拖延的事。',
    sleep: '规律作息即可，无需特殊干预。',
    highlight: '元气恢复期的好时候，动起来更有劲。',
  ),
  CyclePhase.ovulation: PhaseCare(
    diet: '正常饮食，可略增锌、维E（坚果、海产品）助力激素平衡。',
    exercise: '体力与协调性好，适合高强度训练或团队运动。',
    mood: '雌激素高峰，自信与精力在线，注意避孕规划。',
    sleep: '保持规律，排卵期宫颈分泌物增多属正常。',
    highlight: '一个月里状态最“顶”的几天，好好利用。',
  ),
  CyclePhase.luteal: PhaseCare(
    diet: '控糖控盐，补镁（深绿蔬菜、香蕉）有助缓解经前不适。',
    exercise: '中等强度有氧 + 放松训练，避免临经前过度疲劳。',
    mood: '易焦虑、水肿、想吃甜食，都是激素在“作妖”，接纳它。',
    sleep: '可能入睡困难，睡前少咖啡因、少屏幕。',
    highlight: 'PMS 高发期，对自己温柔一点不是矫情。',
  ),
};

/// 阶段关怀回退（易孕期 / 延迟 / 未知 共用）。
const PhaseCare fallbackCare = PhaseCare(
  diet: '均衡饮食、多喝水，少油少盐少糖。',
  exercise: '量力而行，保持日常活动量即可。',
  mood: '留意情绪波动，给情绪一个出口。',
  sleep: '规律睡眠是稳定内分泌的基础。',
  highlight: '记录身体信号，是了解自己的最好方式。',
);

PhaseCare careFor(CyclePhase phase) => phaseCareMap[phase] ?? fallbackCare;

/// 关怀维度的统一展示顺序与配色。
const List<(String, IconData, Color)> careDimensions = [
  ('饮食', Icons.restaurant_outlined, Color(0xFFE15F86)),
  ('运动', Icons.directions_run_outlined, Color(0xFF7FB79A)),
  ('情绪', Icons.psychology_outlined, Color(0xFFB896DE)),
  ('睡眠', Icons.nightlight_outlined, Color(0xFF9DB4E8)),
];
