/// 服务层文案：通知 / 报告 / 导出 / WebDAV / AI / 认证错误。
///
/// 由对应迁移任务补充词条；缺词时自动回落中文。
/// **不要翻译** CSV 表头、SQL、存储 key、数据库表 / 字段名、API JSON 字段、
/// 文件扩展名与加密格式标识。
const Map<String, String> enServices = <String, String>{
  // —— AI 顾问页 ——
  '你好，我是知序顾问。默认完全离线为你解读周期与症状；如需更个性化的解读，可在「我的 → AI 接口」中主动开启联网授权（自带 Key、发送前可预览）。':
      "Hi, I'm the Zhixu advisor. By default I interpret your cycle and symptoms fully offline. For more personalized insights, turn on online access in \"Me → AI endpoint\" (bring your own key; preview before sending).",
  'AI 接口配置': 'AI endpoint settings',
  '已授权联网 · 每次发送前会预览并二次确认':
      'Online access on · Preview and confirm before each send',
  '本地模式 · 完全离线，零网络请求': 'Local mode · Fully offline, zero network requests',
  '降级提示：{reason}': 'Degraded: {reason}',
  '问问你的周期或症状…': 'Ask about your cycle or symptoms…',

  // —— AI 接口配置页 ——
  '请先填写 API Key（仅保存在系统安全存储）':
      'Add an API key first (stored only in secure system storage)',
  '请输入 API Key': 'Enter an API key',
  'Key 已保存到系统安全存储（不在备份 / PDF / 日志中）':
      'Key saved to secure system storage (excluded from backups / PDFs / logs)',
  'BaseURL 需以 http:// 或 https:// 开头':
      'BaseURL must start with http:// or https://',
  '请填写模型 ID': 'Enter a model ID',
  '保存失败，请重试': 'Save failed. Try again',
  '端点已保存': 'Endpoint saved',
  '已撤销联网授权并删除 Key，恢复本地模式':
      'Online access revoked and key deleted; back to local mode',
  '撤销联网授权': 'Revoke online access',
  '将删除本机保存的 API Key 并关闭联网能力，AI 顾问将回退为完全本地解读。':
      'This deletes the API key stored on this device and turns off online access. The AI advisor will fall back to fully local insights.',
  '确认撤销': 'Revoke',
  'AI 接口': 'AI endpoint',
  '联网增强': 'Online enhancement',
  'API Key（BYOK）': 'API key (BYOK)',
  '已保存，留空则不修改': 'Saved. Leave blank to keep unchanged',
  '显示 Key': 'Show key',
  '隐藏 Key': 'Hide key',
  '保存 Key': 'Save key',
  '服务端点': 'Service endpoint',
  'OpenAI 兼容接口地址与模型 id': 'OpenAI-compatible API URL and model ID',
  '服务商 BaseURL': 'Provider BaseURL',
  '模型 ID': 'Model ID',
  '保存端点': 'Save endpoint',
  '撤销授权': 'Revoke access',
  '删除本机 Key 并关闭联网能力':
      'Delete the key on this device and turn off online access',
  '撤销联网授权并删除 Key': 'Revoke online access and delete key',

  // —— WebDAV 云同步页 ——
  'WebDAV 地址需以 http:// 或 https:// 开头':
      'WebDAV URL must start with http:// or https://',
  '请填写 WebDAV 用户名': 'Enter your WebDAV username',
  '请填写 WebDAV 密码': 'Enter your WebDAV password',
  '请设置同步密码（至少 6 位）': 'Set a sync password (at least 6 characters)',
  '同步密码至少 6 位': 'Sync password must be at least 6 characters',
  '已保存配置（密码仅存系统安全存储）':
      'Configuration saved (passwords are stored only in secure system storage)',
  '请先填写 WebDAV 地址': 'Enter the WebDAV URL first',
  '请先填写 WebDAV 用户名': 'Enter your WebDAV username first',
  '请先填写或保存 WebDAV 密码': 'Enter or save your WebDAV password first',
  '连接成功，可以上传或恢复备份': 'Connected. You can upload or restore a backup now',
  '连接失败：{error}': 'Connection failed: {error}',
  '已上传 {n} 条记录（同步密码加密）': 'Uploaded {n} records (encrypted with sync password)',
  '上传失败：{error}': 'Upload failed: {error}',
  '从云端恢复': 'Restore from cloud',
  '将用云端备份覆盖本机记录与设置。\n恢复前会自动做一次本地备份。':
      'This will overwrite local records and settings with the cloud backup.\nA local backup is created automatically before restoring.',
  '确认恢复': 'Restore',
  '同步状态': 'Sync status',
  '尚未同步 · 仅手动操作时联网': 'Not synced yet · Connects only when you act manually',
  '测试连接': 'Test connection',
  '服务器配置': 'Server settings',
  '地址填目录（不含文件名），密码只存系统安全存储':
      'Enter the directory (no file name); passwords are stored only in secure system storage',
  'WebDAV 地址': 'WebDAV URL',
  '用户名': 'Username',
  'WebDAV 密码': 'WebDAV password',
  '服务器密码': 'Server password',
  '显示密码': 'Show password',
  '隐藏密码': 'Hide password',
  '同步密码': 'Sync password',
  '至少 6 位，用于加密云端备份': 'At least 6 characters; encrypts the cloud backup',
  '保存配置': 'Save settings',
  '云端备份': 'Cloud backup',
  '上传或恢复都会用同步密码加密 / 解密，云端不存明文':
      'Upload and restore both encrypt / decrypt with the sync password; the cloud never stores plaintext',
  '立即上传': 'Upload now',
  '已恢复 {n} 条记录（恢复前已自动本地备份）':
      'Restored {n} records (a local backup was created automatically)',
  '恢复失败：{error}': 'Restore failed: {error}',
  '说明': 'Notes',
  '• 仅在你点击按钮时联网，不做后台自动同步\n• 云端文件名固定为 zhixu_sync.zhixu，上传会覆盖旧文件\n• 同步密码忘记后无法解密云端备份，请自行妥善保管\n• WebDAV 密码与同步密码不进入备份 / CSV / PDF':
      '• Connects only when you tap a button; no background auto-sync\n• The cloud file is always zhixu_sync.zhixu; uploading overwrites the old file\n• Without the sync password the cloud backup cannot be decrypted—keep it safe\n• WebDAV and sync passwords are never included in backups / CSV / PDFs',

  // —— AI 服务状态 / 降级 ——
  '联网授权已关闭或 Key 缺失，已使用本地解读':
      'Online access is off or the key is missing; using local insights',
  '未找到有效的 API Key，已使用本地解读': 'No valid API key found; using local insights',
  'AI 生成，仅供参考；如有不适请咨询医生。':
      'AI-generated for reference only. See a doctor if you feel unwell.',
  '云端解读暂不可用，已使用本地解读': 'Cloud insights are unavailable; using local insights',
  '未提供': 'Not provided',

  // —— LLM 网络层 ——
  'API Key 无效或已过期，已切换为本地解读':
      'The API key is invalid or expired; switched to local insights',
  '服务暂不可用（{status}），已切换为本地解读':
      'Service unavailable ({status}); switched to local insights',
  '服务返回内容为空，已切换为本地解读':
      'The service returned an empty response; switched to local insights',
  '服务返回内容无法解析，已切换为本地解读':
      'Could not parse the service response; switched to local insights',
  '网络连接失败，已切换为本地解读': 'Network connection failed; switched to local insights',
  '当前无网络连接，已切换为本地解读': 'No network connection; switched to local insights',

  // —— WebDAV 服务错误 ——
  '请先保存 WebDAV 密码': 'Save the WebDAV password first',
  '{action}超时，请检查网络或服务器地址':
      '{action} timed out. Check your network or server URL',
  '{action}失败：无法连接服务器（{error}）':
      '{action} failed: cannot connect to the server ({error})',
  '{action}失败：{error}': '{action} failed: {error}',
  '认证失败：请检查用户名或密码': 'Authentication failed: check your username or password',
  '服务器拒绝访问：请检查目录权限': 'Server denied access: check directory permissions',
  '云端还没有同步文件，请先上传': 'No sync file in the cloud yet. Upload one first',
  '云端目录不存在：请检查地址，或在服务器上先创建该目录':
      'Cloud directory not found: check the URL or create the directory on the server',
  '服务器不支持 WebDAV，请确认地址是 WebDAV 服务':
      'The server does not support WebDAV. Make sure the URL is a WebDAV service',
  '云端空间不足，无法上传': 'Not enough cloud space to upload',
  '{action}失败：服务器返回状态码 {status}':
      '{action} failed: server returned status {status}',
  '连接测试': 'Connection test',
  '上传': 'Upload',
  '下载': 'Download',

  // —— 备份 / 恢复 / 导出错误 ——
  '备份密码不能为空': 'Backup password cannot be empty',
  '备份文件不是有效的 JSON：{error}': 'Backup file is not valid JSON: {error}',
  '备份文件格式不正确': 'Backup file format is invalid',
  '请输入备份密码': 'Enter the backup password',
  '加密备份不是有效的 JSON：{error}': 'Encrypted backup is not valid JSON: {error}',
  '加密备份格式不正确': 'Encrypted backup format is invalid',
  '不是知序加密备份文件': 'Not a Zhixu encrypted backup file',
  '加密备份版本过新（{version}），请升级 App 后再恢复':
      'Encrypted backup version is too new ({version}). Update the app before restoring',
  '加密备份缺少必要字段': 'Encrypted backup is missing required fields',
  '加密备份字段损坏': 'Encrypted backup fields are corrupted',
  '密码错误或备份文件已损坏': 'Incorrect password or the backup file is corrupted',
  '备份解密失败：{error}': 'Backup decryption failed: {error}',
  '备份内容格式不正确：{error}': 'Backup content format is invalid: {error}',
  '备份内容格式不正确': 'Backup content format is invalid',
  '不是知序的备份文件': 'Not a Zhixu backup file',
  '备份版本过新（{version}），请升级 App 后再恢复':
      'Backup version is too new ({version}). Update the app before restoring',
  '备份缺少有效的设置数据': 'Backup is missing valid settings data',
  '设置数据解析失败：{error}': 'Failed to parse settings data: {error}',
  '备份缺少记录列表': 'Backup is missing the records list',
  '第 {n} 条记录格式不正确': 'Record {n} has an invalid format',
  '第 {n} 条记录解析失败：{error}': 'Failed to parse record {n}: {error}',

  // —— 通知 ——
  '周期提醒': 'Cycle reminders',
  '经期与易孕期提醒': 'Period and fertile window reminders',
  '还有 {days} 天可能来月经，记得备好卫生用品～':
      'Your period may start in {days} days — remember to have supplies ready.',
  '易孕期即将开始，留意身体变化':
      'Your fertile window is about to start. Watch for body changes',
  '经期开始': 'Period starting',
  '今天可能是经期第一天，备好卫生用品，对自己温柔点～':
      'Today may be the first day of your period. Have supplies ready and be gentle with yourself',
  '今天是排卵日，留意身体变化并做好规划':
      'Today is ovulation day. Watch for body changes and plan ahead',
  '黄体期将至，情绪与胃口可能波动，提前照顾好自己':
      'Your luteal phase is coming. Mood and appetite may fluctuate—take care of yourself in advance',
  '（{dose}）': ' ({dose})',
  '该服用「{name}」{dose}了': 'Time to take "{name}"{dose}',
  '记录提醒': 'Log reminder',
  '今天还没有记录，花一分钟记下今天的身体状态吧～':
      'No entry yet today. Take a minute to log how your body feels',
  '经期多吃富含铁的食物：瘦肉、菠菜、红枣，帮身体补回流失。':
      'During your period, eat iron-rich foods such as lean meat, spinach, and red dates to help replace what you lose.',
  '适量补钙：深绿蔬菜、豆制品、芝麻都是好来源。':
      'Get enough calcium: leafy greens, soy products, and sesame are good sources.',
  '经前想吃甜食很正常，选黑巧或坚果，比奶茶更稳血糖。':
      'Craving sweets before your period is normal. Choose dark chocolate or nuts—they keep blood sugar steadier than milk tea.',
  '温热的汤羹比冰饮更舒服，给自己一点温柔照顾。':
      'Warm soups feel better than iced drinks. Be gentle with yourself.',
  '维C 帮铁吸收，餐后吃点橙子、猕猴桃刚刚好。':
      'Vitamin C helps iron absorption. An orange or kiwi after a meal is just right.',
  '少盐少重口，能减轻经前水肿和乳房胀痛。':
      'Less salt and less strongly flavored food can ease premenstrual bloating and breast tenderness.',
  '每天喝够温水，代谢更顺、身体更轻盈。':
      'Drink enough warm water every day for smoother metabolism and a lighter feeling.',
  '规律睡眠是稳定内分泌的基础。': 'Regular sleep is the foundation of stable hormones.',
  '适度拉伸，放松紧绷的腰腹。':
      'Stretch moderately to relax a tight lower back and abdomen.',
  '给自己五分钟深呼吸，情绪会稳一点。':
      'Take five minutes to breathe deeply; your mood will settle a little.',
  '散步二十分钟，气血更通畅。': 'Take a 20-minute walk to help your circulation.',
  '记录今天的状态，是了解自己的开始。':
      'Logging how you feel today is the start of understanding yourself.',
  '经前容易疲惫，别硬撑，早点休息。':
      "Fatigue before your period is common. Don't push through—rest early.",

  // —— PDF 周期报告 ——
  '知序 周期健康报告': 'Zhixu Cycle Health Report',
  '生成于 {date}': 'Generated on {date}',
  '本机记录 · 数据仅存储在本机，不上传任何服务器':
      'On-device records · Data stays on this device and is never uploaded to any server',
  '报告范围：{range}': 'Report range: {range}',
  '概览': 'Overview',
  '平均周期': 'Average cycle',
  '平均经期': 'Average period',
  '当前阶段': 'Current phase',
  '预计下次经期': 'Next period',
  '记录两次后预测': 'Predicted after two records',
  '周期长度趋势': 'Cycle length trend',
  '记录两次以上经期后展示趋势': 'Trend appears after two or more periods',
  '月份': 'Month',
  '周期长度(天)': 'Cycle length (days)',
  '常见症状': 'Common symptoms',
  '情绪分布': 'Mood distribution',
  '痛感分布': 'Pain distribution',
  '在「症状」页记录体重后展示': 'Log weight on the "Symptoms" page to see this',
  '最新体重': 'Latest weight',
  '平均体重': 'Average weight',
  '设置身高后计算': 'Set your height to calculate',
  '排卵日约 {ovulation}，易孕期 {startMonth}月{startDay}日–{endMonth}月{endDay}日':
      'Ovulation around {ovulation}; fertile window {startMonth}/{startDay}–{endMonth}/{endDay}',
  '周期异常提醒': 'Cycle anomalies',
  '未检测到明显异常': 'No notable anomalies detected',
  '免责声明：本报告由 知序 依据你本机的记录自动生成，仅供个人健康参考，不构成任何医疗诊断或治疗建议。如有不适或异常，请及时咨询专业医生。':
      'Disclaimer: This report is generated by Zhixu from records on your device. It is for personal health reference only and does not constitute medical diagnosis or treatment advice. If you feel unwell or notice anything unusual, consult a doctor promptly.',
  '近 3 个周期': 'Last 3 cycles',
  '全部记录': 'All records',
  '就医摘要': 'Medical summary',
  '· 周期概览：平均周期 {avg} 天，平均经期 {period} 天，已记录 {count} 轮，当前阶段 {phase}。':
      '· Cycle overview: average cycle {avg} days, average period {period} days, {count} cycles logged, current phase {phase}.',
  '· 高频症状：{list}': '· Frequent symptoms: {list}',
  '· 高频情绪：{list}': '· Frequent moods: {list}',
  '· 痛感分布：{list}': '· Pain distribution: {list}',
  '· BMI 区间：{band}': '· BMI range: {band}',
  '· 异常提醒：{list}': '· Anomaly alerts: {list}',
  '（本报告不含 PIN、密码或 API Key，数据仅存本机）':
      '(This report contains no PIN, password, or API key. Data stays on this device.)',
  '未设置身高 / 体重': 'Height / weight not set',
  '{label} {days}天': '{label} {days} days',
  '{label} {days} 天': '{label} {days} days',
  '云端解读暂不可用，已切换为本地解读':
      'Cloud insights are unavailable. Switched to local insights.',
  '暂无记录': 'No records',

  // —— 生物识别 / 密钥解锁提示 ——
  '开启生物识别解锁': 'Turn on biometric unlock',
  '解锁知序': 'Unlock Zhixu',
  'PIN 不正确': 'Incorrect PIN',
  '未启用生物识别解锁': 'Biometric unlock is not enabled',
  'Hive 数据已使用 PIN 加密，需要先输入密码':
      'Hive data is encrypted with a PIN. Enter your password first',
  'Hive 数据未使用 PIN 加密': 'Hive data is not PIN-encrypted',
  '缺少 Hive 密钥盐，无法解锁': 'Missing Hive key salt; cannot unlock',
  '没有可解锁的 Hive 数据密钥': 'No unlockable Hive data key',
  '缺少 PIN 凭据，无法解锁': 'Missing PIN credentials; cannot unlock',
  'Hive 加密密钥长度异常（期望 {n} 字节）':
      'Hive encryption key has an invalid length (expected {n} bytes)',
  'Hive 设备密钥长度异常（期望 {n} 字节）':
      'Hive device key has an invalid length (expected {n} bytes)',
  'Hive 密钥尚未解锁': 'Hive key is not unlocked yet',

  // —— AI 发送预览 ——
  '本次将发送以下数据（仅为脱敏后的聚合信息）：':
      'The following data will be sent (desensitized aggregates only):',
  '· 周期统计：平均 {avg} 天 / 最短 {min} 天 / 最长 {max} 天 / 平均经期 {period} 天 / 共 {count} 轮':
      '· Cycle stats: average {avg} days / shortest {min} days / longest {max} days / average period {period} days / {count} cycles total',
  '· 当前阶段：{phase}': '· Current phase: {phase}',
  '· 症状频率：{tags}': '· Symptom frequency: {tags}',
  '· 情绪频率：{tags}': '· Mood frequency: {tags}',
  '· 痛感频率：{tags}': '· Pain frequency: {tags}',
  '· 你的问题：{question}': '· Your question: {question}',
  '（不含具体日期、备注、精确体重、自定义标签原文或任何身份信息）':
      '(No specific dates, notes, exact weight, custom label text, or identity information.)',

  // —— 周期异常提醒 ——
  '周期偏短': 'Short cycle',
  '周期偏长': 'Long cycle',
  '周期波动较大': 'Irregular cycle length',
  '经期偏长': 'Long period',
  '经期偏短': 'Short period',
  '出血偏多': 'Heavy bleeding',
  '长期无经期记录': 'Long gap without a period',
  '最短周期 {n} 天（正常 21–35 天），建议留意压力、作息与营养。':
      'Your shortest cycle is {n} days (normal 21–35 days). Watch stress, sleep, and nutrition.',
  '最长周期 {n} 天（正常 21–35 天），如伴随闭经建议就医评估。':
      'Your longest cycle is {n} days (normal 21–35 days). If amenorrhea persists, consider seeing a doctor.',
  '相邻两次周期最长相差 {n} 天（通常波动不超过 7 天），注意作息、压力与体重变化。':
      'The largest gap between consecutive cycles is {n} days (usually within 7). Note sleep, stress, and weight changes.',
  '最长一次经期 {n} 天（通常 2–8 天），持续出血偏久建议记录并咨询医生。':
      'Your longest period lasted {n} days (usually 2–8). Prolonged bleeding is worth tracking and discussing with a doctor.',
  '最短一次经期仅 {n} 天，点滴出血也可能是排卵期出血，注意观察。':
      'Your shortest period was only {n} days. Spotting may also be ovulation bleeding; keep observing.',
  '{date} 那次经期有 {days} 天记录为「量多」，如影响生活建议就医。':
      'The period starting {date} had {days} heavy-flow days. If it affects daily life, consider seeing a doctor.',
  '距上次经期已 {days} 天，如已怀孕或出现闭经，建议咨询医生。':
      'It has been {days} days since your last period. If you may be pregnant or have amenorrhea, consult a doctor.',
  '{text}（仅供参考，不构成医疗诊断。）':
      '{text} (For reference only; not a medical diagnosis.)',

  // —— AI system prompt ——
  '你是一位温和、严谨的女性健康信息助手。只能依据用户提供的脱敏聚合数据进行解读，不得臆造任何具体日期或数值。你的回答是一般性健康信息，不是医疗诊断或治疗建议。使用温和、尊重、非惊吓性的措辞；如涉及异常或不适，建议用户咨询专业医生。不要提及「治好」「一定」「根治」等疗效承诺。':
      'You are a gentle, rigorous women\'s health information assistant. Interpret only the de-identified aggregate data provided by the user; never invent specific dates or values. Your responses are general health information, not medical diagnosis or treatment advice. Use gentle, respectful, non-alarming language; if there are abnormalities or discomfort, suggest consulting a doctor. Do not make curative promises such as "cure", "definitely", or "root out".',
};

