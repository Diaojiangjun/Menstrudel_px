/// 洞察页面与分析文案（含本地洞察、预测说明、症状趋势、使用模式说明）。
///
/// 中文原文是词典 key；简体中文直接返回原文。
/// 带变量文案统一使用 `{name}` 占位符。
const Map<String, String> enInsights = <String, String>{
  // —— 洞察页：时间范围 / 标题 ——
  '{n}天': '{n} days',
  '本周期': 'This cycle',
  '趋势': 'Trends',

  // —— 空态报告 ——
  '专属报告即将生成': 'Your personal report is on the way',
  '记录至少一个完整周期后，这里会生成你的专属分析报告':
      'After logging at least one full cycle, your personal analysis report will appear here.',

  // —— 使用模式说明 ——
  '备孕模式：关注易孕窗口与排卵日，建议同时记录基础体温与排卵试纸。':
      'Trying to conceive: focus on your fertile window and ovulation day, and log basal body temperature and ovulation tests too.',
  '安全期避孕失败率较高，本预测不能替代任何避孕手段。':
      'Fertility-awareness methods have a high failure rate. This prediction is not a substitute for any form of contraception.',
  '建议连续记录基础体温与排卵试纸；体温升高 0.3–0.5℃ 常提示已排卵。':
      'Log basal body temperature and ovulation tests consistently; a 0.3–0.5°C rise often means ovulation has occurred.',
  '排卵日 {date} · {source}': 'Ovulation day {date} · {source}',
  '预测': 'Predicted',
  '排卵试纸已测': 'Ovulation test confirmed',
  '体温已确认': 'Confirmed by temperature',

  // —— 易孕期 ——
  '易孕期 {start}–{end} · 排卵日 {ovulation}{source}':
      'Fertile window {start}–{end} · Ovulation day {ovulation}{source}',
  '记录两次经期后，这里会显示易孕期与排卵日推算。':
      'After logging two periods, your fertile window and ovulation day will appear here.',

  // —— 预测说明 ——
  '预计 {day} · ±{days} 天': 'Expected {day} · ±{days} days',
  '根据你最近 {n} 次周期推算，前后可能浮动 {days} 天':
      'Based on your last {n} cycles, this may vary by about {days} days.',
  '样本充足、周期波动小': 'Plenty of data and stable cycles',
  '周期有一定波动': 'Some cycle variation',
  '样本较少或波动较大': 'Limited data or large variation',

  // —— 统计标签 ——
  '平均周期': 'Average cycle',
  '平均经期': 'Average period',
  '周期波动': 'Cycle variation',

  // —— 周期长度对比 ——
  '周期长度对比': 'Cycle length comparison',
  '{n} 个周期': '{n} cycles',
  '高于平均的周期以粉色标示，点按柱子查看与平均值的差异':
      'Cycles above average are shown in pink. Tap a bar to see the difference from your average.',
  '与平均持平': 'Same as average',
  '平均 {avg} 天（{delta}）': 'Average {avg} days ({delta})',
  '平均 {avg} 天': 'Average {avg} days',

  // —— 常见症状 ——
  '常见症状': 'Common symptoms',
  '每日症状组成（按记录天数堆叠，随上方时间范围联动）':
      'Daily symptom mix (stacked by logged days, synced to the time range above)',
  '记录症状后显示你的高频困扰': 'Log symptoms to see your most frequent ones',
  '无记录': 'No log',
  '平均强度：{items}（1 轻 / 2 中 / 3 重）':
      'Average intensity: {items} (1 mild / 2 moderate / 3 severe)',
  '记录天数': 'Days logged',
  '症状类型': 'Symptom types',
  '最常见': 'Most frequent',

  // —— 症状 × 周期阶段 ——
  '症状 × 周期阶段': 'Symptoms × cycle phase',
  '按历史记录统计，看看每个阶段更容易出现哪些不适':
      'Based on your history, see which discomforts are more common in each phase.',
  '记录症状并完成一个周期后展示': 'Log symptoms and complete a cycle to see this.',
  '占比按该阶段有症状的天数计算，仅供参考':
      'Percentages are based on days with symptoms in each phase and are for reference only.',
  '{n} 天有症状': '{n} days with symptoms',
  '其他 {pct}%': 'Other {pct}%',

  // —— 情绪 ——
  '情绪色彩': 'Mood palette',
  '每日情绪组成（按记录天数堆叠，随上方时间范围联动）':
      'Daily mood mix (stacked by logged days, synced to the time range above)',
  '在记一笔里标记心情后展示': 'Log your mood to see this.',
  '情绪类型': 'Mood types',

  // —— 痛感 ——
  '痛感分布': 'Pain distribution',
  '各等级痛感出现的天数': 'Days logged for each pain level',
  '在记一笔里记录痛感后展示': 'Log your pain to see this.',

  // —— 体重与 BMI ——
  '体重与 BMI': 'Weight & BMI',
  '设置身高后算 BMI': 'Set your height to calculate BMI',
  '在「记一笔」记录每日体重，自动叠加经期；经期前体重通常上升 0.5–1kg 属正常现象':
      'Log daily weight in "Log". Period days are overlaid automatically; a 0.5–1 kg rise before your period is normal.',
  '记录体重后这里会显示趋势曲线': 'Log your weight to see the trend curve here.',
  '最新': 'Latest',
  '平均': 'Average',
  '区间': 'Range',
  '偏瘦': 'Underweight',
  '正常': 'Normal',
  '超重': 'Overweight',
  '肥胖': 'Obese',

  // —— 周期异常卡 ——
  '不再提示': "Don't show again",

  // —— 通用计数 ——
  '{n} 天': '{n} days',

  // —— 本地洞察 ——
  '以上内容基于历史记录的趋势，非医学预测；如有不适请咨询医生。':
      'This is based on trends in your history, not a medical prediction. See a doctor if you feel unwell.',
  '根据你最近 {count} 轮记录，平均周期约 {avg} 天（范围 {min}–{max} 天），平均经期约 {period} 天。':
      'Based on your last {count} cycles, your average cycle is about {avg} days (range {min}–{max} days) and your average period is about {period} days.',
  '按此规律，下次经期大约在 {days} 天后。':
      'Following this pattern, your next period is about {days} days away.',
  '当前记录显示经期可能已延迟，建议留意身体变化。':
      'Your logs suggest your period may be late. Keep an eye on how you feel.',
  '{label}（{days} 天）': '{label} ({days} days)',
  '历史记录中出现较多的症状是：{list}。在「{phase}」阶段尤其可以留意它们与身体状态的关系；这只是记录中的共现现象，不代表确定因果。':
      'The symptoms that appear most often in your history are: {list}. In the {phase} phase, pay attention to how they relate to how you feel. This is a pattern in your logs, not proof of cause.',
  '从已有记录看，你在「{phase}」阶段记录到症状约 {days} 天，其中「{symptom}」出现较多。持续记录会让这些提示更贴近你的真实情况。':
      'From your logs, you recorded symptoms on about {days} days in the {phase} phase, and {symptom} appeared most often. Keep logging to make these insights more accurate.',
  '关于你问到的问题，科普资料里提到——{picked}':
      'About your question, the myth-busting library says—{picked}',
  '你目前的记录还比较少，暂时给不出可靠的解读。坚持记录几次周期与身体感受后，我会在这里给出基于你自己的趋势提示。':
      "You don't have much logged yet, so a reliable reading isn't possible. Keep logging your cycles and how you feel, and trend insights based on your own data will appear here.",

  // —— 症状趋势 ——
  '基于历史记录的趋势，非医学预测；如有不适请咨询医生。':
      'Based on trends in your history, not a medical prediction. See a doctor if you feel unwell.',
  '过去记录中，{phase}「{symptom}」出现较多（{days}/{total} 天）。{disclaimer}':
      'In past logs, {symptom} was common in the {phase} phase ({days}/{total} days). {disclaimer}',

  // —— AI 智能分析：本地规则结论 ——
  '以上分析基于你的历史记录自动生成，仅供健康参考，不构成医疗诊断或治疗建议。':
      'This analysis is generated automatically from your history for general wellness reference only. It is not medical diagnosis or treatment advice.',
  '数据还不足': 'Not enough data yet',
  '连续记录至少两个完整周期后，这里会生成更可靠的分析；先从记录今天的状态开始吧。':
      'After at least two complete cycles, this analysis becomes more reliable. Start by logging how you feel today.',
  '已记录 {n} 天': '{n} days logged',
  '记录还不足以生成可靠分析，建议先积累至少两个完整周期。':
      'Not enough data for a reliable analysis yet. Try to log at least two complete cycles first.',
  '数据不足': 'Insufficient data',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，整体比较规律。':
      'Over the last {count} cycles, your average cycle is {avg} days and the longest-shortest gap is {spread} days, which is fairly regular.',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，存在一定波动，建议继续记录观察。':
      'Over the last {count} cycles, your average cycle is {avg} days and the longest-shortest gap is {spread} days. There is some variation; keep logging and observing.',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，波动偏大；如持续不规律，建议咨询医生。':
      'Over the last {count} cycles, your average cycle is {avg} days and the longest-shortest gap is {spread} days, which is quite variable. If it stays irregular, consider seeing a doctor.',
  '预计下次经期约在 {days} 天后。': 'Your next period is expected in about {days} days.',
  '按记录推算，经期可能已延迟约 {days} 天。':
      'Based on your logs, your period may be about {days} days late.',
  '今天接近预计经期。': 'Today is close to your expected period.',
  '周期规律': 'Cycle regularity',
  '波动 {spread} 天': 'Range {spread} days',
  '平均经期 {period} 天': 'Average period {period} days',
  '在「{phase}」阶段，你记录较多的症状是 {list}。这是历史记录中的共现趋势，不代表确定因果。':
      'In the {phase} phase, your most frequently logged symptoms are {list}. This is a co-occurrence trend in your history, not proof of cause.',
  '症状与阶段': 'Symptoms by phase',
  '出现较多的情绪是「{mood}」（{days} 天）。':
      'Your most frequent mood is {mood} ({days} days).',
  '有 {days} 天记录到中度及以上痛感；如果痛感影响日常生活，建议咨询医生。':
      'You logged moderate or worse pain on {days} days. If it affects daily life, consider consulting a doctor.',
  '痛感记录以轻度为主，继续观察即可。': 'Your pain logs are mostly mild; keep observing.',
  '中重度痛感 {days} 天': 'Moderate+ pain {days} days',
  '情绪与痛感': 'Mood and pain',
  '平均睡眠约 {hours} 小时，偏少；睡眠不足可能影响情绪与周期稳定，建议尽量保证 7–8 小时。':
      'Your average sleep is about {hours} hours, which is low. Insufficient sleep may affect mood and cycle stability; aim for 7–8 hours.',
  '平均睡眠约 {hours} 小时，偏多；如长期嗜睡并伴随乏力，可以留意。':
      'Your average sleep is about {hours} hours, which is high. If you often feel sleepy and fatigued, keep an eye on it.',
  '平均睡眠约 {hours} 小时，处于较合适范围。':
      'Your average sleep is about {hours} hours, which is in a reasonable range.',
  '睡眠 {hours} 小时': 'Sleep {hours} h',
  '基础体温均值约 {bbt} ℃，可用于观察排卵后的升温趋势。':
      'Your average basal body temperature is about {bbt} ℃, which can help track the post-ovulation temperature rise.',
  '基础体温 {bbt} ℃': 'BBT {bbt} ℃',
  '生活方式': 'Lifestyle',
  '健康提醒': 'Health watch',
  '本次分析未发现明显的周期异常信号，继续保持记录即可。':
      'No obvious cycle warning signs were found in this analysis. Keep logging.',
  '暂无异常提示': 'No alerts',
  '{n} 条提醒': '{n} alerts',
  '周期整体规律': 'Your cycle is fairly regular',
  '周期波动偏大': 'Your cycle is quite variable',
  '症状记录是当前最值得关注的信息':
      'Your symptom logs are the most informative signal right now',
  '记录仍在积累': 'Your logs are still building up',
  '建议关注异常提示，必要时咨询医生。':
      'Pay attention to the alerts and see a doctor if needed.',
  '建议继续记录并留意变化。': 'Keep logging and watching for changes.',
  '整体趋势平稳，继续保持记录。': 'The overall trend looks stable; keep logging.',
  '基于 {days} 天记录与 {cycles} 轮周期：{finding} {suggestion}':
      'Based on {days} days of logs and {cycles} cycles: {finding} {suggestion}',
  '较高': 'High',
  '一般': 'Moderate',
  '较低': 'Low',

  // —— AI 智能分析：页面与云端深度分析 ——
  'AI 智能分析': 'AI analysis',
  '综合周期、症状与情绪生成个性化解读':
      'Personalized insights from your cycle, symptoms, and mood',
  '请基于以下脱敏聚合数据，输出一个 JSON 对象，不要输出 JSON 之外的任何文字，也不要使用 Markdown 代码块围栏。JSON 结构为：{"summary":"一句话总体结论","sections":[{"title":"小标题","points":["要点"]}],"suggestions":["日常建议"],"attention":["需要关注的点"]}。要求：1）sections 覆盖周期规律与预测、症状/情绪/痛感解读；2）只依据提供的数据，不要臆造具体日期或数值；3）不给出诊断或用药建议；4）内容使用当前界面语言。':
      'Based only on the de-identified aggregate data below, output a JSON object only—no text outside the JSON and no Markdown code fences. Use this structure: {"summary":"one-sentence overall conclusion","sections":[{"title":"heading","points":["point"]}],"suggestions":["daily suggestion"],"attention":["point to watch"]}. Requirements: 1) sections must cover cycle regularity and prediction plus symptom/mood/pain interpretation; 2) use only the data provided and do not invent dates or values; 3) do not give a diagnosis or medication advice; 4) write the content in English.',
  '已取消发送，仅展示本地分析。': 'Sending canceled. Showing local analysis only.',
  '联网授权已关闭，已使用本地解读': 'Online access is off; using local insights.',
  '云端分析暂不可用，已保留本地分析。':
      'Cloud analysis is unavailable; local analysis has been kept.',
  '本地分析': 'Local analysis',
  '置信度 {level}': 'Confidence: {level}',
  '已生成 · {time}': 'Generated · {time}',
  '云端深度分析': 'Cloud deep analysis',
  '云端生成': 'Cloud generated',
  '仅发送脱敏聚合数据，发送前会再次预览确认。':
      'Only de-identified aggregate data is sent, with a preview and confirmation first.',
  '开启联网增强后可获得更个性化的自然语言解读。':
      'Turn on online enhancement for a more personalized natural-language analysis.',
  '分析中…': 'Analyzing…',
  '生成深度分析': 'Generate deep analysis',
  '去开启联网增强': 'Turn on online enhancement',
  '深度分析结果': 'Deep analysis result',
  '暂未生成云端分析': 'No cloud analysis generated yet',
  '重新生成': 'Regenerate',
  '模型 {model} · 生成于 {time}': 'Model {model} · Generated {time}',
  '生成于 {time}': 'Generated {time}',
  '需要关注': 'Points to watch',
  '日常建议': 'Daily suggestions',
  '本次分析基于本机记录；云端仅发送聚合统计，不含具体日期、备注、精确体重或自定义标签原文。':
      'This analysis is based on on-device records. Cloud requests contain only aggregate stats—no dates, notes, exact weight, or raw custom labels.',

  // —— AI 智慧分析：多维关联（第十八轮） ——
  '周期趋势': 'Cycle trend',
  '最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，相差约 {diff} 天，建议继续观察周期变化。':
      'Over the last {n} cycles the average is {recent} days, versus {earlier} days in the earlier {m} cycles—about {diff} days apart. Keep observing cycle changes.',
  '最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，整体基本一致。':
      'Over the last {n} cycles the average is {recent} days, versus {earlier} days in the earlier {m} cycles; overall they are consistent.',
  '近期 {n} 天': 'Recent {n} days',
  '此前 {n} 天': 'Earlier {n} days',
  '其中 {n} 天同时记录到中度及以上痛感与低落/焦虑/易怒情绪，占高痛感日的 {pct}%。共现不代表因果，可留意两者是否相互影响。':
      'On {n} of the high-pain days ({pct}%), you also logged low, anxious, or irritable mood. Co-occurrence is not causation; notice whether they affect each other.',
  '痛感+情绪低落 {n} 天': 'Pain + low mood {n} days',
  '睡眠与症状': 'Sleep and symptoms',
  '有症状的日子平均睡眠 {a} 小时，无症状日 {b} 小时，相差约 {diff} 小时；睡眠不足可能放大不适感，建议优先保证睡眠。':
      'On days with symptoms, average sleep was {a} hours, versus {b} hours on days without symptoms—about {diff} hours less. Poor sleep may amplify discomfort; prioritize sleep.',
  '有症状日平均睡眠 {a} 小时，无症状日 {b} 小时；暂未发现睡眠不足与症状加重的明显关联。':
      'Average sleep was {a} hours on symptom days and {b} hours on other days; no clear link between short sleep and worse symptoms was found.',
  '有症状日 {a} 小时': 'Symptom days {a} h',
  '无症状日 {b} 小时': 'Other days {b} h',

  // —— 分析报告导出 / 多轮追问（第十八轮） ——
  '导出报告': 'Export report',
  '分享报告': 'Share report',
  '报告已保存：{path}': 'Report saved: {path}',
  '报告生成失败：{error}': 'Failed to generate report: {error}',
  '分享失败，报告已保存到：{path}': 'Sharing failed. The report was saved to: {path}',
  '继续追问': 'Ask follow-up',
  '基于当前记录继续问，回答仅供参考':
      'Ask follow-ups based on your records; answers are for reference only',
  '输入追问…': 'Type a follow-up…',
  '发送': 'Send',
  '追问失败，请稍后重试。': 'Follow-up failed. Please try again later.',
  '本地回答': 'Local answer',
  '云端回答': 'Cloud answer',
  'AI 智能分析报告': 'AI analysis report',
  '分析置信度：{level}': 'Analysis confidence: {level}',
};

