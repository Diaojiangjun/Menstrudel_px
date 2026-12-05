/// 内容类文案：首页 / 关怀 / 科普 / 饮食 / 健康提示 / 阶段建议。
///
/// **中文原文是词典 key**；带变量文案使用 `{name}` 占位符，简体中文直接返回原文。
const Map<String, String> enContent = <String, String>{
  // —— 首页：问候 / 头部 ——
  '早安': 'Good morning',
  '午安': 'Good afternoon',
  '晚安': 'Good evening',
  '你': 'there',
  '{greeting}，{name}': '{greeting}, {name}',
  '选择头像': 'Choose avatar',

  // —— 首页：模式 / 提醒 / 引导 ——
  '备孕模式': 'Trying to conceive',
  '避孕模式': 'Contraception mode',
  '周期异常提醒': 'Cycle alert',
  '{n} 项需要留意，点此查看': '{n} things to note—tap to view',
  '记录第一次': 'Log your first period',
  '记下经期首日，就能看到周期长度、阶段与预测。':
      'Log the first day of your period to see cycle length, phase, and predictions.',
  '去记录': 'Start logging',

  // —— 首页：周期卡 / 图例 ——
  '记录两次经期后可预测': 'Log two periods to see predictions',
  '预计 {n} 天后下次经期': 'Next period in {n} days',
  '经期已延迟 {n} 天': 'Period is {n} days late',
  '当前周期': 'Current cycle',
  '预测可靠性 {level}': 'Prediction reliability: {level}',
  '高': 'High',
  '中': 'Medium',
  '低': 'Low',
  '易孕·排卵': 'Fertile · ovulation',

  // —— 首页：快捷记录 / 今日状态 ——
  '快捷记录': 'Quick log',
  '记经期': 'Log period',
  '记流量': 'Log flow',
  '记痛感': 'Log pain',
  '记情绪': 'Log mood',
  '今日状态': "Today's status",
  '今天还没有记录': 'No log yet today',
  '情绪：{moods} · {time}': 'Mood: {moods} · {time}',
  '、': ', ',
  '流量{flow}': 'Flow: {flow}',
  '痛感{pain}': 'Pain: {pain}',
  '症状{symptoms}': 'Symptoms: {symptoms}',
  '已记录：无经期 / 无痛感': 'Logged: no period / no pain',
  '已记录：{items}': 'Logged: {items}',

  // —— 关怀页 ——
  '科普内容仅供了解，不构成医疗建议；如有不适请就医。':
      'This content is for general information only and is not medical advice. See a doctor if you feel unwell.',
  '今日关怀卡片': "Today's care cards",
  '{phase}关怀': '{phase} care',
  '本阶段还剩 {n} 天': '{n} days left in this phase',
  '按身体感受来就好': 'Just follow how your body feels',
  '今日科普 · {category}': "Today's myth-busting · {category}",
  '每日一条': 'One a day',
  '有用': 'Helpful',
  '没用': 'Not helpful',
  '看真相': 'See the facts',
  '{phase} · {dimension}': '{phase} · {dimension}',
  '月经去谣': 'Period myth-busting',
  '破除常见误区': 'Bust common myths',
  '饮食建议': 'Diet tips',
  '当前阶段怎么吃': 'What to eat in this phase',
  '女生注意': 'Health notes',
  '卫生、休息与就医': 'Hygiene, rest, and seeing a doctor',
  '提醒设置': 'Reminder settings',
  '经期 / 易孕期提醒': 'Period / fertile window reminders',

  // —— 关怀维度 / 科普分类 ——
  '饮食': 'Diet',
  '运动': 'Exercise',
  '情绪': 'Mood',
  '睡眠': 'Sleep',
  '生活': 'Lifestyle',
  '生理': 'Physiology',

  // —— 饮食建议 ——
  '通用饮食原则': 'General diet principles',
  '补铁': 'Iron',
  '瘦肉、动物肝脏、菠菜、红枣、黑芝麻都是好选择。':
      'Lean meat, liver, spinach, red dates, and black sesame are all good choices.',
  '补钙与镁': 'Calcium and magnesium',
  '深绿叶菜、豆制品、牛奶、坚果有助于缓解紧张和痉挛。':
      'Leafy greens, soy products, milk, and nuts can help ease tension and cramps.',
  '温润为主': 'Favor warm, soothing foods',
  '红糖姜茶、桂圆红枣汤、温热水比冰饮更让身体舒服。':
      'Ginger brown sugar tea, longan red date soup, and warm water feel better than iced drinks.',
  '少盐少糖': 'Less salt and sugar',
  '经前经中减少重口味和甜食，能减轻水肿和情绪波动。':
      'Cutting heavy flavors and sweets before and during your period can reduce bloating and mood swings.',
  '咖啡因适量': 'Moderate caffeine',
  '咖啡、浓茶可能加剧焦虑或乳房胀痛，敏感时减少摄入。':
      'Coffee and strong tea may worsen anxiety or breast tenderness; cut back if you are sensitive.',

  // —— 健康提示 ——
  '女生注意事项': 'Health tips',
  '经期卫生': 'Period hygiene',
  '每 2-4 小时更换一次卫生用品；睡前务必更换；勤洗手，避免感染。':
      'Change sanitary products every 2–4 hours, always change before bed, and wash your hands often to prevent infection.',
  '保暖': 'Stay warm',
  '腰腹部保暖能缓解痉挛；避免久坐冰冷地面，空调房备一条小毯子。':
      'Keeping your lower back and abdomen warm can ease cramps; avoid sitting on cold floors and keep a small blanket in air-conditioned rooms.',
  '适度运动': 'Moderate exercise',
  '经期前三天以散步、拉伸为主；量大的日子避免倒立、剧烈跑跳。':
      'Stick to walking and stretching for the first three days; avoid inversions and intense jumping on heavy days.',
  '睡眠与休息': 'Sleep and rest',
  '保证 7-8 小时睡眠；经前一周尤其容易疲惫，别硬撑。':
      'Get 7–8 hours of sleep; fatigue is common in the week before your period, so do not push through.',
  '记录观察': 'Track and observe',
  '连续记录流量、痛感、情绪和症状，能帮你发现个人规律，也方便就医时描述。':
      'Tracking flow, pain, mood, and symptoms over time reveals your patterns and helps when describing them to a doctor.',
  '这些情况建议就医': 'When to see a doctor',
  '经期超过 7 天、周期短于 21 天或长于 35 天、疼痛影响正常生活、非经期出血等。':
      'Periods longer than 7 days, cycles shorter than 21 or longer than 35 days, pain that affects daily life, or bleeding between periods.',

  // —— 科普列表 / 详情 ——
  '{n} 条常见误区': '{n} common myths',
  '只看收藏': 'Favorites only',
  '还没有收藏，去详情页点亮 ❤️': 'No favorites yet—tap ❤️ on a detail page',
  '去谣详情': 'Myth details',
  '误区': 'Myth',
  '真相': 'The facts',
  '为什么': 'Why',
  '来源': 'Source',
  '这条对你有帮助吗？': 'Was this helpful?',
  '已收藏': 'Saved',
  '收藏这条': 'Save this',

  // —— 周期环 ——
  '第 {n} 天': 'Day {n}',
  '首次记录后开始预测': 'Predictions start after your first log',
  '预计 {n} 天后排卵': 'Ovulation in {n} days',
  '今天可能是排卵日': 'Today may be ovulation day',
  '经期可能快来了': 'Your period may be coming soon',

  // —— 阶段关怀：经期 ——
  '适当补充铁与蛋白质：瘦肉、动物肝脏、菠菜、红枣；温热饮食，少辛辣生冷。':
      'Get enough iron and protein: lean meat, liver, spinach, and red dates; eat warm foods and go easy on spicy or cold items.',
  '以舒缓为主：散步、瑜伽、拉伸；避免高强度与倒立动作。':
      'Focus on gentle movement: walking, yoga, stretching; avoid high intensity and inversions.',
  '激素波动易烦躁或低落，给自己留点独处时间，别硬撑。':
      'Hormonal shifts can make you irritable or low; give yourself some alone time instead of pushing through.',
  '保证 7–8 小时，腹部保暖、热水袋可缓解痉挛。':
      'Aim for 7–8 hours; keep your abdomen warm, and a hot water bottle can ease cramps.',
  '身体在“大扫除”，好好休息比什么都重要。':
      'Your body is doing a "deep clean"—rest matters more than anything.',

  // —— 阶段关怀：卵泡期 ——
  '均衡营养、多蔬果与优质碳水，为卵泡发育储备能量。':
      'Eat balanced meals with plenty of vegetables, fruit, and quality carbs to fuel follicle development.',
  '精力回升，适合加入有氧与力量训练，状态正佳。':
      'Energy is back—a good time to add cardio and strength training.',
  '情绪趋于平稳积极，适合推进拖延的事。':
      'Mood tends to be steady and positive—a good time to tackle things you have been putting off.',
  '规律作息即可，无需特殊干预。': 'A regular routine is enough; no special measures needed.',
  '元气恢复期的好时候，动起来更有劲。':
      'A good stretch for rebuilding energy—moving feels easier.',

  // —— 阶段关怀：排卵期 ——
  '正常饮食，可略增锌、维E（坚果、海产品）助力激素平衡。':
      'Eat normally; a little extra zinc and vitamin E (nuts, seafood) can support hormonal balance.',
  '体力与协调性好，适合高强度训练或团队运动。':
      'Strength and coordination are good—ideal for high-intensity or team sports.',
  '雌激素高峰，自信与精力在线，注意避孕规划。':
      'Estrogen peaks, so confidence and energy are high; keep contraception planning in mind.',
  '保持规律，排卵期宫颈分泌物增多属正常。':
      'Keep a regular routine; more cervical mucus around ovulation is normal.',
  '一个月里状态最“顶”的几天，好好利用。':
      'These are the peak days of your month—make the most of them.',

  // —— 阶段关怀：黄体期 ——
  '控糖控盐，补镁（深绿蔬菜、香蕉）有助缓解经前不适。':
      'Limit sugar and salt; magnesium (leafy greens, bananas) can ease premenstrual discomfort.',
  '中等强度有氧 + 放松训练，避免临经前过度疲劳。':
      'Moderate cardio plus relaxation training; avoid overexertion before your period.',
  '易焦虑、水肿、想吃甜食，都是激素在“作妖”，接纳它。':
      'Anxiety, bloating, and sugar cravings are hormonal noise—accept them.',
  '可能入睡困难，睡前少咖啡因、少屏幕。':
      'Falling asleep may be harder; cut caffeine and screens before bed.',
  'PMS 高发期，对自己温柔一点不是矫情。':
      'This is peak PMS time—being kind to yourself is not weakness.',

  // —— 阶段关怀：回退 ——
  '均衡饮食、多喝水，少油少盐少糖。':
      'Eat balanced meals, drink plenty of water, and go easy on oil, salt, and sugar.',
  '量力而行，保持日常活动量即可。':
      'Do what you can; keeping up your usual daily activity is enough.',
  '留意情绪波动，给情绪一个出口。': 'Watch for mood swings and give your feelings an outlet.',
  '规律睡眠是稳定内分泌的基础。': 'Regular sleep is the foundation of stable hormones.',
  '记录身体信号，是了解自己的最好方式。':
      "Tracking your body's signals is the best way to understand yourself.",

  // —— 科普：生活 ——
  '经期绝对不能洗头洗澡。':
      'You absolutely must not wash your hair or take a shower during your period.',
  '可以洗，注意保暖与及时吹干即可。': 'You can—just stay warm and dry your hair promptly.',
  '受凉带来的血管收缩可能加重不适，但清洁本身无害，温水洗浴反而更舒适。':
      'Cold can constrict blood vessels and worsen discomfort, but washing itself is harmless; warm water can actually feel better.',
  '妇产科学科普共识（综合）':
      'Consensus of obstetrics and gynecology public education (compiled)',
  '经期不能同房。': 'You cannot have sex during your period.',
  '没有医学禁忌，但需注意卫生与防护。':
      'There is no medical prohibition, but hygiene and protection matter.',
  '经期同样可能受孕（尤其周期短者），且感染风险略高，做好清洁与避孕即可。':
      'Pregnancy is still possible during your period (especially with short cycles), and infection risk is slightly higher—just keep clean and use protection.',
  'ACOG 性健康科普': 'ACOG sexual health education',
  '经期不能游泳。': 'You cannot swim during your period.',
  '使用卫生棉条/月经杯可以游泳，注意及时更换。':
      'You can swim with a tampon or menstrual cup—just change it promptly.',
  '水中活动本身无害；关键是用品卫生与避免长时间不换。':
      'Being in water is harmless; the key is product hygiene and not leaving it in too long.',
  '综合科普': 'General health education',
  '经期只能擦浴不能泡澡。':
      'During your period you can only sponge-bathe, not take a bath.',
  '干净温水泡澡可以，避免公共水池与经期量最大时盆浴。':
      'A clean warm bath is fine; avoid public pools and tub baths on your heaviest days.',
  '私处有自洁能力，关键在于水质卫生与及时清洁。':
      'The intimate area self-cleans; what matters is water hygiene and prompt cleaning.',
  '喝点酒能暖身、治痛经。': 'A little alcohol warms you up and cures cramps.',
  '酒精会扩张血管，可能加重出血与不适，不推荐。':
      'Alcohol dilates blood vessels and may worsen bleeding and discomfort; it is not recommended.',
  '酒精代谢加重身体负担，短暂发热后反而更易不适。':
      'Metabolizing alcohol burdens the body; after brief warmth you may feel worse.',

  // —— 科普：饮食 ——
  '来月经吃冰一定会痛经。': 'Eating ice during your period will definitely cause cramps.',
  '没有证据表明冷饮直接致痛经，但部分人会因肠胃刺激更不适。':
      'There is no evidence that cold drinks directly cause cramps, though some people feel worse due to digestive irritation.',
  '痛经主因是前列腺素引起的子宫收缩；冷饮影响因人而异，按自己身体反应来。':
      'Period pain is mainly caused by prostaglandin-driven uterine contractions; cold drinks affect people differently, so follow your own body.',
  'ACOG 痛经科普': 'ACOG period pain education',
  '吃辣会让月经量暴增。': 'Eating spicy food makes your period much heavier.',
  '辛辣本身不改变月经量，敏感肠胃者可能更胀气。':
      'Spice itself does not change your flow; people with sensitive digestion may feel more bloated.',
  '经量由激素与内膜决定；辣味主要影响消化道，不是子宫。':
      'Flow is determined by hormones and the uterine lining; spice mainly affects digestion, not the uterus.',
  '经期喝咖啡会停经。': 'Drinking coffee during your period stops your period.',
  '适量咖啡因不影响月经，敏感者可能加重焦虑或乳房胀痛。':
      'Moderate caffeine does not affect your period; sensitive people may feel more anxiety or breast tenderness.',
  '咖啡因不干扰激素轴；个体对焦虑/胀痛的反应不同，自行斟酌。':
      'Caffeine does not disrupt the hormonal axis; reactions to anxiety or tenderness vary, so judge for yourself.',
  '痛经吃巧克力能治好。': 'Eating chocolate cures period pain.',
  '黑巧的镁或可轻微缓解，但高糖牛奶巧反而升糖波动情绪。':
      'The magnesium in dark chocolate may help slightly, but sugary milk chocolate can spike blood sugar and mood.',
  '没有“治好”一说；少量黑巧助放松，别当药吃。':
      'There is no "cure"; a little dark chocolate may help you relax—do not treat it as medicine.',
  '喝红糖水能治好痛经。': 'Drinking brown sugar water cures period pain.',
  '红糖主要是糖，不能治痛经，温热感或可短暂舒缓。':
      'Brown sugar is mostly sugar and does not cure cramps; warmth may soothe briefly.',
  '红糖含铁极少、无止痛成分；温热饮品放松肌肉带来的安慰大于营养作用。':
      'Brown sugar has very little iron and no painkiller; the comfort of a warm drink relaxing muscles matters more than nutrition.',
  '营养学科普': 'Nutrition education',
  '经期不能吃水果海鲜，说它们“寒凉”。':
      'You should not eat fruit or seafood during your period because they are "cold."',
  '没有“寒凉”致病说法，干净新鲜的水果海鲜都能吃。':
      'There is no medical basis for "cold foods" causing illness; clean, fresh fruit and seafood are fine.',
  '食物温度与“寒性”无医学依据；均衡营养更重要，注意不过敏、不冰镇即可。':
      'Food temperature and "cooling properties" have no medical basis; balanced nutrition matters more—just avoid allergens and icy foods.',
  '经期要大补，多喝浓汤、吃油水。':
      'You need a big "tonic" during your period—rich soups and fatty foods.',
  '经期不需要大补，油腻浓汤反而加重消化负担。':
      'You do not need a big tonic during your period; greasy rich soups just burden digestion.',
  '身体需要的是均衡营养而非高脂高油；铁与蛋白适量补充即可。':
      'Your body needs balanced nutrition, not high fat; moderate iron and protein are enough.',
  '临床营养科普': 'Clinical nutrition education',
  '吃豆制品会打乱激素、加重月经不调。':
      'Eating soy products disrupts hormones and worsens irregular periods.',
  '适量豆制品安全，植物雌激素作用温和，不影响周期。':
      'Moderate soy is safe; plant estrogens act gently and do not affect your cycle.',
  '大豆异黄酮活性远低于人体雌激素，正常食用无碍，反而有益心血管。':
      'Soy isoflavones are far less active than human estrogen; normal intake is fine and may benefit heart health.',
  '循证营养': 'Evidence-based nutrition',
  '经期喝茶会把铁“冲掉”，一点都不能喝。':
      'Tea during your period "washes away" iron, so you cannot drink any.',
  '浓茶影响铁吸收，但淡茶少量无大碍，别随餐猛喝即可。':
      'Strong tea affects iron absorption, but a little weak tea is fine—just do not gulp it with meals.',
  '茶多酚与铁结合略降吸收率；错开餐时、淡饮基本无影响。':
      'Tea polyphenols bind iron and slightly lower absorption; drinking weak tea away from meals has little effect.',

  // —— 科普：运动 ——
  '经期必须卧床不能运动。': 'You must stay in bed and cannot exercise during your period.',
  '适度运动（散步、瑜伽）反而能缓解痛经与情绪。':
      'Moderate exercise (walking, yoga) can actually ease cramps and mood.',
  '运动促进内啡肽与盆腔血流，帮助放松；避免的是高强度与倒立。':
      'Exercise boosts endorphins and pelvic blood flow, helping you relax; avoid high intensity and inversions.',
  'Mayo Clinic 女性健康': "Mayo Clinic women's health",

  // —— 科普：生理 ——
  '室友/同事会“月经同步”。': 'Roommates or coworkers "sync" their periods.',
  '研究未证实真实同步，多为巧合与记忆偏差。':
      'Research has not confirmed real synchronization; it is mostly coincidence and memory bias.',
  'McClintock 效应争议大，大样本研究未支持周期会真的趋同。':
      'The McClintock effect is highly disputed; large studies do not support cycles actually converging.',
  'Nature / 后续重复研究': 'Nature and subsequent replication studies',
  '月经是“排毒”。': 'A period is "detoxing."',
  '月经是内膜脱落与出血，不是排毒机制。':
      'A period is the shedding of the uterine lining and bleeding, not a detox mechanism.',
  '身体靠肝肾代谢废物，月经是正常的生理出血，与“毒”无关。':
      'The body clears waste through the liver and kidneys; menstruation is normal physiological bleeding, unrelated to "toxins."',
  '生理学教材': 'Physiology textbooks',
  '周期必须是 28 天才正常。': 'A cycle must be 28 days to be normal.',
  '21–35 天都算正常，规律比“准 28”更重要。':
      '21–35 days is normal; regularity matters more than hitting exactly 28.',
  '个体差异大，只要自身周期相对稳定、无突变即属健康范围。':
      'Individual variation is wide; as long as your own cycle is relatively stable with no sudden changes, it is healthy.',
  'ACOG 月经健康': 'ACOG menstrual health',
  '经前综合征是“想太多”。': 'PMS is just "overthinking."',
  'PMS 是真实的激素波动反应，不是矫情。': 'PMS is a real hormonal response, not fragility.',
  '黄体期雌孕激素下降影响神经递质，约 3/4 女性有不同程度体验。':
      'Falling estrogen and progesterone in the luteal phase affect neurotransmitters; about three in four women experience it to some degree.',
  'Mayo Clinic PMS': 'Mayo Clinic PMS',
  '经期同房绝对不会怀孕。': 'Having sex during your period can never lead to pregnancy.',
  '周期短或排卵早时仍可能受孕，不可大意。':
      'Pregnancy is still possible with short cycles or early ovulation, so do not assume it is safe.',
  '精子可存活数日，若排卵提前，经期尾声的同房也可能命中。':
      'Sperm can survive for days; if ovulation comes early, sex near the end of your period can still lead to conception.',
  'ACOG 避孕科普': 'ACOG contraception education',
  '痛经忍忍就过去了，正常。': 'Period pain is normal—just tough it out.',
  '轻微不适常见，但剧痛影响生活需就医排查。':
      'Mild discomfort is common, but severe pain that affects daily life needs medical evaluation.',
  '严重痛经可能是内异症、腺肌症等信号，别硬扛，早查早轻松。':
      'Severe cramps may signal endometriosis or adenomyosis; do not push through—early checks bring relief.',
  '妇产科学第9版': 'Obstetrics and Gynecology, 9th edition',
  '来月经就停止长高。': 'Getting your period stops your growth.',
  '初潮后身高增长放缓，但骨骺未闭前仍会长。':
      'Height growth slows after menarche, but you can still grow until your growth plates close.',
  '生长板闭合由基因与激素共同决定，月经不是“停止键”。':
      'Growth plate closure is determined by genes and hormones together; menstruation is not a "stop button."',
  '儿少生长发育科普': 'Child and adolescent growth education',
};