const Map<String, String> twServices = <String, String>{
  // —— AI 顧問頁 ——
  '你好，我是知序顾问。默认完全离线为你解读周期与症状；如需更个性化的解读，可在「我的 → AI 接口」中主动开启联网授权（自带 Key、发送前可预览）。':
      '你好，我是知序顧問。預設完全離線為你解讀週期與症狀；如需更個人化的解讀，可在「我的 → AI 介面」中主動開啟聯網授權（自帶 Key、送出前可預覽）。',
  'AI 接口配置': 'AI 介面設定',
  '已授权联网 · 每次发送前会预览并二次确认': '已授權聯網 · 每次送出前會預覽並二次確認',
  '本地模式 · 完全离线，零网络请求': '本機模式 · 完全離線，零網路請求',
  '降级提示：{reason}': '降級提示：{reason}',
  '问问你的周期或症状…': '問問你的週期或症狀…',

  // —— AI 介面設定頁 ——
  '请先填写 API Key（仅保存在系统安全存储）': '請先填寫 API Key（僅儲存在系統安全儲存）',
  '请输入 API Key': '請輸入 API Key',
  'Key 已保存到系统安全存储（不在备份 / PDF / 日志中）': 'Key 已儲存到系統安全儲存（不在備份 / PDF / 紀錄中）',
  'BaseURL 需以 http:// 或 https:// 开头': 'BaseURL 需以 http:// 或 https:// 開頭',
  '请填写模型 ID': '請填寫模型 ID',
  '保存失败，请重试': '儲存失敗，請重試',
  '端点已保存': '端點已儲存',
  '已撤销联网授权并删除 Key，恢复本地模式': '已撤銷聯網授權並刪除 Key，回復本機模式',
  '撤销联网授权': '撤銷聯網授權',
  '将删除本机保存的 API Key 并关闭联网能力，AI 顾问将回退为完全本地解读。':
      '將刪除本機儲存的 API Key 並關閉聯網能力，AI 顧問將回復為完全本機解讀。',
  '确认撤销': '確認撤銷',
  'AI 接口': 'AI 介面',
  '联网增强': '聯網增強',
  'API Key（BYOK）': 'API Key（BYOK）',
  '已保存，留空则不修改': '已儲存，留空則不修改',
  '显示 Key': '顯示 Key',
  '隐藏 Key': '隱藏 Key',
  '保存 Key': '儲存 Key',
  '服务端点': '服務端點',
  'OpenAI 兼容接口地址与模型 id': 'OpenAI 相容介面位址與模型 id',
  '服务商 BaseURL': '服務商 BaseURL',
  '模型 ID': '模型 ID',
  '保存端点': '儲存端點',
  '撤销授权': '撤銷授權',
  '删除本机 Key 并关闭联网能力': '刪除本機 Key 並關閉聯網能力',
  '撤销联网授权并删除 Key': '撤銷聯網授權並刪除 Key',

  // —— WebDAV 雲端同步頁 ——
  'WebDAV 地址需以 http:// 或 https:// 开头': 'WebDAV 位址需以 http:// 或 https:// 開頭',
  '请填写 WebDAV 用户名': '請填寫 WebDAV 使用者名稱',
  '请填写 WebDAV 密码': '請填寫 WebDAV 密碼',
  '请设置同步密码（至少 6 位）': '請設定同步密碼（至少 6 位）',
  '同步密码至少 6 位': '同步密碼至少 6 位',
  '已保存配置（密码仅存系统安全存储）': '已儲存設定（密碼僅存系統安全儲存）',
  '请先填写 WebDAV 地址': '請先填寫 WebDAV 位址',
  '请先填写 WebDAV 用户名': '請先填寫 WebDAV 使用者名稱',
  '请先填写或保存 WebDAV 密码': '請先填寫或儲存 WebDAV 密碼',
  '连接成功，可以上传或恢复备份': '連線成功，可以上傳或還原備份',
  '连接失败：{error}': '連線失敗：{error}',
  '已上传 {n} 条记录（同步密码加密）': '已上傳 {n} 筆紀錄（同步密碼加密）',
  '上传失败：{error}': '上傳失敗：{error}',
  '从云端恢复': '從雲端還原',
  '将用云端备份覆盖本机记录与设置。\n恢复前会自动做一次本地备份。': '將用雲端備份覆蓋本機紀錄與設定。\n還原前會自動做一次本機備份。',
  '确认恢复': '確認還原',
  '同步状态': '同步狀態',
  '尚未同步 · 仅手动操作时联网': '尚未同步 · 僅手動操作時連線',
  '测试连接': '測試連線',
  '服务器配置': '伺服器設定',
  '地址填目录（不含文件名），密码只存系统安全存储': '位址填目錄（不含檔名），密碼只存系統安全儲存',
  'WebDAV 地址': 'WebDAV 位址',
  '用户名': '使用者名稱',
  'WebDAV 密码': 'WebDAV 密碼',
  '服务器密码': '伺服器密碼',
  '显示密码': '顯示密碼',
  '隐藏密码': '隱藏密碼',
  '同步密码': '同步密碼',
  '至少 6 位，用于加密云端备份': '至少 6 位，用於加密雲端備份',
  '保存配置': '儲存設定',
  '云端备份': '雲端備份',
  '上传或恢复都会用同步密码加密 / 解密，云端不存明文': '上傳或還原都會用同步密碼加密 / 解密，雲端不存明文',
  '立即上传': '立即上傳',
  '已恢复 {n} 条记录（恢复前已自动本地备份）': '已還原 {n} 筆紀錄（還原前已自動本機備份）',
  '恢复失败：{error}': '還原失敗：{error}',
  '说明': '說明',
  '• 仅在你点击按钮时联网，不做后台自动同步\n• 云端文件名固定为 zhixu_sync.zhixu，上传会覆盖旧文件\n• 同步密码忘记后无法解密云端备份，请自行妥善保管\n• WebDAV 密码与同步密码不进入备份 / CSV / PDF':
      '• 僅在你點擊按鈕時連線，不做背景自動同步\n• 雲端檔名固定為 zhixu_sync.zhixu，上傳會覆蓋舊檔\n• 同步密碼忘記後無法解密雲端備份，請自行妥善保管\n• WebDAV 密碼與同步密碼不進入備份 / CSV / PDF',

  // —— AI 服務狀態 / 降級 ——
  '联网授权已关闭或 Key 缺失，已使用本地解读': '聯網授權已關閉或 Key 缺失，已使用本機解讀',
  '未找到有效的 API Key，已使用本地解读': '未找到有效的 API Key，已使用本機解讀',
  'AI 生成，仅供参考；如有不适请咨询医生。': 'AI 產生，僅供參考；如有不適請諮詢醫師。',
  '云端解读暂不可用，已使用本地解读': '雲端解讀暫不可用，已使用本機解讀',
  '未提供': '未提供',

  // —— LLM 網路層 ——
  'API Key 无效或已过期，已切换为本地解读': 'API Key 無效或已過期，已切換為本機解讀',
  '服务暂不可用（{status}），已切换为本地解读': '服務暫不可用（{status}），已切換為本機解讀',
  '服务返回内容为空，已切换为本地解读': '服務回傳內容為空，已切換為本機解讀',
  '服务返回内容无法解析，已切换为本地解读': '服務回傳內容無法解析，已切換為本機解讀',
  '网络连接失败，已切换为本地解读': '網路連線失敗，已切換為本機解讀',
  '当前无网络连接，已切换为本地解读': '目前無網路連線，已切換為本機解讀',

  // —— WebDAV 服務錯誤 ——
  '请先保存 WebDAV 密码': '請先儲存 WebDAV 密碼',
  '{action}超时，请检查网络或服务器地址': '{action}逾時，請檢查網路或伺服器位址',
  '{action}失败：无法连接服务器（{error}）': '{action}失敗：無法連線伺服器（{error}）',
  '{action}失败：{error}': '{action}失敗：{error}',
  '认证失败：请检查用户名或密码': '認證失敗：請檢查使用者名稱或密碼',
  '服务器拒绝访问：请检查目录权限': '伺服器拒絕存取：請檢查目錄權限',
  '云端还没有同步文件，请先上传': '雲端還沒有同步檔案，請先上傳',
  '云端目录不存在：请检查地址，或在服务器上先创建该目录': '雲端目錄不存在：請檢查位址，或在伺服器上先建立該目錄',
  '服务器不支持 WebDAV，请确认地址是 WebDAV 服务': '伺服器不支援 WebDAV，請確認位址是 WebDAV 服務',
  '云端空间不足，无法上传': '雲端空間不足，無法上傳',
  '{action}失败：服务器返回状态码 {status}': '{action}失敗：伺服器回傳狀態碼 {status}',
  '连接测试': '連線測試',
  '上传': '上傳',
  '下载': '下載',

  // —— 備份 / 還原 / 匯出錯誤 ——
  '备份密码不能为空': '備份密碼不能為空',
  '备份文件不是有效的 JSON：{error}': '備份檔案不是有效的 JSON：{error}',
  '备份文件格式不正确': '備份檔案格式不正確',
  '请输入备份密码': '請輸入備份密碼',
  '加密备份不是有效的 JSON：{error}': '加密備份不是有效的 JSON：{error}',
  '加密备份格式不正确': '加密備份格式不正確',
  '不是知序加密备份文件': '不是知序加密備份檔案',
  '加密备份版本过新（{version}），请升级 App 后再恢复': '加密備份版本過新（{version}），請升級 App 後再還原',
  '加密备份缺少必要字段': '加密備份缺少必要欄位',
  '加密备份字段损坏': '加密備份欄位損毀',
  '密码错误或备份文件已损坏': '密碼錯誤或備份檔案已損毀',
  '备份解密失败：{error}': '備份解密失敗：{error}',
  '备份内容格式不正确：{error}': '備份內容格式不正確：{error}',
  '备份内容格式不正确': '備份內容格式不正確',
  '不是知序的备份文件': '不是知序的備份檔案',
  '备份版本过新（{version}），请升级 App 后再恢复': '備份版本過新（{version}），請升級 App 後再還原',
  '备份缺少有效的设置数据': '備份缺少有效的設定資料',
  '设置数据解析失败：{error}': '設定資料解析失敗：{error}',
  '备份缺少记录列表': '備份缺少紀錄清單',
  '第 {n} 条记录格式不正确': '第 {n} 筆紀錄格式不正確',
  '第 {n} 条记录解析失败：{error}': '第 {n} 筆紀錄解析失敗：{error}',

  // —— 通知 ——
  '周期提醒': '週期提醒',
  '经期与易孕期提醒': '經期與易孕期提醒',
  '还有 {days} 天可能来月经，记得备好卫生用品～': '還有 {days} 天可能來月經，記得備好生理用品～',
  '易孕期即将开始，留意身体变化': '易孕期即將開始，留意身體變化',
  '经期开始': '經期開始',
  '今天可能是经期第一天，备好卫生用品，对自己温柔点～': '今天可能是經期第一天，備好生理用品，對自己溫柔點～',
  '今天是排卵日，留意身体变化并做好规划': '今天是排卵日，留意身體變化並做好規劃',
  '黄体期将至，情绪与胃口可能波动，提前照顾好自己': '黃體期將至，情緒與胃口可能波動，提前照顧好自己',
  '（{dose}）': '（{dose}）',
  '该服用「{name}」{dose}了': '該服用「{name}」{dose}了',
  '记录提醒': '紀錄提醒',
  '今天还没有记录，花一分钟记下今天的身体状态吧～': '今天還沒有紀錄，花一分鐘記下今天的身體狀態吧～',
  '经期多吃富含铁的食物：瘦肉、菠菜、红枣，帮身体补回流失。': '經期多吃富含鐵的食物：瘦肉、菠菜、紅棗，幫身體補回流失。',
  '适量补钙：深绿蔬菜、豆制品、芝麻都是好来源。': '適量補鈣：深綠蔬菜、豆製品、芝麻都是好來源。',
  '经前想吃甜食很正常，选黑巧或坚果，比奶茶更稳血糖。': '經前想吃甜食很正常，選黑巧克力或堅果，比奶茶更穩血糖。',
  '温热的汤羹比冰饮更舒服，给自己一点温柔照顾。': '溫熱的湯品比冰飲更舒服，給自己一點溫柔照顧。',
  '维C 帮铁吸收，餐后吃点橙子、猕猴桃刚刚好。': '維生素 C 幫助鐵吸收，餐後吃點柳橙、奇異果剛剛好。',
  '少盐少重口，能减轻经前水肿和乳房胀痛。': '少鹽少重口味，能減輕經前水腫和乳房脹痛。',
  '每天喝够温水，代谢更顺、身体更轻盈。': '每天喝夠溫水，代謝更順、身體更輕盈。',
  '规律睡眠是稳定内分泌的基础。': '規律睡眠是穩定內分泌的基礎。',
  '适度拉伸，放松紧绷的腰腹。': '適度伸展，放鬆緊繃的腰腹。',
  '给自己五分钟深呼吸，情绪会稳一点。': '給自己五分鐘深呼吸，情緒會穩一點。',
  '散步二十分钟，气血更通畅。': '散步二十分鐘，氣血更順暢。',
  '记录今天的状态，是了解自己的开始。': '紀錄今天的狀態，是了解自己的開始。',
  '经前容易疲惫，别硬撑，早点休息。': '經前容易疲憊，別硬撐，早點休息。',

  // —— PDF 週期報告 ——
  '知序 周期健康报告': '知序 週期健康報告',
  '生成于 {date}': '產生於 {date}',
  '本机记录 · 数据仅存储在本机，不上传任何服务器': '本機紀錄 · 資料僅儲存在本機，不上傳任何伺服器',
  '报告范围：{range}': '報告範圍：{range}',
  '概览': '概覽',
  '平均周期': '平均週期',
  '平均经期': '平均經期',
  '当前阶段': '目前階段',
  '预计下次经期': '預計下次經期',
  '记录两次后预测': '紀錄兩次後預測',
  '周期长度趋势': '週期長度趨勢',
  '记录两次以上经期后展示趋势': '紀錄兩次以上經期後顯示趨勢',
  '月份': '月份',
  '周期长度(天)': '週期長度(天)',
  '常见症状': '常見症狀',
  '情绪分布': '情緒分布',
  '痛感分布': '痛感分布',
  '在「症状」页记录体重后展示': '在「症狀」頁紀錄體重後顯示',
  '最新体重': '最新體重',
  '平均体重': '平均體重',
  '设置身高后计算': '設定身高後計算',
  '排卵日约 {ovulation}，易孕期 {startMonth}月{startDay}日–{endMonth}月{endDay}日':
      '排卵日約 {ovulation}，易孕期 {startMonth}月{startDay}日–{endMonth}月{endDay}日',
  '周期异常提醒': '週期異常提醒',
  '未检测到明显异常': '未偵測到明顯異常',
  '免责声明：本报告由 知序 依据你本机的记录自动生成，仅供个人健康参考，不构成任何医疗诊断或治疗建议。如有不适或异常，请及时咨询专业医生。':
      '免責聲明：本報告由 知序 依據你本機的紀錄自動產生，僅供個人健康參考，不構成任何醫療診斷或治療建議。如有不適或異常，請及時諮詢專業醫師。',
  '近 3 个周期': '近 3 個週期',
  '全部记录': '全部紀錄',
  '就医摘要': '就醫摘要',
  '· 周期概览：平均周期 {avg} 天，平均经期 {period} 天，已记录 {count} 轮，当前阶段 {phase}。':
      '· 週期概覽：平均週期 {avg} 天，平均經期 {period} 天，已紀錄 {count} 輪，目前階段 {phase}。',
  '· 高频症状：{list}': '· 高頻症狀：{list}',
  '· 高频情绪：{list}': '· 高頻情緒：{list}',
  '· 痛感分布：{list}': '· 痛感分布：{list}',
  '· BMI 区间：{band}': '· BMI 區間：{band}',
  '· 异常提醒：{list}': '· 異常提醒：{list}',
  '（本报告不含 PIN、密码或 API Key，数据仅存本机）': '（本報告不含 PIN、密碼或 API Key，資料僅存本機）',
  '未设置身高 / 体重': '未設定身高 / 體重',
  '{label} {days}天': '{label} {days}天',
  '{label} {days} 天': '{label} {days} 天',
  '云端解读暂不可用，已切换为本地解读': '雲端解讀暫不可用，已切換為本機解讀。',
  '暂无记录': '暫無紀錄',

  // —— 生物辨識 / 金鑰解鎖提示 ——
  '开启生物识别解锁': '開啟生物辨識解鎖',
  '解锁知序': '解鎖知序',
  'PIN 不正确': 'PIN 不正確',
  '未启用生物识别解锁': '未啟用生物辨識解鎖',
  'Hive 数据已使用 PIN 加密，需要先输入密码': 'Hive 資料已使用 PIN 加密，需要先輸入密碼',
  'Hive 数据未使用 PIN 加密': 'Hive 資料未使用 PIN 加密',
  '缺少 Hive 密钥盐，无法解锁': '缺少 Hive 金鑰鹽，無法解鎖',
  '没有可解锁的 Hive 数据密钥': '沒有可解鎖的 Hive 資料金鑰',
  '缺少 PIN 凭据，无法解锁': '缺少 PIN 憑證，無法解鎖',
  'Hive 加密密钥长度异常（期望 {n} 字节）': 'Hive 加密金鑰長度異常（期望 {n} 位元組）',
  'Hive 设备密钥长度异常（期望 {n} 字节）': 'Hive 裝置金鑰長度異常（期望 {n} 位元組）',
  'Hive 密钥尚未解锁': 'Hive 金鑰尚未解鎖',

  // —— AI 傳送預覽 ——
  '本次将发送以下数据（仅为脱敏后的聚合信息）：': '本次將傳送以下資料（僅為去識別化後的聚合資訊）：',
  '· 周期统计：平均 {avg} 天 / 最短 {min} 天 / 最长 {max} 天 / 平均经期 {period} 天 / 共 {count} 轮':
      '· 週期統計：平均 {avg} 天 / 最短 {min} 天 / 最長 {max} 天 / 平均經期 {period} 天 / 共 {count} 輪',
  '· 当前阶段：{phase}': '· 目前階段：{phase}',
  '· 症状频率：{tags}': '· 症狀頻率：{tags}',
  '· 情绪频率：{tags}': '· 情緒頻率：{tags}',
  '· 痛感频率：{tags}': '· 痛感頻率：{tags}',
  '· 你的问题：{question}': '· 你的問題：{question}',
  '（不含具体日期、备注、精确体重、自定义标签原文或任何身份信息）': '（不含具體日期、備註、精確體重、自訂標籤原文或任何身分資訊）',

  // —— 週期異常提醒 ——
  '周期偏短': '週期偏短',
  '周期偏长': '週期偏長',
  '周期波动较大': '週期波動較大',
  '经期偏长': '經期偏長',
  '经期偏短': '經期偏短',
  '出血偏多': '出血偏多',
  '长期无经期记录': '長期無經期紀錄',
  '最短周期 {n} 天（正常 21–35 天），建议留意压力、作息与营养。':
      '最短週期 {n} 天（正常 21–35 天），建議留意壓力、作息與營養。',
  '最长周期 {n} 天（正常 21–35 天），如伴随闭经建议就医评估。': '最長週期 {n} 天（正常 21–35 天），如伴隨閉經建議就醫評估。',
  '相邻两次周期最长相差 {n} 天（通常波动不超过 7 天），注意作息、压力与体重变化。':
      '相鄰兩次週期最長相差 {n} 天（通常波動不超過 7 天），注意作息、壓力與體重變化。',
  '最长一次经期 {n} 天（通常 2–8 天），持续出血偏久建议记录并咨询医生。':
      '最長一次經期 {n} 天（通常 2–8 天），持續出血偏久建議記錄並諮詢醫師。',
  '最短一次经期仅 {n} 天，点滴出血也可能是排卵期出血，注意观察。': '最短一次經期僅 {n} 天，點滴出血也可能是排卵期出血，注意觀察。',
  '{date} 那次经期有 {days} 天记录为「量多」，如影响生活建议就医。':
      '{date} 那次經期有 {days} 天記錄為「量多」，如影響生活建議就醫。',
  '距上次经期已 {days} 天，如已怀孕或出现闭经，建议咨询医生。': '距上次經期已 {days} 天，如已懷孕或出現閉經，建議諮詢醫師。',
  '{text}（仅供参考，不构成医疗诊断。）': '{text}（僅供參考，不構成醫療診斷。）',

  // —— AI system prompt ——
  '你是一位温和、严谨的女性健康信息助手。只能依据用户提供的脱敏聚合数据进行解读，不得臆造任何具体日期或数值。你的回答是一般性健康信息，不是医疗诊断或治疗建议。使用温和、尊重、非惊吓性的措辞；如涉及异常或不适，建议用户咨询专业医生。不要提及「治好」「一定」「根治」等疗效承诺。':
      '你是一位溫和、嚴謹的女性健康資訊助手。只能依據使用者提供的去識別化聚合資料進行解讀，不得臆造任何具體日期或數值。你的回答是一般性健康資訊，不是醫療診斷或治療建議。使用溫和、尊重、非驚嚇性的措辭；如涉及異常或不適，建議使用者諮詢專業醫師。不要提及「治好」「一定」「根治」等療效承諾。',
};