const Map<String, String> twInsights = <String, String>{
  // —— 洞察頁：時間範圍 / 標題 ——
  '{n}天': '{n}天',
  '本周期': '本週期',
  '趋势': '趨勢',

  // —— 空態報告 ——
  '专属报告即将生成': '專屬報告即將產生',
  '记录至少一个完整周期后，这里会生成你的专属分析报告': '紀錄至少一個完整週期後，這裡會產生你的專屬分析報告。',

  // —— 使用模式說明 ——
  '备孕模式：关注易孕窗口与排卵日，建议同时记录基础体温与排卵试纸。': '備孕模式：關注易孕窗口與排卵日，建議同時紀錄基礎體溫與排卵試紙。',
  '安全期避孕失败率较高，本预测不能替代任何避孕手段。': '安全期避孕失敗率較高，本預測不能替代任何避孕手段。',
  '建议连续记录基础体温与排卵试纸；体温升高 0.3–0.5℃ 常提示已排卵。':
      '建議連續紀錄基礎體溫與排卵試紙；體溫升高 0.3–0.5℃ 常提示已排卵。',
  '排卵日 {date} · {source}': '排卵日 {date} · {source}',
  '预测': '預測',
  '排卵试纸已测': '排卵試紙已測',
  '体温已确认': '體溫已確認',

  // —— 易孕期 ——
  '易孕期 {start}–{end} · 排卵日 {ovulation}{source}':
      '易孕期 {start}–{end} · 排卵日 {ovulation}{source}',
  '记录两次经期后，这里会显示易孕期与排卵日推算。': '紀錄兩次經期後，這裡會顯示易孕期與排卵日推算。',

  // —— 預測說明 ——
  '预计 {day} · ±{days} 天': '預計 {day} · ±{days} 天',
  '根据你最近 {n} 次周期推算，前后可能浮动 {days} 天': '根據你最近 {n} 次週期推算，前後可能浮動 {days} 天',
  '样本充足、周期波动小': '樣本充足、週期波動小',
  '周期有一定波动': '週期有一定波動',
  '样本较少或波动较大': '樣本較少或波動較大',

  // —— 統計標籤 ——
  '平均周期': '平均週期',
  '平均经期': '平均經期',
  '周期波动': '週期波動',

  // —— 週期長度對比 ——
  '周期长度对比': '週期長度對比',
  '{n} 个周期': '{n} 個週期',
  '高于平均的周期以粉色标示，点按柱子查看与平均值的差异': '高於平均的週期以粉色標示，點按柱子查看與平均值的差異',
  '与平均持平': '與平均持平',
  '平均 {avg} 天（{delta}）': '平均 {avg} 天（{delta}）',
  '平均 {avg} 天': '平均 {avg} 天',

  // —— 常見症狀 ——
  '常见症状': '常見症狀',
  '每日症状组成（按记录天数堆叠，随上方时间范围联动）': '每日症狀組成（依紀錄天數堆疊，隨上方時間範圍連動）',
  '记录症状后显示你的高频困扰': '紀錄症狀後顯示你的高頻困擾',
  '无记录': '無紀錄',
  '平均强度：{items}（1 轻 / 2 中 / 3 重）': '平均強度：{items}（1 輕 / 2 中 / 3 重）',
  '记录天数': '紀錄天數',
  '症状类型': '症狀類型',
  '最常见': '最常見',

  // —— 症狀 × 週期階段 ——
  '症状 × 周期阶段': '症狀 × 週期階段',
  '按历史记录统计，看看每个阶段更容易出现哪些不适': '依歷史紀錄統計，看看每個階段更容易出現哪些不適',
  '记录症状并完成一个周期后展示': '紀錄症狀並完成一個週期後顯示',
  '占比按该阶段有症状的天数计算，仅供参考': '占比依該階段有症狀的天數計算，僅供參考',
  '{n} 天有症状': '{n} 天有症狀',
  '其他 {pct}%': '其他 {pct}%',

  // —— 情緒 ——
  '情绪色彩': '情緒色彩',
  '每日情绪组成（按记录天数堆叠，随上方时间范围联动）': '每日情緒組成（依紀錄天數堆疊，隨上方時間範圍連動）',
  '在记一笔里标记心情后展示': '在記一筆裡標記心情後顯示',
  '情绪类型': '情緒類型',

  // —— 痛感 ——
  '痛感分布': '痛感分布',
  '各等级痛感出现的天数': '各等級痛感出現的天數',
  '在记一笔里记录痛感后展示': '在記一筆裡紀錄痛感後顯示',

  // —— 體重與 BMI ——
  '体重与 BMI': '體重與 BMI',
  '设置身高后算 BMI': '設定身高後計算 BMI',
  '在「记一笔」记录每日体重，自动叠加经期；经期前体重通常上升 0.5–1kg 属正常现象':
      '在「記一筆」紀錄每日體重，自動疊加經期；經期前體重通常上升 0.5–1kg 屬正常現象',
  '记录体重后这里会显示趋势曲线': '紀錄體重後這裡會顯示趨勢曲線',
  '最新': '最新',
  '平均': '平均',
  '区间': '區間',
  '偏瘦': '過輕',
  '正常': '正常',
  '超重': '過重',
  '肥胖': '肥胖',

  // —— 週期異常卡 ——
  '不再提示': '不再提示',

  // —— 通用計數 ——
  '{n} 天': '{n} 天',

  // —— 本地洞察 ——
  '以上内容基于历史记录的趋势，非医学预测；如有不适请咨询医生。': '以上內容基於歷史紀錄的趨勢，非醫學預測；如有不適請諮詢醫生。',
  '根据你最近 {count} 轮记录，平均周期约 {avg} 天（范围 {min}–{max} 天），平均经期约 {period} 天。':
      '根據你最近 {count} 輪紀錄，平均週期約 {avg} 天（範圍 {min}–{max} 天），平均經期約 {period} 天。',
  '按此规律，下次经期大约在 {days} 天后。': '按此規律，下次經期大約在 {days} 天後。',
  '当前记录显示经期可能已延迟，建议留意身体变化。': '目前紀錄顯示經期可能已延遲，建議留意身體變化。',
  '{label}（{days} 天）': '{label}（{days} 天）',
  '历史记录中出现较多的症状是：{list}。在「{phase}」阶段尤其可以留意它们与身体状态的关系；这只是记录中的共现现象，不代表确定因果。':
      '歷史紀錄中出現較多的症狀是：{list}。在「{phase}」階段尤其可以留意它們與身體狀態的關係；這只是紀錄中的共現現象，不代表確定因果。',
  '从已有记录看，你在「{phase}」阶段记录到症状约 {days} 天，其中「{symptom}」出现较多。持续记录会让这些提示更贴近你的真实情况。':
      '從已有紀錄看，你在「{phase}」階段紀錄到症狀約 {days} 天，其中「{symptom}」出現較多。持續紀錄會讓這些提示更貼近你的真實情況。',
  '关于你问到的问题，科普资料里提到——{picked}': '關於你問到的問題，科普資料裡提到——{picked}',
  '你目前的记录还比较少，暂时给不出可靠的解读。坚持记录几次周期与身体感受后，我会在这里给出基于你自己的趋势提示。':
      '你目前的紀錄還比較少，暫時給不出可靠的解讀。堅持紀錄幾次週期與身體感受後，我會在這裡給出基於你自己的趨勢提示。',

  // —— 症狀趨勢 ——
  '基于历史记录的趋势，非医学预测；如有不适请咨询医生。': '基於歷史紀錄的趨勢，非醫學預測；如有不適請諮詢醫生。',
  '过去记录中，{phase}「{symptom}」出现较多（{days}/{total} 天）。{disclaimer}':
      '過去紀錄中，{phase}「{symptom}」出現較多（{days}/{total} 天）。{disclaimer}',

  // —— AI 智慧分析：本地規則結論 ——
  '以上分析基于你的历史记录自动生成，仅供健康参考，不构成医疗诊断或治疗建议。':
      '以上分析基於你的歷史紀錄自動產生，僅供健康參考，不構成醫療診斷或治療建議。',
  '数据还不足': '資料還不足',
  '连续记录至少两个完整周期后，这里会生成更可靠的分析；先从记录今天的状态开始吧。':
      '連續紀錄至少兩個完整週期後，這裡會產生更可靠的分析；先從紀錄今天的狀態開始吧。',
  '已记录 {n} 天': '已紀錄 {n} 天',
  '记录还不足以生成可靠分析，建议先积累至少两个完整周期。': '紀錄還不足以產生可靠分析，建議先累積至少兩個完整週期。',
  '数据不足': '資料不足',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，整体比较规律。':
      '最近 {count} 輪平均週期 {avg} 天，最長與最短相差 {spread} 天，整體相當規律。',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，存在一定波动，建议继续记录观察。':
      '最近 {count} 輪平均週期 {avg} 天，最長與最短相差 {spread} 天，存在一定波動，建議繼續紀錄觀察。',
  '最近 {count} 轮平均周期 {avg} 天，最长与最短相差 {spread} 天，波动偏大；如持续不规律，建议咨询医生。':
      '最近 {count} 輪平均週期 {avg} 天，最長與最短相差 {spread} 天，波動偏大；如持續不規律，建議諮詢醫師。',
  '预计下次经期约在 {days} 天后。': '預計下次經期約在 {days} 天後。',
  '按记录推算，经期可能已延迟约 {days} 天。': '按紀錄推算，經期可能已延遲約 {days} 天。',
  '今天接近预计经期。': '今天接近預計經期。',
  '周期规律': '週期規律',
  '波动 {spread} 天': '波動 {spread} 天',
  '平均经期 {period} 天': '平均經期 {period} 天',
  '在「{phase}」阶段，你记录较多的症状是 {list}。这是历史记录中的共现趋势，不代表确定因果。':
      '在「{phase}」階段，你紀錄較多的症狀是 {list}。這是歷史紀錄中的共現趨勢，不代表確定因果。',
  '症状与阶段': '症狀與階段',
  '出现较多的情绪是「{mood}」（{days} 天）。': '出現較多的情緒是「{mood}」（{days} 天）。',
  '有 {days} 天记录到中度及以上痛感；如果痛感影响日常生活，建议咨询医生。':
      '有 {days} 天紀錄到中度以上痛感；如果痛感影響日常生活，建議諮詢醫師。',
  '痛感记录以轻度为主，继续观察即可。': '痛感紀錄以輕度為主，繼續觀察即可。',
  '中重度痛感 {days} 天': '中重度痛感 {days} 天',
  '情绪与痛感': '情緒與痛感',
  '平均睡眠约 {hours} 小时，偏少；睡眠不足可能影响情绪与周期稳定，建议尽量保证 7–8 小时。':
      '平均睡眠約 {hours} 小時，偏少；睡眠不足可能影響情緒與週期穩定，建議盡量保證 7–8 小時。',
  '平均睡眠约 {hours} 小时，偏多；如长期嗜睡并伴随乏力，可以留意。':
      '平均睡眠約 {hours} 小時，偏多；如長期嗜睡並伴隨乏力，可以留意。',
  '平均睡眠约 {hours} 小时，处于较合适范围。': '平均睡眠約 {hours} 小時，處於較合適範圍。',
  '睡眠 {hours} 小时': '睡眠 {hours} 小時',
  '基础体温均值约 {bbt} ℃，可用于观察排卵后的升温趋势。': '基礎體溫均值約 {bbt} ℃，可用於觀察排卵後的升溫趨勢。',
  '基础体温 {bbt} ℃': '基礎體溫 {bbt} ℃',
  '生活方式': '生活方式',
  '健康提醒': '健康提醒',
  '本次分析未发现明显的周期异常信号，继续保持记录即可。': '本次分析未發現明顯的週期異常訊號，繼續保持紀錄即可。',
  '暂无异常提示': '暫無異常提示',
  '{n} 条提醒': '{n} 條提醒',
  '周期整体规律': '週期整體規律',
  '周期波动偏大': '週期波動偏大',
  '症状记录是当前最值得关注的信息': '症狀紀錄是目前最值得關注的資訊',
  '记录仍在积累': '紀錄仍在累積',
  '建议关注异常提示，必要时咨询医生。': '建議關注異常提示，必要時諮詢醫師。',
  '建议继续记录并留意变化。': '建議繼續紀錄並留意變化。',
  '整体趋势平稳，继续保持记录。': '整體趨勢平穩，繼續保持紀錄。',
  '基于 {days} 天记录与 {cycles} 轮周期：{finding} {suggestion}':
      '基於 {days} 天紀錄與 {cycles} 輪週期：{finding} {suggestion}',
  '较高': '較高',
  '一般': '一般',
  '较低': '較低',

  // —— AI 智慧分析：頁面與雲端深度分析 ——
  'AI 智能分析': 'AI 智慧分析',
  '综合周期、症状与情绪生成个性化解读': '綜合週期、症狀與情緒產生個人化解讀',
  '请基于以下脱敏聚合数据，输出一个 JSON 对象，不要输出 JSON 之外的任何文字，也不要使用 Markdown 代码块围栏。JSON 结构为：{"summary":"一句话总体结论","sections":[{"title":"小标题","points":["要点"]}],"suggestions":["日常建议"],"attention":["需要关注的点"]}。要求：1）sections 覆盖周期规律与预测、症状/情绪/痛感解读；2）只依据提供的数据，不要臆造具体日期或数值；3）不给出诊断或用药建议；4）内容使用当前界面语言。':
      '請基於以下去識別化聚合資料，輸出一個 JSON 物件，不要輸出 JSON 以外的任何文字，也不要使用 Markdown 程式碼圍欄。JSON 結構為：{"summary":"一句話總體結論","sections":[{"title":"小標題","points":["要點"]}],"suggestions":["日常建議"],"attention":["需要關注的重點"]}。要求：1）sections 覆蓋週期規律與預測、症狀/情緒/痛感解讀；2）只依據提供的資料，不要臆造具體日期或數值；3）不給出診斷或用藥建議；4）內容使用目前介面語言。',
  '已取消发送，仅展示本地分析。': '已取消傳送，僅顯示本地分析。',
  '联网授权已关闭，已使用本地解读': '聯網授權已關閉，已使用本地解讀',
  '云端分析暂不可用，已保留本地分析。': '雲端分析暫不可用，已保留本地分析。',
  '本地分析': '本地分析',
  '置信度 {level}': '置信度 {level}',
  '已生成 · {time}': '已產生 · {time}',
  '云端深度分析': '雲端深度分析',
  '云端生成': '雲端產生',
  '仅发送脱敏聚合数据，发送前会再次预览确认。': '僅傳送去識別化聚合資料，傳送前會再次預覽確認。',
  '开启联网增强后可获得更个性化的自然语言解读。': '開啟聯網增強後可獲得更多個人化的自然語言解讀。',
  '分析中…': '分析中…',
  '生成深度分析': '產生深度分析',
  '去开启联网增强': '去開啟聯網增強',
  '深度分析结果': '深度分析結果',
  '暂未生成云端分析': '尚未產生雲端分析',
  '重新生成': '重新產生',
  '模型 {model} · 生成于 {time}': '模型 {model} · 產生於 {time}',
  '生成于 {time}': '產生於 {time}',
  '需要关注': '需要關注',
  '日常建议': '日常建議',
  '本次分析基于本机记录；云端仅发送聚合统计，不含具体日期、备注、精确体重或自定义标签原文。':
      '本次分析基於本機紀錄；雲端僅傳送聚合統計，不含具體日期、備註、精確體重或自訂標籤原文。',

  // —— AI 智慧分析：多維關聯（第十八輪） ——
  '周期趋势': '週期趨勢',
  '最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，相差约 {diff} 天，建议继续观察周期变化。':
      '最近 {n} 輪平均 {recent} 天，較早前 {m} 輪平均 {earlier} 天，相差約 {diff} 天，建議繼續觀察週期變化。',
  '最近 {n} 轮平均 {recent} 天，较早前 {m} 轮平均 {earlier} 天，整体基本一致。':
      '最近 {n} 輪平均 {recent} 天，較早前 {m} 輪平均 {earlier} 天，整體基本一致。',
  '近期 {n} 天': '近期 {n} 天',
  '此前 {n} 天': '此前 {n} 天',
  '其中 {n} 天同时记录到中度及以上痛感与低落/焦虑/易怒情绪，占高痛感日的 {pct}%。共现不代表因果，可留意两者是否相互影响。':
      '其中 {n} 天同時紀錄到中度以上痛感與低落/焦慮/易怒情緒，佔高痛感日的 {pct}%。共現不代表因果，可留意兩者是否相互影響。',
  '痛感+情绪低落 {n} 天': '痛感+情緒低落 {n} 天',
  '睡眠与症状': '睡眠與症狀',
  '有症状的日子平均睡眠 {a} 小时，无症状日 {b} 小时，相差约 {diff} 小时；睡眠不足可能放大不适感，建议优先保证睡眠。':
      '有症狀的日子平均睡眠 {a} 小時，無症狀日 {b} 小時，相差約 {diff} 小時；睡眠不足可能放大不適感，建議優先保證睡眠。',
  '有症状日平均睡眠 {a} 小时，无症状日 {b} 小时；暂未发现睡眠不足与症状加重的明显关联。':
      '有症狀日平均睡眠 {a} 小時，無症狀日 {b} 小時；暫未發現睡眠不足與症狀加重的明顯關聯。',
  '有症状日 {a} 小时': '有症狀日 {a} 小時',
  '无症状日 {b} 小时': '無症狀日 {b} 小時',

  // —— 分析報告匯出 / 多輪追問（第十八輪） ——
  '导出报告': '匯出報告',
  '分享报告': '分享報告',
  '报告已保存：{path}': '報告已儲存：{path}',
  '报告生成失败：{error}': '報告產生失敗：{error}',
  '分享失败，报告已保存到：{path}': '分享失敗，報告已儲存到：{path}',
  '继续追问': '繼續追問',
  '基于当前记录继续问，回答仅供参考': '基於目前紀錄繼續問，回答僅供參考',
  '输入追问…': '輸入追問…',
  '发送': '傳送',
  '追问失败，请稍后重试。': '追問失敗，請稍後再試。',
  '本地回答': '本地回答',
  '云端回答': '雲端回答',
  'AI 智能分析报告': 'AI 智慧分析報告',
  '分析置信度：{level}': '分析置信度：{level}',
};
