/// 记录 / 日历页面文案。
///
/// 由对应迁移任务补充词条；缺词时自动回落中文。
const Map<String, String> enLogCalendar = <String, String>{
  // —— 记录页：通用 / 保存 / 删除 ——
  '删除这一天的记录': 'Delete this day\'s log',
  '删除后无法恢复，确定继续？': 'This can\'t be undone. Continue?',
  '删除记录': 'Delete log',
  '保存失败，请重试': 'Save failed. Try again.',

  // —— 记录页：经期 / 流量 ——
  '今天来月经了吗？': 'Did your period start today?',
  '正在经期': 'On period',
  '流量强度': 'Flow intensity',
  '流量': 'Flow',
  '备注': 'Note',
  '写点什么（可选）': 'Write something (optional)',

  // —— 记录页：痛感 / 情绪 ——
  '痛感等级': 'Pain level',
  '痛感：{level}': 'Pain: {level}',
  '痛感': 'Pain',
  '今天的情绪': 'Today\'s mood',

  // —— 记录页：症状 ——
  '身体症状': 'Physical symptoms',
  '症状强度': 'Symptom intensity',
  '1 轻 · 2 中 · 3 重': '1 Mild · 2 Moderate · 3 Severe',

  // —— 记录页：身体指标 / 备孕 ——
  '体重（可选）': 'Weight (optional)',
  '例如 52.5': 'e.g. 52.5',
  '备孕与身体指标（可选）': 'Fertility and body metrics (optional)',
  '基础体温，例如 36.6': 'BBT, e.g. 36.6',
  '睡眠时长，例如 7.5': 'Sleep duration, e.g. 7.5',
  '宫颈粘液': 'Cervical mucus',
  '排卵试纸': 'Ovulation test',
  '经期观察': 'Period observations',
  '有血块': 'Clots',

  // —— 记录页：自定义标签 ——
  '＋ 自定义{kind}': '+ Custom {kind}',
  '添加自定义{kind}': 'Add custom {kind}',
  '输入{kind}名称': 'Enter {kind} name',

  // —— 日历页 ——
  '点击高亮的「今天」开始你的第一次记录': 'Tap the highlighted "Today" to start your first entry',
  '这一天还没有记录': 'No entry for this day yet',
  '无（非经期）': 'None (not on period)',
  '未记录': 'Not recorded',
  '在此日记录 / 编辑': 'Log / edit this day',
  '排卵': 'Ovulation',
  '易孕{n}': 'Fertile {n}',
  '下次经期': 'Next period',
  '排卵日依据：{source}': 'Ovulation source: {source}',
  '预测': 'Predicted',
  '排卵试纸已测': 'LH test confirmed',
  '体温已确认': 'BBT confirmed',
  '易孕/排卵': 'Fertile / ovulation',
  '、': ', ',
};

const Map<String, String> twLogCalendar = <String, String>{
  // —— 紀錄頁：通用 / 儲存 / 刪除 ——
  '删除这一天的记录': '刪除這一天的紀錄',
  '删除后无法恢复，确定继续？': '刪除後無法復原，確定繼續？',
  '删除记录': '刪除紀錄',
  '保存失败，请重试': '儲存失敗，請重試',

  // —— 紀錄頁：經期 / 流量 ——
  '今天来月经了吗？': '今天來月經了嗎？',
  '正在经期': '正在經期',
  '流量强度': '流量強度',
  '流量': '流量',
  '备注': '備註',
  '写点什么（可选）': '寫點什麼（可選）',

  // —— 紀錄頁：痛感 / 情緒 ——
  '痛感等级': '痛感等級',
  '痛感：{level}': '痛感：{level}',
  '痛感': '痛感',
  '今天的情绪': '今天的情緒',

  // —— 紀錄頁：症狀 ——
  '身体症状': '身體症狀',
  '症状强度': '症狀強度',
  '1 轻 · 2 中 · 3 重': '1 輕 · 2 中 · 3 重',

  // —— 紀錄頁：身體指標 / 備孕 ——
  '体重（可选）': '體重（可選）',
  '例如 52.5': '例如 52.5',
  '备孕与身体指标（可选）': '備孕與身體指標（可選）',
  '基础体温，例如 36.6': '基礎體溫，例如 36.6',
  '睡眠时长，例如 7.5': '睡眠時長，例如 7.5',
  '宫颈粘液': '宮頸黏液',
  '排卵试纸': '排卵試紙',
  '经期观察': '經期觀察',
  '有血块': '有血塊',

  // —— 紀錄頁：自訂標籤 ——
  '＋ 自定义{kind}': '＋ 自訂{kind}',
  '添加自定义{kind}': '新增自訂{kind}',
  '输入{kind}名称': '輸入{kind}名稱',

  // —— 日曆頁 ——
  '点击高亮的「今天」开始你的第一次记录': '點擊高亮的「今天」開始你的第一次紀錄',
  '这一天还没有记录': '這一天還沒有紀錄',
  '无（非经期）': '無（非經期）',
  '未记录': '未記錄',
  '在此日记录 / 编辑': '在此日紀錄 / 編輯',
  '排卵': '排卵',
  '易孕{n}': '易孕{n}',
  '下次经期': '下次經期',
  '排卵日依据：{source}': '排卵日依據：{source}',
  '预测': '預測',
  '排卵试纸已测': '排卵試紙已測',
  '体温已确认': '體溫已確認',
  '易孕/排卵': '易孕/排卵',
  '、': '、',
};
