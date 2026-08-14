/// 月经去谣科普库数据。
///
/// 内容定位为「破除常见误区」的通用健康科普，非医疗建议；
/// 如有具体不适请就医。来源为公开权威资料的概括性标注。
class Myth {
  final String id;
  final String category; // 饮食 / 运动 / 生活 / 生理
  final String myth; // 常见说法
  final String truth; // 事实
  final String reason; // 一句话原理
  final String source; // 来源标注

  const Myth({
    required this.id,
    required this.category,
    required this.myth,
    required this.truth,
    required this.reason,
    required this.source,
  });
}

const List<Myth> myths = [
  Myth(
    id: 'wash-hair',
    category: '生活',
    myth: '经期绝对不能洗头洗澡。',
    truth: '可以洗，注意保暖与及时吹干即可。',
    reason: '受凉带来的血管收缩可能加重不适，但清洁本身无害，温水洗浴反而更舒适。',
    source: '妇产科学科普共识（综合）',
  ),
  Myth(
    id: 'cold-drink',
    category: '饮食',
    myth: '来月经吃冰一定会痛经。',
    truth: '没有证据表明冷饮直接致痛经，但部分人会因肠胃刺激更不适。',
    reason: '痛经主因是前列腺素引起的子宫收缩；冷饮影响因人而异，按自己身体反应来。',
    source: 'ACOG 痛经科普',
  ),
  Myth(
    id: 'exercise',
    category: '运动',
    myth: '经期必须卧床不能运动。',
    truth: '适度运动（散步、瑜伽）反而能缓解痛经与情绪。',
    reason: '运动促进内啡肽与盆腔血流，帮助放松；避免的是高强度与倒立。',
    source: 'Mayo Clinic 女性健康',
  ),
  Myth(
    id: 'sex',
    category: '生活',
    myth: '经期不能同房。',
    truth: '没有医学禁忌，但需注意卫生与防护。',
    reason: '经期同样可能受孕（尤其周期短者），且感染风险略高，做好清洁与避孕即可。',
    source: 'ACOG 性健康科普',
  ),
  Myth(
    id: 'spicy',
    category: '饮食',
    myth: '吃辣会让月经量暴增。',
    truth: '辛辣本身不改变月经量，敏感肠胃者可能更胀气。',
    reason: '经量由激素与内膜决定；辣味主要影响消化道，不是子宫。',
    source: '综合科普',
  ),
  Myth(
    id: 'period-sync',
    category: '生理',
    myth: '室友/同事会“月经同步”。',
    truth: '研究未证实真实同步，多为巧合与记忆偏差。',
    reason: 'McClintock 效应争议大，大样本研究未支持周期会真的趋同。',
    source: 'Nature / 后续重复研究',
  ),
  Myth(
    id: 'detox',
    category: '生理',
    myth: '月经是“排毒”。',
    truth: '月经是内膜脱落与出血，不是排毒机制。',
    reason: '身体靠肝肾代谢废物，月经是正常的生理出血，与“毒”无关。',
    source: '生理学教材',
  ),
  Myth(
    id: 'swim',
    category: '生活',
    myth: '经期不能游泳。',
    truth: '使用卫生棉条/月经杯可以游泳，注意及时更换。',
    reason: '水中活动本身无害；关键是用品卫生与避免长时间不换。',
    source: '综合科普',
  ),
  Myth(
    id: 'coffee',
    category: '饮食',
    myth: '经期喝咖啡会停经。',
    truth: '适量咖啡因不影响月经，敏感者可能加重焦虑或乳房胀痛。',
    reason: '咖啡因不干扰激素轴；个体对焦虑/胀痛的反应不同，自行斟酌。',
    source: '综合科普',
  ),
  Myth(
    id: 'regular-28',
    category: '生理',
    myth: '周期必须是 28 天才正常。',
    truth: '21–35 天都算正常，规律比“准 28”更重要。',
    reason: '个体差异大，只要自身周期相对稳定、无突变即属健康范围。',
    source: 'ACOG 月经健康',
  ),
  Myth(
    id: 'pms-imagine',
    category: '生理',
    myth: '经前综合征是“想太多”。',
    truth: 'PMS 是真实的激素波动反应，不是矫情。',
    reason: '黄体期雌孕激素下降影响神经递质，约 3/4 女性有不同程度体验。',
    source: 'Mayo Clinic PMS',
  ),
  Myth(
    id: 'cannot-get-pregnant',
    category: '生理',
    myth: '经期同房绝对不会怀孕。',
    truth: '周期短或排卵早时仍可能受孕，不可大意。',
    reason: '精子可存活数日，若排卵提前，经期尾声的同房也可能命中。',
    source: 'ACOG 避孕科普',
  ),
  Myth(
    id: 'pain-normal',
    category: '生理',
    myth: '痛经忍忍就过去了，正常。',
    truth: '轻微不适常见，但剧痛影响生活需就医排查。',
    reason: '严重痛经可能是内异症、腺肌症等信号，别硬扛，早查早轻松。',
    source: '妇产科学第9版',
  ),
  Myth(
    id: 'chocolate-cure',
    category: '饮食',
    myth: '痛经吃巧克力能治好。',
    truth: '黑巧的镁或可轻微缓解，但高糖牛奶巧反而升糖波动情绪。',
    reason: '没有“治好”一说；少量黑巧助放松，别当药吃。',
    source: '综合科普',
  ),
  Myth(
    id: 'no-bath',
    category: '生活',
    myth: '经期只能擦浴不能泡澡。',
    truth: '干净温水泡澡可以，避免公共水池与经期量最大时盆浴。',
    reason: '私处有自洁能力，关键在于水质卫生与及时清洁。',
    source: '综合科普',
  ),
  Myth(
    id: 'stop-growing',
    category: '生理',
    myth: '来月经就停止长高。',
    truth: '初潮后身高增长放缓，但骨骺未闭前仍会长。',
    reason: '生长板闭合由基因与激素共同决定，月经不是“停止键”。',
    source: '儿少生长发育科普',
  ),
  Myth(
    id: 'brown-sugar',
    category: '饮食',
    myth: '喝红糖水能治好痛经。',
    truth: '红糖主要是糖，不能治痛经，温热感或可短暂舒缓。',
    reason: '红糖含铁极少、无止痛成分；温热饮品放松肌肉带来的安慰大于营养作用。',
    source: '营养学科普',
  ),
  Myth(
    id: 'no-fruit',
    category: '饮食',
    myth: '经期不能吃水果海鲜，说它们“寒凉”。',
    truth: '没有“寒凉”致病说法，干净新鲜的水果海鲜都能吃。',
    reason: '食物温度与“寒性”无医学依据；均衡营养更重要，注意不过敏、不冰镇即可。',
    source: '综合科普',
  ),
  Myth(
    id: 'big-tonic',
    category: '饮食',
    myth: '经期要大补，多喝浓汤、吃油水。',
    truth: '经期不需要大补，油腻浓汤反而加重消化负担。',
    reason: '身体需要的是均衡营养而非高脂高油；铁与蛋白适量补充即可。',
    source: '临床营养科普',
  ),
  Myth(
    id: 'soy-hormone',
    category: '饮食',
    myth: '吃豆制品会打乱激素、加重月经不调。',
    truth: '适量豆制品安全，植物雌激素作用温和，不影响周期。',
    reason: '大豆异黄酮活性远低于人体雌激素，正常食用无碍，反而有益心血管。',
    source: '循证营养',
  ),
  Myth(
    id: 'alcohol-pain',
    category: '生活',
    myth: '喝点酒能暖身、治痛经。',
    truth: '酒精会扩张血管，可能加重出血与不适，不推荐。',
    reason: '酒精代谢加重身体负担，短暂发热后反而更易不适。',
    source: '综合科普',
  ),
  Myth(
    id: 'tea-iron',
    category: '饮食',
    myth: '经期喝茶会把铁“冲掉”，一点都不能喝。',
    truth: '浓茶影响铁吸收，但淡茶少量无大碍，别随餐猛喝即可。',
    reason: '茶多酚与铁结合略降吸收率；错开餐时、淡饮基本无影响。',
    source: '营养学科普',
  ),
];

/// 按分类分组（保持 [myths] 原有顺序）。
List<String> get mythCategories =>
    myths.map((m) => m.category).toSet().toList();

/// 根据日期生成“今日科普”的稳定索引（同一天同一条，跨天变化）。
int todaysMythIndex(DateTime day) {
  final seed = day.year * 1000 + day.month * 31 + day.day;
  return seed % myths.length;
}