const Map<String, String> twContent = <String, String>{
  // —— 首頁：問候 / 標頭 ——
  '早安': '早安',
  '午安': '午安',
  '晚安': '晚安',
  '你': '你',
  '{greeting}，{name}': '{greeting}，{name}',
  '选择头像': '選擇頭像',

  // —— 首頁：模式 / 提醒 / 引導 ——
  '备孕模式': '備孕模式',
  '避孕模式': '避孕模式',
  '周期异常提醒': '週期異常提醒',
  '{n} 项需要留意，点此查看': '{n} 項需要留意，點此查看',
  '记录第一次': '紀錄第一次',
  '记下经期首日，就能看到周期长度、阶段与预测。': '記下經期首日，就能看到週期長度、階段與預測。',
  '去记录': '去紀錄',

  // —— 首頁：週期卡 / 圖例 ——
  '记录两次经期后可预测': '紀錄兩次經期後即可預測',
  '预计 {n} 天后下次经期': '預計 {n} 天後下次經期',
  '经期已延迟 {n} 天': '經期已延遲 {n} 天',
  '当前周期': '目前週期',
  '预测可靠性 {level}': '預測可靠度 {level}',
  '高': '高',
  '中': '中',
  '低': '低',
  '易孕·排卵': '易孕·排卵',

  // —— 首頁：快速紀錄 / 今日狀態 ——
  '快捷记录': '快速紀錄',
  '记经期': '記經期',
  '记流量': '記流量',
  '记痛感': '記痛感',
  '记情绪': '記情緒',
  '今日状态': '今日狀態',
  '今天还没有记录': '今天還沒有紀錄',
  '情绪：{moods} · {time}': '情緒：{moods} · {time}',
  '、': '、',
  '流量{flow}': '流量{flow}',
  '痛感{pain}': '痛感{pain}',
  '症状{symptoms}': '症狀{symptoms}',
  '已记录：无经期 / 无痛感': '已紀錄：無經期／無痛感',
  '已记录：{items}': '已紀錄：{items}',

  // —— 關懷頁 ——
  '科普内容仅供了解，不构成医疗建议；如有不适请就医。': '科普內容僅供了解，不構成醫療建議；如有不適請就醫。',
  '今日关怀卡片': '今日關懷卡片',
  '{phase}关怀': '{phase}關懷',
  '本阶段还剩 {n} 天': '本階段還剩 {n} 天',
  '按身体感受来就好': '依身體感受來就好',
  '今日科普 · {category}': '今日科普 · {category}',
  '每日一条': '每日一則',
  '有用': '有幫助',
  '没用': '沒幫助',
  '看真相': '看真相',
  '{phase} · {dimension}': '{phase} · {dimension}',
  '月经去谣': '月經迷思破解',
  '破除常见误区': '破解常見迷思',
  '饮食建议': '飲食建議',
  '当前阶段怎么吃': '目前階段怎麼吃',
  '女生注意': '女生注意',
  '卫生、休息与就医': '衛生、休息與就醫',
  '提醒设置': '提醒設定',
  '经期 / 易孕期提醒': '經期／易孕期提醒',

  // —— 關懷維度 / 科普分類 ——
  '饮食': '飲食',
  '运动': '運動',
  '情绪': '情緒',
  '睡眠': '睡眠',
  '生活': '生活',
  '生理': '生理',

  // —— 飲食建議 ——
  '通用饮食原则': '通用飲食原則',
  '补铁': '補鐵',
  '瘦肉、动物肝脏、菠菜、红枣、黑芝麻都是好选择。': '瘦肉、動物肝臟、菠菜、紅棗、黑芝麻都是好選擇。',
  '补钙与镁': '補鈣與鎂',
  '深绿叶菜、豆制品、牛奶、坚果有助于缓解紧张和痉挛。': '深綠色蔬菜、豆製品、牛奶、堅果有助於緩解緊張和痙攣。',
  '温润为主': '溫潤為主',
  '红糖姜茶、桂圆红枣汤、温热水比冰饮更让身体舒服。': '紅糖薑茶、桂圓紅棗湯、溫熱水比冰飲更讓身體舒服。',
  '少盐少糖': '少鹽少糖',
  '经前经中减少重口味和甜食，能减轻水肿和情绪波动。': '經前經中減少重口味和甜食，能減輕水腫和情緒波動。',
  '咖啡因适量': '咖啡因適量',
  '咖啡、浓茶可能加剧焦虑或乳房胀痛，敏感时减少摄入。': '咖啡、濃茶可能加劇焦慮或乳房脹痛，敏感時減少攝取。',

  // —— 健康提示 ——
  '女生注意事项': '女生注意事項',
  '经期卫生': '經期衛生',
  '每 2-4 小时更换一次卫生用品；睡前务必更换；勤洗手，避免感染。': '每 2–4 小時更換一次衛生用品；睡前務必更換；勤洗手，避免感染。',
  '保暖': '保暖',
  '腰腹部保暖能缓解痉挛；避免久坐冰冷地面，空调房备一条小毯子。': '腰腹部保暖能緩解痙攣；避免久坐冰冷地面，冷氣房備一條小毯子。',
  '适度运动': '適度運動',
  '经期前三天以散步、拉伸为主；量大的日子避免倒立、剧烈跑跳。': '經期前三天以散步、伸展為主；量大的日子避免倒立、劇烈跑跳。',
  '睡眠与休息': '睡眠與休息',
  '保证 7-8 小时睡眠；经前一周尤其容易疲惫，别硬撑。': '保證 7–8 小時睡眠；經前一週特別容易疲憊，別硬撐。',
  '记录观察': '紀錄觀察',
  '连续记录流量、痛感、情绪和症状，能帮你发现个人规律，也方便就医时描述。': '連續紀錄流量、痛感、情緒和症狀，能幫你發現個人規律，也方便就醫時描述。',
  '这些情况建议就医': '這些情況建議就醫',
  '经期超过 7 天、周期短于 21 天或长于 35 天、疼痛影响正常生活、非经期出血等。':
      '經期超過 7 天、週期短於 21 天或長於 35 天、疼痛影響正常生活、非經期出血等。',

  // —— 科普列表 / 詳情 ——
  '{n} 条常见误区': '{n} 則常見迷思',
  '只看收藏': '只看收藏',
  '还没有收藏，去详情页点亮 ❤️': '還沒有收藏，去詳情頁點亮 ❤️',
  '去谣详情': '迷思詳情',
  '误区': '迷思',
  '真相': '真相',
  '为什么': '為什麼',
  '来源': '來源',
  '这条对你有帮助吗？': '這則對你有幫助嗎？',
  '已收藏': '已收藏',
  '收藏这条': '收藏這則',

  // —— 週期環 ——
  '第 {n} 天': '第 {n} 天',
  '首次记录后开始预测': '首次紀錄後開始預測',
  '预计 {n} 天后排卵': '預計 {n} 天後排卵',
  '今天可能是排卵日': '今天可能是排卵日',
  '经期可能快来了': '經期可能快來了',

  // —— 階段關懷：經期 ——
  '适当补充铁与蛋白质：瘦肉、动物肝脏、菠菜、红枣；温热饮食，少辛辣生冷。': '適當補充鐵與蛋白質：瘦肉、動物肝臟、菠菜、紅棗；溫熱飲食，少辛辣生冷。',
  '以舒缓为主：散步、瑜伽、拉伸；避免高强度与倒立动作。': '以舒緩為主：散步、瑜伽、伸展；避免高強度與倒立動作。',
  '激素波动易烦躁或低落，给自己留点独处时间，别硬撑。': '荷爾蒙波動容易煩躁或低落，給自己留點獨處時間，別硬撐。',
  '保证 7–8 小时，腹部保暖、热水袋可缓解痉挛。': '保證 7–8 小時，腹部保暖、熱水袋可緩解痙攣。',
  '身体在“大扫除”，好好休息比什么都重要。': '身體在「大掃除」，好好休息比什麼都重要。',

  // —— 階段關懷：卵泡期 ——
  '均衡营养、多蔬果与优质碳水，为卵泡发育储备能量。': '均衡營養、多蔬果與優質碳水化合物，為卵泡發育儲備能量。',
  '精力回升，适合加入有氧与力量训练，状态正佳。': '精力回升，適合加入有氧與肌力訓練，狀態正好。',
  '情绪趋于平稳积极，适合推进拖延的事。': '情緒趨於平穩積極，適合推進拖延的事。',
  '规律作息即可，无需特殊干预。': '規律作息即可，無需特殊調整。',
  '元气恢复期的好时候，动起来更有劲。': '元氣恢復期的好時候，動起來更有勁。',

  // —— 階段關懷：排卵期 ——
  '正常饮食，可略增锌、维E（坚果、海产品）助力激素平衡。': '正常飲食，可略增鋅、維生素 E（堅果、海產）幫助荷爾蒙平衡。',
  '体力与协调性好，适合高强度训练或团队运动。': '體力與協調性好，適合高強度訓練或團隊運動。',
  '雌激素高峰，自信与精力在线，注意避孕规划。': '雌激素高峰，自信與精力都在線，注意避孕規劃。',
  '保持规律，排卵期宫颈分泌物增多属正常。': '保持規律，排卵期子宮頸分泌物增多屬正常。',
  '一个月里状态最“顶”的几天，好好利用。': '一個月裡狀態最「頂」的幾天，好好利用。',

  // —— 階段關懷：黃體期 ——
  '控糖控盐，补镁（深绿蔬菜、香蕉）有助缓解经前不适。': '控糖控鹽，補鎂（深綠色蔬菜、香蕉）有助緩解經前不適。',
  '中等强度有氧 + 放松训练，避免临经前过度疲劳。': '中等強度有氧＋放鬆訓練，避免經前過度疲勞。',
  '易焦虑、水肿、想吃甜食，都是激素在“作妖”，接纳它。': '容易焦慮、水腫、想吃甜食，都是荷爾蒙在「作祟」，接納它。',
  '可能入睡困难，睡前少咖啡因、少屏幕。': '可能較難入睡，睡前少咖啡因、少螢幕。',
  'PMS 高发期，对自己温柔一点不是矫情。': 'PMS 高發期，對自己溫柔一點不是矯情。',

  // —— 階段關懷：回退 ——
  '均衡饮食、多喝水，少油少盐少糖。': '均衡飲食、多喝水，少油少鹽少糖。',
  '量力而行，保持日常活动量即可。': '量力而為，保持日常活動量即可。',
  '留意情绪波动，给情绪一个出口。': '留意情緒波動，給情緒一個出口。',
  '规律睡眠是稳定内分泌的基础。': '規律睡眠是穩定內分泌的基礎。',
  '记录身体信号，是了解自己的最好方式。': '紀錄身體訊號，是了解自己最好的方式。',

  // —— 科普：生活 ——
  '经期绝对不能洗头洗澡。': '經期絕對不能洗頭洗澡。',
  '可以洗，注意保暖与及时吹干即可。': '可以洗，注意保暖與及時吹乾即可。',
  '受凉带来的血管收缩可能加重不适，但清洁本身无害，温水洗浴反而更舒适。': '受涼帶來的血管收縮可能加重不適，但清潔本身無害，溫水洗浴反而更舒適。',
  '妇产科学科普共识（综合）': '婦產科學科普共識（綜合）',
  '经期不能同房。': '經期不能同房。',
  '没有医学禁忌，但需注意卫生与防护。': '沒有醫學禁忌，但需注意衛生與防護。',
  '经期同样可能受孕（尤其周期短者），且感染风险略高，做好清洁与避孕即可。': '經期同樣可能懷孕（尤其週期短者），且感染風險略高，做好清潔與避孕即可。',
  'ACOG 性健康科普': 'ACOG 性健康科普',
  '经期不能游泳。': '經期不能游泳。',
  '使用卫生棉条/月经杯可以游泳，注意及时更换。': '使用衛生棉條／月經杯可以游泳，注意及時更換。',
  '水中活动本身无害；关键是用品卫生与避免长时间不换。': '水中活動本身無害；關鍵是用品衛生與避免長時間不換。',
  '综合科普': '綜合科普',
  '经期只能擦浴不能泡澡。': '經期只能擦澡不能泡澡。',
  '干净温水泡澡可以，避免公共水池与经期量最大时盆浴。': '乾淨溫水泡澡可以，避免公共水池與經期量最大時盆浴。',
  '私处有自洁能力，关键在于水质卫生与及时清洁。': '私處有自潔能力，關鍵在水質衛生與及時清潔。',
  '喝点酒能暖身、治痛经。': '喝點酒能暖身、治經痛。',
  '酒精会扩张血管，可能加重出血与不适，不推荐。': '酒精會擴張血管，可能加重出血與不適，不推薦。',
  '酒精代谢加重身体负担，短暂发热后反而更易不适。': '酒精代謝加重身體負擔，短暫發熱後反而更容易不適。',

  // —— 科普：飲食 ——
  '来月经吃冰一定会痛经。': '來月經吃冰一定會經痛。',
  '没有证据表明冷饮直接致痛经，但部分人会因肠胃刺激更不适。': '沒有證據顯示冷飲直接致經痛，但部分人會因腸胃刺激更不適。',
  '痛经主因是前列腺素引起的子宫收缩；冷饮影响因人而异，按自己身体反应来。': '經痛主因是前列腺素引起的子宮收縮；冷飲影響因人而異，依自己身體反應來。',
  'ACOG 痛经科普': 'ACOG 經痛科普',
  '吃辣会让月经量暴增。': '吃辣會讓月經量暴增。',
  '辛辣本身不改变月经量，敏感肠胃者可能更胀气。': '辛辣本身不改變月經量，腸胃敏感者可能更脹氣。',
  '经量由激素与内膜决定；辣味主要影响消化道，不是子宫。': '經量由荷爾蒙與內膜決定；辣味主要影響消化道，不是子宮。',
  '经期喝咖啡会停经。': '經期喝咖啡會停經。',
  '适量咖啡因不影响月经，敏感者可能加重焦虑或乳房胀痛。': '適量咖啡因不影響月經，敏感者可能加重焦慮或乳房脹痛。',
  '咖啡因不干扰激素轴；个体对焦虑/胀痛的反应不同，自行斟酌。': '咖啡因不干擾荷爾蒙軸；個體對焦慮／脹痛的反應不同，自行斟酌。',
  '痛经吃巧克力能治好。': '經痛吃巧克力能治好。',
  '黑巧的镁或可轻微缓解，但高糖牛奶巧反而升糖波动情绪。': '黑巧克力的鎂或可輕微緩解，但高糖牛奶巧克力反而讓血糖與情緒波動。',
  '没有“治好”一说；少量黑巧助放松，别当药吃。': '沒有「治好」這回事；少量黑巧克力有助放鬆，別當藥吃。',
  '喝红糖水能治好痛经。': '喝紅糖水能治好經痛。',
  '红糖主要是糖，不能治痛经，温热感或可短暂舒缓。': '紅糖主要是糖，不能治經痛，溫熱感或可短暫舒緩。',
  '红糖含铁极少、无止痛成分；温热饮品放松肌肉带来的安慰大于营养作用。': '紅糖含鐵極少、無止痛成分；溫熱飲品放鬆肌肉帶來的安慰大於營養作用。',
  '营养学科普': '營養學科普',
  '经期不能吃水果海鲜，说它们“寒凉”。': '經期不能吃水果海鮮，說它們「寒涼」。',
  '没有“寒凉”致病说法，干净新鲜的水果海鲜都能吃。': '沒有「寒涼」致病的說法，乾淨新鮮的水果海鮮都能吃。',
  '食物温度与“寒性”无医学依据；均衡营养更重要，注意不过敏、不冰镇即可。': '食物溫度與「寒性」沒有醫學依據；均衡營養更重要，注意不過敏、不冰鎮即可。',
  '经期要大补，多喝浓汤、吃油水。': '經期要大補，多喝濃湯、吃油水。',
  '经期不需要大补，油腻浓汤反而加重消化负担。': '經期不需要大補，油膩濃湯反而加重消化負擔。',
  '身体需要的是均衡营养而非高脂高油；铁与蛋白适量补充即可。': '身體需要的是均衡營養而非高脂高油；鐵與蛋白質適量補充即可。',
  '临床营养科普': '臨床營養科普',
  '吃豆制品会打乱激素、加重月经不调。': '吃豆製品會打亂荷爾蒙、加重月經不規則。',
  '适量豆制品安全，植物雌激素作用温和，不影响周期。': '適量豆製品安全，植物性雌激素作用溫和，不影響週期。',
  '大豆异黄酮活性远低于人体雌激素，正常食用无碍，反而有益心血管。': '大豆異黃酮活性遠低於人體雌激素，正常食用無礙，反而有益心血管。',
  '循证营养': '實證營養',
  '经期喝茶会把铁“冲掉”，一点都不能喝。': '經期喝茶會把鐵「沖掉」，一點都不能喝。',
  '浓茶影响铁吸收，但淡茶少量无大碍，别随餐猛喝即可。': '濃茶影響鐵吸收，但淡茶少量無大礙，別隨餐猛喝即可。',
  '茶多酚与铁结合略降吸收率；错开餐时、淡饮基本无影响。': '茶多酚與鐵結合略降吸收率；避開餐時、淡飲基本無影響。',

  // —— 科普：運動 ——
  '经期必须卧床不能运动。': '經期必須臥床不能運動。',
  '适度运动（散步、瑜伽）反而能缓解痛经与情绪。': '適度運動（散步、瑜伽）反而能緩解經痛與情緒。',
  '运动促进内啡肽与盆腔血流，帮助放松；避免的是高强度与倒立。': '運動促進腦內啡與骨盆腔血流，幫助放鬆；要避免的是高強度與倒立。',
  'Mayo Clinic 女性健康': 'Mayo Clinic 女性健康',

  // —— 科普：生理 ——
  '室友/同事会“月经同步”。': '室友／同事會「月經同步」。',
  '研究未证实真实同步，多为巧合与记忆偏差。': '研究未證實真實同步，多為巧合與記憶偏差。',
  'McClintock 效应争议大，大样本研究未支持周期会真的趋同。': 'McClintock 效應爭議大，大樣本研究未支持週期會真的趨同。',
  'Nature / 后续重复研究': 'Nature／後續重複研究',
  '月经是“排毒”。': '月經是「排毒」。',
  '月经是内膜脱落与出血，不是排毒机制。': '月經是內膜脫落與出血，不是排毒機制。',
  '身体靠肝肾代谢废物，月经是正常的生理出血，与“毒”无关。': '身體靠肝腎代謝廢物，月經是正常的生理出血，與「毒」無關。',
  '生理学教材': '生理學教材',
  '周期必须是 28 天才正常。': '週期必須是 28 天才正常。',
  '21–35 天都算正常，规律比“准 28”更重要。': '21–35 天都算正常，規律比「準 28」更重要。',
  '个体差异大，只要自身周期相对稳定、无突变即属健康范围。': '個體差異大，只要自身週期相對穩定、無突變即屬健康範圍。',
  'ACOG 月经健康': 'ACOG 月經健康',
  '经前综合征是“想太多”。': '經前症候群是「想太多」。',
  'PMS 是真实的激素波动反应，不是矫情。': 'PMS 是真實的荷爾蒙波動反應，不是矯情。',
  '黄体期雌孕激素下降影响神经递质，约 3/4 女性有不同程度体验。': '黃體期雌激素與黃體素下降影響神經傳導物質，約 3/4 女性有不同程度體驗。',
  'Mayo Clinic PMS': 'Mayo Clinic PMS',
  '经期同房绝对不会怀孕。': '經期同房絕對不會懷孕。',
  '周期短或排卵早时仍可能受孕，不可大意。': '週期短或排卵早時仍可能懷孕，不可大意。',
  '精子可存活数日，若排卵提前，经期尾声的同房也可能命中。': '精子可存活數日，若排卵提前，經期尾聲的同房也可能受孕。',
  'ACOG 避孕科普': 'ACOG 避孕科普',
  '痛经忍忍就过去了，正常。': '經痛忍忍就過去了，正常。',
  '轻微不适常见，但剧痛影响生活需就医排查。': '輕微不適常見，但劇痛影響生活需就醫排查。',
  '严重痛经可能是内异症、腺肌症等信号，别硬扛，早查早轻松。': '嚴重經痛可能是子宮內膜異位症、子宮腺肌症等訊號，別硬撐，早查早輕鬆。',
  '妇产科学第9版': '婦產科學第 9 版',
  '来月经就停止长高。': '來月經就停止長高。',
  '初潮后身高增长放缓，但骨骺未闭前仍会长。': '初經後身高增長變慢，但生長板未閉合前仍會長。',
  '生长板闭合由基因与激素共同决定，月经不是“停止键”。': '生長板閉合由基因與荷爾蒙共同決定，月經不是「停止鍵」。',
  '儿少生长发育科普': '兒少生長發育科普',
};
