/// 设置 / 关于 / 隐私 / 个性化 / 头像页面文案。
///
/// 由对应迁移任务补充词条；缺词时自动回落中文。
const Map<String, String> enSettings = <String, String>{
  // —— 设置页 · 数字密码 / 生物识别 ——
  '通知权限未开启，请在系统设置中允许通知':
      'Notifications are off. Please allow notifications in system settings.',
  '数字密码': 'PIN',
  '已开启，用于解锁知序': 'On, used to unlock Zhixu',
  '未设置': 'Not set',
  '修改': 'Change',
  '生物识别解锁': 'Biometric unlock',
  '已开启，可用指纹 / 面容快速解锁': 'On, unlock quickly with fingerprint or face',
  '当前设备不支持或未录入': 'Not supported or not enrolled on this device',
  '与数字密码配合使用，密码始终可兜底': 'Works with your PIN, which always serves as a fallback',
  '关闭数字密码': 'Turn off PIN',
  '关闭后启动不再验证': 'No verification on launch after turning off',

  // —— 设置页 · 周期参数 / 身高 ——
  '平均周期长度': 'Average cycle length',
  '{n} 天': '{n} days',
  '平均经期长度': 'Average period length',
  '身高': 'Height',
  '未设置（用于 BMI）': 'Not set (used for BMI)',
  '例如 162': 'e.g. 162',
  '{n}天': '{n} days',

  // —— 设置页 · 云端 / 备份 / 导出 ——
  'WebDAV 云同步': 'WebDAV cloud sync',
  '未配置 · 手动上传加密备份': 'Not configured · Upload encrypted backups manually',
  '已配置 · 尚未同步': 'Configured · Not synced yet',
  '上次同步：{time}': 'Last synced: {time}',
  '本地备份与恢复': 'Local backup & restore',
  '导出到本机或导入': 'Export to this device or import',
  '导出数据': 'Export data',
  'CSV 文件': 'CSV file',
  '导出周期报告': 'Export cycle report',
  '生成 PDF（恒浅色，不含凭据），可分享给医生':
      'Create a PDF (always light, no credentials) to share with your doctor',
  '分享周期报告': 'Share cycle report',
  '调起系统分享，无分享目标时回退路径':
      'Open system sharing, fall back to file path if no target',
  '清空全部数据': 'Erase all data',
  '删除记录与设置，不可恢复': 'Delete records and settings, cannot be undone',
  '重新设置引导': 'Redo onboarding',
  '重新填写周期习惯': 'Set up cycle habits again',
  '隐私说明': 'Privacy',
  '数据仅存储在本地': 'Data is stored only on this device',
  '关于 知序': 'About Zhixu',
  '版本 1.0.1': 'Version 1.0.1',

  // —— 设置页 · 资料卡 ——
  '你': 'You',
  '已记录 {n} 天 · 点击修改昵称': '{n} days logged · Tap to edit nickname',
  '选择头像': 'Choose avatar',
  '修改昵称': 'Edit nickname',
  '怎么称呼你？': 'What should we call you?',

  // —— 设置页 · 外观 / 模式 ——
  '外观主题': 'Appearance',
  '决定明暗；与个性化正交，可任意组合':
      'Sets light or dark; independent of personalization and freely combinable',
  '系统': 'System',
  '浅色': 'Light',
  '深色': 'Dark',
  '使用模式': 'Usage mode',
  '普通': 'Standard',
  '备孕': 'Trying to conceive',
  '避孕': 'Avoiding pregnancy',
  '只做周期管理与记录': 'Cycle tracking and logging only',
  '高亮易孕窗口与排卵日，建议配合基础体温 / 排卵试纸':
      'Highlights your fertile window and ovulation day; combine with basal body temperature / ovulation tests',
  '仅展示风险评估，不能替代任何避孕手段':
      'Shows risk estimates only and cannot replace any contraception',
  '建议连续记录基础体温与排卵试纸；体温升高 0.3–0.5℃ 常提示已排卵。':
      'Record basal body temperature and ovulation tests consistently; a 0.3–0.5℃ rise often indicates ovulation.',
  '安全期避孕失败率较高，本预测不能替代任何避孕手段。':
      'Fertility-awareness methods have a high failure rate; these predictions cannot replace any contraception.',

  // —— 设置页 · AI 顾问 ——
  '个性化': 'Personalization',
  'AI 顾问与联网授权': 'AI advisor & online access',
  '默认完全离线，仅在授权并提供 Key 后联网；发送前可预览并二次确认':
      'Fully offline by default; goes online only after you grant access and provide a key; preview and confirm before sending',
  '读取中…': 'Loading…',
  '未配置 · 完全本地解读': 'Not configured · Fully local insights',
  '已配置 · 联网增强已开启': 'Configured · Online enhancement on',
  '已配置 · 联网已关闭': 'Configured · Online access off',
  '进入 AI 接口配置 →': 'Open AI endpoint settings →',

  // —— 设置页 · 周期图例 / 报告范围 ——
  '易孕·排卵': 'Fertile · Ovulation',
  '周期阶段颜色说明': 'Cycle phase colors',
  '日历与分析页用这些颜色标记你所处的周期阶段':
      'The calendar and insights use these colors to mark your current cycle phase',
  '近 3 周期': 'Last 3 cycles',
  '近 6 个月': 'Last 6 months',
  '报告时间范围': 'Report date range',
  '导出 PDF 时包含的数据区间': 'Data range included when exporting a PDF',

  // —— 设置页 · 提醒 ——
  '提醒设置': 'Reminder settings',
  '本地通知，全程离线': 'Local notifications, fully offline',
  '经期提醒': 'Period reminder',
  '提前 {n} 天通知': 'Notify {n} days in advance',
  '易孕期提醒': 'Fertile window reminder',
  '易孕期开始时提醒': 'Notify when your fertile window starts',
  '经期当天提醒': 'Period day reminder',
  '经期第一天早上提醒': 'Notify on the morning of your first period day',
  '排卵日提醒': 'Ovulation day reminder',
  '排卵当天早上提醒': 'Notify on the morning of ovulation day',
  'PMS 关怀': 'PMS care',
  '黄体期前提醒照顾情绪': 'Remind you to care for your mood before the luteal phase',
  '每日健康一句': 'Daily health tip',
  '每天早 9 点轻提醒': 'A gentle reminder at 9 AM daily',
  '每日记录提醒': 'Daily log reminder',
  '每天 {time}，当天未记录时提醒':
      'At {time} daily, remind you if nothing is logged that day',
  '当天还没有记录时提醒一次': 'Remind once if nothing is logged that day',
  '提醒时间': 'Reminder time',
  '静默时段': 'Quiet hours',
  '{start}–{end} 不推送': 'No notifications from {start} to {end}',
  '关闭后提醒按设定时间推送': 'When off, reminders are delivered at the set time',
  '开始': 'Start',
  '结束': 'End',

  // —— 设置页 · 服药提醒 ——
  '服药提醒': 'Medication reminders',
  '每天按设定时间提醒；可随时关闭或删除':
      'Remind daily at the set time; turn off or delete anytime',
  '还没有服药提醒。添加后会按设定时间每天提醒。':
      'No medication reminders yet. Once added, you will be reminded daily at the set time.',
  '删除提醒': 'Delete reminder',
  '添加提醒': 'Add reminder',
  '添加服药提醒': 'Add medication reminder',
  '药品名称': 'Medication name',
  '剂量（可选）': 'Dose (optional)',

  // —— 设置页 · PIN 流程 ——
  '无法开启生物识别：请确认设备已录入指纹或面容':
      "Can't enable biometrics: make sure a fingerprint or face is enrolled on this device",
  '验证当前密码': 'Verify current PIN',
  '输入当前密码': 'Enter current PIN',
  '请输入至少 4 位密码': 'Please enter at least 4 digits',
  '数字密码已更新': 'PIN updated',
  '数字密码已设置': 'PIN set',
  '设置失败：{error}': 'Setup failed: {error}',
  '数字密码已关闭': 'PIN turned off',
  '关闭失败：{error}': 'Failed to turn off: {error}',
  '设置数字密码': 'Set PIN',
  '6 位数字': '6 digits',
  '尝试次数过多，请 {n} 秒后再试': 'Too many attempts. Try again in {n} seconds',
  '密码不正确': 'Incorrect PIN',
  '请输入 6 位数字': 'Please enter 6 digits',
  '至少 4 位数字': 'At least 4 digits',
  '两次输入不一致': 'Entries do not match',
  '再次输入': 'Enter again',
  '继续': 'Continue',

  // —— 设置页 · 引导 / 导出 / 分享 ——
  '将清空当前引导状态并重新填写周期习惯（不会删除已记录数据）。':
      'This clears the current onboarding state and lets you set up cycle habits again (logged data is not deleted).',
  '确定': 'Confirm',
  '分享失败：{error}': 'Sharing failed: {error}',
  '报告已生成（PDF）': 'Report created (PDF)',
  '打开': 'Open',
  '本机未安装 PDF 阅读器，文件已存于：{path}':
      'No PDF reader installed. The file is saved at: {path}',
  '无法打开，文件已存于：{path}': "Can't open it. The file is saved at: {path}",
  '生成失败：{error}': 'Generation failed: {error}',
  '已导出 {n} 条记录': 'Exported {n} records',
  '导出失败：{error}': 'Export failed: {error}',
  '导出路径': 'Export path',
  '文件位于应用专属目录。可通过系统文件管理器的“分享/另存”导出到其他位置。':
      "The file is in the app's private directory. Use your system file manager to share or save it elsewhere.",

  // —— 设置页 · CSV 导入 ——
  '从 CSV 导入': 'Import from CSV',
  '暂无可导入的 CSV 文件，请先导出数据。': 'No CSV files to import. Export data first.',
  'CSV 解析失败：{error}': 'Failed to parse CSV: {error}',
  'CSV 中没有可导入的记录': 'No importable records in the CSV',
  '导入 CSV': 'Import CSV',
  '将合并导入 {n} 条记录，同日期记录会被覆盖。确定继续？':
      'This will merge {n} records; records with the same date will be overwritten. Continue?',
  '导入': 'Import',
  '已导入 {n} 条记录': 'Imported {n} records',
  '导入失败：{error}': 'Import failed: {error}',

  // —— 设置页 · 备份 / 恢复 ——
  '加密备份（推荐）': 'Encrypted backup (recommended)',
  '记录 + 设置，AES-GCM 密码保护 (.zhixu)':
      'Records + settings, AES-GCM password protection (.zhixu)',
  '备份全部数据（明文 JSON）': 'Back up all data (plain JSON)',
  '含记录与偏好设置，文件未加密，请妥善保管':
      'Includes records and preferences. The file is not encrypted, so keep it safe',
  '从备份恢复': 'Restore from backup',
  '暂无备份文件': 'No backup files',
  '加密备份 · 需要密码': 'Encrypted backup · Password required',
  '选择已导出的 CSV 并合并记录': 'Choose an exported CSV and merge records',
  '将删除所有经期记录与偏好设置，并取消本地提醒。此操作不可恢复，建议先在「本地备份与恢复」中导出备份。':
      'This deletes all period records and preferences and cancels local reminders. This cannot be undone; export a backup under "Local backup & restore" first.',
  '确认清空': 'Erase everything',
  '清空失败：{error}': 'Failed to erase: {error}',
  '已生成完整备份': 'Full backup created',
  '路径': 'Path',
  '备份失败：{error}': 'Backup failed: {error}',
  '文件无法解析：{error}': "Can't read the file: {error}",
  '加密备份': 'Encrypted backup',
  '密码用于加密备份，恢复时必须输入；忘记密码将无法恢复此文件。':
      'The password encrypts the backup and is required for restore. If you forget it, this file cannot be restored.',
  '已生成加密备份': 'Encrypted backup created',
  '解密备份': 'Decrypt backup',
  '输入创建该备份时设置的密码。': 'Enter the password set when this backup was created.',
  '无法恢复：{error}': "Can't restore: {error}",
  '无记录': 'No records',
  '恢复备份': 'Restore backup',
  '将覆盖当前偏好设置，并合并导入 {n} 条记录（{range}）。恢复前会自动备份当前数据。确定继续？':
      'This will overwrite current preferences and merge {n} records ({range}). Current data will be backed up automatically first. Continue?',
  '已恢复：设置 + {n} 条记录': 'Restored: settings + {n} records',
  '恢复失败：{error}': 'Restore failed: {error}',
  '恢复': 'Restore',
  '备份密码': 'Backup password',
  '再次输入密码': 'Enter password again',
  '密码至少 6 位': 'Password must be at least 6 characters',
  '两次输入的密码不一致': 'Passwords do not match',
  '生成备份': 'Create backup',
  '解密': 'Decrypt',

  // —— 关于页 ——
  '知序 是什么': 'What is Zhixu',
  '知序 是一款离线优先的经期记录与周期追踪应用，帮你温柔地记录身体的节律：经期、流量、痛感、情绪、症状与体重，并据此推算下一次经期与易孕期。':
      'Zhixu is an offline-first period logging and cycle tracking app. It gently helps you record the rhythms of your body — periods, flow, pain, mood, symptoms and weight — and predicts your next period and fertile window.',
  '我们的设计理念': 'Our design philosophy',
  '温柔、私密、专注。界面以柔和的莓果色为主调，没有广告、没有信息流、没有让你焦虑的社交比较——只是一个安静陪伴你的小工具。':
      'Gentle, private and focused. The interface is built around soft berry tones, with no ads, no feed and no social comparison to make you anxious — just a quiet little tool that keeps you company.',
  '离线优先': 'Offline first',
  '全程无需联网，无账号体系。所有数据都在本机，打开即用，断网也能完整使用。':
      'No internet connection or account is required. All data stays on your device and works fully even offline.',
  '免责声明': 'Disclaimer',
  '知序 提供的预测基于你自己的记录做简单推算，仅供参考，不构成医疗建议。如有健康疑虑，请咨询专业医生。':
      'Predictions in Zhixu are simple estimates based on your own records. They are for reference only and do not constitute medical advice. Please consult a doctor if you have health concerns.',
  '知序 经期日记 · 版本 1.0.1\n无账号 · 无联网 · 数据不上传':
      'Zhixu period diary · Version 1.0.1\nNo account · No internet · Data never uploaded',
  '温柔陪伴你的周期小工具': 'A gentle companion for your cycle',
  '知序 经期日记': 'Zhixu period diary',
  '记录、预测、陪伴，都在这一处': 'Log, predict and care, all in one place',
  '核心功能': 'Key features',
  '预测': 'Predict',
  '提醒': 'Reminders',

  // —— 隐私说明页 ——
  '你的数据，只属于你': 'Your data belongs to you',
  '数据只留在这台手机上': 'Data stays on this phone',
  '你的所有记录都保存在本机私有存储空间（应用沙盒目录），我们使用本地数据库 Hive 进行存储，不会创建任何账号，也不会向任何服务器上传、备份或同步你的数据。':
      "All your records are stored in the app's private storage (app sandbox) using the local Hive database. We never create an account and never upload, back up or sync your data to any server.",
  '我们看不到，也不收集': "We can't see it, and don't collect it",
  '没有联网请求、没有埋点、没有广告 SDK。知序 不收集你的姓名、设备信息或任何使用行为，开发者无法获取你的任何经期数据。':
      "No network requests, no analytics, no ad SDKs. Zhixu does not collect your name, device information or any usage behavior, and the developer cannot access any of your period data.",
  '解锁知序 的数字密码仅保存在本机，不会上传到任何服务器，也不会离开这台设备。':
      'The PIN that unlocks Zhixu is stored only on this device. It is never uploaded to any server and never leaves this device.',
  '本地通知': 'Local notifications',
  '经期与易孕期提醒由系统本地调度，无需联网即可在指定时间弹出，不会将你的周期信息发送给任何第三方。':
      'Period and fertile-window reminders are scheduled locally by the system. They can appear at the set time without internet access, and your cycle information is never sent to any third party.',
  'AI 联网：可撤销授权，默认关闭': 'AI online access: revocable, off by default',
  'AI 顾问默认完全在本地运行，不发起任何网络请求。只有你主动开启联网授权、并自带 API Key（BYOK）后，才可能联网获取更个性化的解读。每次联网发送前都会展示脱敏数据预览，需你二次确认才会发送；发送内容仅含聚合统计，不含具体日期、备注、精确体重、自定义标签原文或任何身份信息。API Key 仅保存在系统安全存储，不进入备份、CSV、PDF 或日志，你可在「设置 → AI 顾问与联网授权」中随时一键撤销。':
      'The AI advisor runs entirely on-device by default and makes no network requests. Only after you enable online access and provide your own API key (BYOK) can it go online for more personalized insights. Before each online request you will see a redacted data preview and must confirm again; the payload contains only aggregated statistics, with no specific dates, notes, exact weight, custom tag text or identity information. The API key is stored only in system secure storage and never enters backups, CSV, PDF or logs. You can revoke it anytime under "Settings → AI advisor & online access".',
  '备份与导出由你掌控': 'Backups and exports are under your control',
  '导出 / 备份功能会将数据生成为 CSV 文件保存在本机存储中，是否导出、导出到哪里、是否分享，完全由你决定。请妥善管理这些文件，避免被他人读取。':
      'Export and backup features create CSV files in local storage. Whether to export, where to save and whether to share are entirely up to you. Please keep these files safe from others.',
  '如何彻底删除': 'How to erase everything',
  '想清空所有记录时，可在“设置 - 本地备份与恢复”中管理，或直接卸载应用——所有本地数据会随应用一同被清除，没有云端残留。':
      'To clear all records, manage it under "Settings - Local backup & restore", or simply uninstall the app — all local data is removed with it, with no cloud remnants.',
  '最后更新：2026 年 8 月': 'Last updated: August 2026',

  // —— 个性化页 ——
  '强调色 {accent} · 字体 {font} · 圆角 {shape}':
      'Accent {accent} · Font {font} · Corners {shape}',
  '小': 'Small',
  '标准': 'Standard',
  '大': 'Large',
  '方正': 'Square',
  '圆润': 'Round',
  '已恢复默认设置': 'Default settings restored',
  '恢复默认设置': 'Restore defaults',
  '强调色': 'Accent color',
  '影响导航选中圆、按钮、开关与图表高亮；周期阶段四色不变':
      'Affects the selected nav ring, buttons, switches and chart highlights; cycle phase colors stay the same',
  '字体大小': 'Font size',
  '最终系数 = max(所选档位, 系统字号缩放)':
      'Final scale = max(selected level, system text scaling)',
  '圆角与阴影': 'Corners & shadows',
  '影响卡片圆角与阴影强度；图表与圆形元素不缩放':
      'Affects card corner radius and shadow strength; charts and circular elements keep their scale',
  '首页模块': 'Home modules',
  '仅影响首页显示；周期卡片始终保留':
      'Only affects what appears on Home; the cycle card is always kept',
  '可关闭': 'Can be turned off',
  '核心模块，始终显示': 'Core module, always shown',
  '周期卡片': 'Cycle card',
  '快捷记录': 'Quick log',
  '今日状态': "Today's status",
  '周期环图': 'Cycle ring chart',
  '提醒提示': 'Reminder banner',
  '预览': 'Preview',
  '这是一行正文，用于预览字号档位的实际效果。':
      'This is a line of body text for previewing the selected font size.',
  '主按钮': 'Primary button',
  '次按钮': 'Secondary button',
  '玫瑰': 'Rose',
  '薰衣草': 'Lavender',
  '矢车菊蓝': 'Cornflower blue',
  '鼠尾草绿': 'Sage green',
  '蜜桃橙': 'Peach',
  '石墨灰': 'Graphite',

  // —— 头像 ——
  '已选择「{name}」': 'Selected “{name}”',
  '当前头像：{name}': 'Current avatar: {name}',
  '内置头像，纯本地保存': 'Built-in avatars, saved locally only',
  '头像: {name}': 'Avatar: {name}',
  '晨曦': 'Dawn',
  '薄荷': 'Mint',
  '珍珠': 'Pearl',
  '晴空': 'Clear sky',
  '丁香': 'Lilac',
  '暖沙': 'Warm sand',
  '珊瑚': 'Coral',
  '松林': 'Pine',
};

const Map<String, String> twSettings = <String, String>{
  // —— 設定頁 · 數位密碼 / 生物辨識 ——
  '通知权限未开启，请在系统设置中允许通知': '通知權限未開啟，請在系統設定中允許通知',
  '数字密码': '數位密碼',
  '已开启，用于解锁知序': '已開啟，用於解鎖知序',
  '未设置': '未設定',
  '修改': '修改',
  '生物识别解锁': '生物辨識解鎖',
  '已开启，可用指纹 / 面容快速解锁': '已開啟，可用指紋 / 面容快速解鎖',
  '当前设备不支持或未录入': '目前裝置不支援或未登錄',
  '与数字密码配合使用，密码始终可兜底': '與數位密碼搭配使用，密碼始終可作為備援',
  '关闭数字密码': '關閉數位密碼',
  '关闭后启动不再验证': '關閉後啟動不再驗證',

  // —— 設定頁 · 週期參數 / 身高 ——
  '平均周期长度': '平均週期長度',
  '{n} 天': '{n} 天',
  '平均经期长度': '平均經期長度',
  '身高': '身高',
  '未设置（用于 BMI）': '未設定（用於 BMI）',
  '例如 162': '例如 162',
  '{n}天': '{n}天',

  // —— 設定頁 · 雲端 / 備份 / 匯出 ——
  'WebDAV 云同步': 'WebDAV 雲端同步',
  '未配置 · 手动上传加密备份': '未設定 · 手動上傳加密備份',
  '已配置 · 尚未同步': '已設定 · 尚未同步',
  '上次同步：{time}': '上次同步：{time}',
  '本地备份与恢复': '本機備份與還原',
  '导出到本机或导入': '匯出到本機或匯入',
  '导出数据': '匯出資料',
  'CSV 文件': 'CSV 檔案',
  '导出周期报告': '匯出週期報告',
  '生成 PDF（恒浅色，不含凭据），可分享给医生': '產生 PDF（恆淺色，不含憑證），可分享給醫師',
  '分享周期报告': '分享週期報告',
  '调起系统分享，无分享目标时回退路径': '呼叫系統分享，無分享目標時退回路徑',
  '清空全部数据': '清除所有資料',
  '删除记录与设置，不可恢复': '刪除紀錄與設定，無法復原',
  '重新设置引导': '重新設定引導',
  '重新填写周期习惯': '重新填寫週期習慣',
  '隐私说明': '隱私說明',
  '数据仅存储在本地': '資料僅儲存在本機',
  '关于 知序': '關於 知序',
  '版本 1.0.1': '版本 1.0.1',

  // —— 設定頁 · 資料卡 ——
  '你': '你',
  '已记录 {n} 天 · 点击修改昵称': '已記錄 {n} 天 · 點擊修改暱稱',
  '选择头像': '選擇頭像',
  '修改昵称': '修改暱稱',
  '怎么称呼你？': '怎麼稱呼你？',

  // —— 設定頁 · 外觀 / 模式 ——
  '外观主题': '外觀主題',
  '决定明暗；与个性化正交，可任意组合': '決定明暗；與個人化正交，可任意組合',
  '系统': '系統',
  '浅色': '淺色',
  '深色': '深色',
  '使用模式': '使用模式',
  '普通': '普通',
  '备孕': '備孕',
  '避孕': '避孕',
  '只做周期管理与记录': '只做週期管理與紀錄',
  '高亮易孕窗口与排卵日，建议配合基础体温 / 排卵试纸': '高亮易孕窗口與排卵日，建議搭配基礎體溫 / 排卵試紙',
  '仅展示风险评估，不能替代任何避孕手段': '僅顯示風險評估，不能取代任何避孕方式',
  '建议连续记录基础体温与排卵试纸；体温升高 0.3–0.5℃ 常提示已排卵。':
      '建議連續紀錄基礎體溫與排卵試紙；體溫升高 0.3–0.5℃ 常提示已排卵。',
  '安全期避孕失败率较高，本预测不能替代任何避孕手段。': '安全期避孕失敗率較高，本預測不能取代任何避孕方式。',

  // —— 設定頁 · AI 顧問 ——
  '个性化': '個人化',
  'AI 顾问与联网授权': 'AI 顧問與聯網授權',
  '默认完全离线，仅在授权并提供 Key 后联网；发送前可预览并二次确认': '預設完全離線，僅在授權並提供 Key 後聯網；傳送前可預覽並二次確認',
  '读取中…': '讀取中…',
  '未配置 · 完全本地解读': '未設定 · 完全本機解讀',
  '已配置 · 联网增强已开启': '已設定 · 聯網增強已開啟',
  '已配置 · 联网已关闭': '已設定 · 聯網已關閉',
  '进入 AI 接口配置 →': '進入 AI 介面設定 →',

  // —— 設定頁 · 週期圖例 / 報告範圍 ——
  '易孕·排卵': '易孕·排卵',
  '周期阶段颜色说明': '週期階段顏色說明',
  '日历与分析页用这些颜色标记你所处的周期阶段': '日曆與分析頁用這些顏色標記你目前的週期階段',
  '近 3 周期': '近 3 週期',
  '近 6 个月': '近 6 個月',
  '报告时间范围': '報告時間範圍',
  '导出 PDF 时包含的数据区间': '匯出 PDF 時包含的資料區間',

  // —— 設定頁 · 提醒 ——
  '提醒设置': '提醒設定',
  '本地通知，全程离线': '本機通知，全程離線',
  '经期提醒': '經期提醒',
  '提前 {n} 天通知': '提前 {n} 天通知',
  '易孕期提醒': '易孕期提醒',
  '易孕期开始时提醒': '易孕期開始時提醒',
  '经期当天提醒': '經期當天提醒',
  '经期第一天早上提醒': '經期第一天早上提醒',
  '排卵日提醒': '排卵日提醒',
  '排卵当天早上提醒': '排卵當天早上提醒',
  'PMS 关怀': 'PMS 關懷',
  '黄体期前提醒照顾情绪': '黃體期前提醒照顧情緒',
  '每日健康一句': '每日健康一句',
  '每天早 9 点轻提醒': '每天早 9 點輕提醒',
  '每日记录提醒': '每日紀錄提醒',
  '每天 {time}，当天未记录时提醒': '每天 {time}，當天未紀錄時提醒',
  '当天还没有记录时提醒一次': '當天還沒有紀錄時提醒一次',
  '提醒时间': '提醒時間',
  '静默时段': '靜默時段',
  '{start}–{end} 不推送': '{start}–{end} 不推送',
  '关闭后提醒按设定时间推送': '關閉後提醒按設定時間推送',
  '开始': '開始',
  '结束': '結束',

  // —— 設定頁 · 服藥提醒 ——
  '服药提醒': '服藥提醒',
  '每天按设定时间提醒；可随时关闭或删除': '每天按設定時間提醒；可隨時關閉或刪除',
  '还没有服药提醒。添加后会按设定时间每天提醒。': '還沒有服藥提醒。新增後會按設定時間每天提醒。',
  '删除提醒': '刪除提醒',
  '添加提醒': '新增提醒',
  '添加服药提醒': '新增服藥提醒',
  '药品名称': '藥品名稱',
  '剂量（可选）': '劑量（選填）',

  // —— 設定頁 · PIN 流程 ——
  '无法开启生物识别：请确认设备已录入指纹或面容': '無法開啟生物辨識：請確認裝置已登錄指紋或面容',
  '验证当前密码': '驗證目前密碼',
  '输入当前密码': '輸入目前密碼',
  '请输入至少 4 位密码': '請輸入至少 4 位密碼',
  '数字密码已更新': '數位密碼已更新',
  '数字密码已设置': '數位密碼已設定',
  '设置失败：{error}': '設定失敗：{error}',
  '数字密码已关闭': '數位密碼已關閉',
  '关闭失败：{error}': '關閉失敗：{error}',
  '设置数字密码': '設定數位密碼',
  '6 位数字': '6 位數字',
  '尝试次数过多，请 {n} 秒后再试': '嘗試次數過多，請 {n} 秒後再試',
  '密码不正确': '密碼不正確',
  '请输入 6 位数字': '請輸入 6 位數字',
  '至少 4 位数字': '至少 4 位數字',
  '两次输入不一致': '兩次輸入不一致',
  '再次输入': '再次輸入',
  '继续': '繼續',

  // —— 設定頁 · 引導 / 匯出 / 分享 ——
  '将清空当前引导状态并重新填写周期习惯（不会删除已记录数据）。': '將清除目前引導狀態並重新填寫週期習慣（不會刪除已記錄資料）。',
  '确定': '確定',
  '分享失败：{error}': '分享失敗：{error}',
  '报告已生成（PDF）': '報告已產生（PDF）',
  '打开': '開啟',
  '本机未安装 PDF 阅读器，文件已存于：{path}': '本機未安裝 PDF 閱讀器，檔案已存於：{path}',
  '无法打开，文件已存于：{path}': '無法開啟，檔案已存於：{path}',
  '生成失败：{error}': '產生失敗：{error}',
  '已导出 {n} 条记录': '已匯出 {n} 筆紀錄',
  '导出失败：{error}': '匯出失敗：{error}',
  '导出路径': '匯出路徑',
  '文件位于应用专属目录。可通过系统文件管理器的“分享/另存”导出到其他位置。':
      '檔案位於應用程式專屬目錄。可透過系統檔案管理器的「分享/另存」匯出到其他位置。',

  // —— 設定頁 · CSV 匯入 ——
  '从 CSV 导入': '從 CSV 匯入',
  '暂无可导入的 CSV 文件，请先导出数据。': '暫無可匯入的 CSV 檔案，請先匯出資料。',
  'CSV 解析失败：{error}': 'CSV 解析失敗：{error}',
  'CSV 中没有可导入的记录': 'CSV 中沒有可匯入的紀錄',
  '导入 CSV': '匯入 CSV',
  '将合并导入 {n} 条记录，同日期记录会被覆盖。确定继续？': '將合併匯入 {n} 筆紀錄，同日期紀錄會被覆蓋。確定繼續？',
  '导入': '匯入',
  '已导入 {n} 条记录': '已匯入 {n} 筆紀錄',
  '导入失败：{error}': '匯入失敗：{error}',

  // —— 設定頁 · 備份 / 還原 ——
  '加密备份（推荐）': '加密備份（推薦）',
  '记录 + 设置，AES-GCM 密码保护 (.zhixu)': '紀錄 + 設定，AES-GCM 密碼保護 (.zhixu)',
  '备份全部数据（明文 JSON）': '備份全部資料（明文 JSON）',
  '含记录与偏好设置，文件未加密，请妥善保管': '含紀錄與偏好設定，檔案未加密，請妥善保管',
  '从备份恢复': '從備份還原',
  '暂无备份文件': '暫無備份檔案',
  '加密备份 · 需要密码': '加密備份 · 需要密碼',
  '选择已导出的 CSV 并合并记录': '選擇已匯出的 CSV 並合併紀錄',
  '将删除所有经期记录与偏好设置，并取消本地提醒。此操作不可恢复，建议先在「本地备份与恢复」中导出备份。':
      '將刪除所有經期紀錄與偏好設定，並取消本機提醒。此操作無法復原，建議先在本機備份與還原中匯出備份。',
  '确认清空': '確認清除',
  '清空失败：{error}': '清除失敗：{error}',
  '已生成完整备份': '已產生完整備份',
  '路径': '路徑',
  '备份失败：{error}': '備份失敗：{error}',
  '文件无法解析：{error}': '檔案無法解析：{error}',
  '加密备份': '加密備份',
  '密码用于加密备份，恢复时必须输入；忘记密码将无法恢复此文件。': '密碼用於加密備份，還原時必須輸入；忘記密碼將無法還原此檔案。',
  '已生成加密备份': '已產生加密備份',
  '解密备份': '解密備份',
  '输入创建该备份时设置的密码。': '輸入建立此備份時設定的密碼。',
  '无法恢复：{error}': '無法還原：{error}',
  '无记录': '無紀錄',
  '恢复备份': '還原備份',
  '将覆盖当前偏好设置，并合并导入 {n} 条记录（{range}）。恢复前会自动备份当前数据。确定继续？':
      '將覆蓋目前偏好設定，並合併匯入 {n} 筆紀錄（{range}）。還原前會自動備份目前資料。確定繼續？',
  '已恢复：设置 + {n} 条记录': '已還原：設定 + {n} 筆紀錄',
  '恢复失败：{error}': '還原失敗：{error}',
  '恢复': '還原',
  '备份密码': '備份密碼',
  '再次输入密码': '再次輸入密碼',
  '密码至少 6 位': '密碼至少 6 位',
  '两次输入的密码不一致': '兩次輸入的密碼不一致',
  '生成备份': '產生備份',
  '解密': '解密',

  // —— 關於頁 ——
  '知序 是什么': '知序 是什麼',
  '知序 是一款离线优先的经期记录与周期追踪应用，帮你温柔地记录身体的节律：经期、流量、痛感、情绪、症状与体重，并据此推算下一次经期与易孕期。':
      '知序 是一款離線優先的經期紀錄與週期追蹤應用，幫你溫柔地紀錄身體的節律：經期、流量、痛感、情緒、症狀與體重，並據此推算下一次經期與易孕期。',
  '我们的设计理念': '我們的設計理念',
  '温柔、私密、专注。界面以柔和的莓果色为主调，没有广告、没有信息流、没有让你焦虑的社交比较——只是一个安静陪伴你的小工具。':
      '溫柔、私密、專注。介面以柔和的莓果色為主調，沒有廣告、沒有資訊流、沒有讓你焦慮的社群比較——只是一個安靜陪伴你的小工具。',
  '离线优先': '離線優先',
  '全程无需联网，无账号体系。所有数据都在本机，打开即用，断网也能完整使用。':
      '全程無需聯網，無帳號體系。所有資料都在本機，開啟即用，斷網也能完整使用。',
  '免责声明': '免責聲明',
  '知序 提供的预测基于你自己的记录做简单推算，仅供参考，不构成医疗建议。如有健康疑虑，请咨询专业医生。':
      '知序 提供的預測基於你自己的紀錄做簡單推算，僅供參考，不構成醫療建議。如有健康疑慮，請諮詢專業醫師。',
  '知序 经期日记 · 版本 1.0.1\n无账号 · 无联网 · 数据不上传':
      '知序 經期日記 · 版本 1.0.1\n無帳號 · 無聯網 · 資料不上傳',
  '温柔陪伴你的周期小工具': '溫柔陪伴你的週期小工具',
  '知序 经期日记': '知序 經期日記',
  '记录、预测、陪伴，都在这一处': '紀錄、預測、陪伴，都在這一處',
  '核心功能': '核心功能',
  '预测': '預測',
  '提醒': '提醒',

  // —— 隱私說明頁 ——
  '你的数据，只属于你': '你的資料，只屬於你',
  '数据只留在这台手机上': '資料只留在這台手機上',
  '你的所有记录都保存在本机私有存储空间（应用沙盒目录），我们使用本地数据库 Hive 进行存储，不会创建任何账号，也不会向任何服务器上传、备份或同步你的数据。':
      '你的所有紀錄都儲存在本機私有儲存空間（應用程式沙盒目錄），我們使用本機資料庫 Hive 進行儲存，不會建立任何帳號，也不會向任何伺服器上傳、備份或同步你的資料。',
  '我们看不到，也不收集': '我們看不到，也不收集',
  '没有联网请求、没有埋点、没有广告 SDK。知序 不收集你的姓名、设备信息或任何使用行为，开发者无法获取你的任何经期数据。':
      '沒有聯網請求、沒有埋點、沒有廣告 SDK。知序 不收集你的姓名、裝置資訊或任何使用行為，開發者無法取得你的任何經期資料。',
  '解锁知序 的数字密码仅保存在本机，不会上传到任何服务器，也不会离开这台设备。':
      '解鎖知序 的數位密碼僅儲存在本機，不會上傳到任何伺服器，也不會離開這台裝置。',
  '本地通知': '本機通知',
  '经期与易孕期提醒由系统本地调度，无需联网即可在指定时间弹出，不会将你的周期信息发送给任何第三方。':
      '經期與易孕期提醒由系統本機排程，無需聯網即可在指定時間跳出，不會將你的週期資訊傳送給任何第三方。',
  'AI 联网：可撤销授权，默认关闭': 'AI 聯網：可撤銷授權，預設關閉',
  'AI 顾问默认完全在本地运行，不发起任何网络请求。只有你主动开启联网授权、并自带 API Key（BYOK）后，才可能联网获取更个性化的解读。每次联网发送前都会展示脱敏数据预览，需你二次确认才会发送；发送内容仅含聚合统计，不含具体日期、备注、精确体重、自定义标签原文或任何身份信息。API Key 仅保存在系统安全存储，不进入备份、CSV、PDF 或日志，你可在「设置 → AI 顾问与联网授权」中随时一键撤销。':
      'AI 顧問預設完全在本機執行，不發起任何網路請求。只有你主動開啟聯網授權、並自備 API Key（BYOK）後，才可能聯網取得更個人化的解讀。每次聯網傳送前都會顯示去識別化資料預覽，需你二次確認才會傳送；傳送內容僅含彙總統計，不含具體日期、備註、精確體重、自訂標籤原文或任何身分資訊。API Key 僅儲存在系統安全儲存，不會進入備份、CSV、PDF 或日誌，你可在「設定 → AI 顧問與聯網授權」中隨時一鍵撤銷。',
  '备份与导出由你掌控': '備份與匯出由你掌控',
  '导出 / 备份功能会将数据生成为 CSV 文件保存在本机存储中，是否导出、导出到哪里、是否分享，完全由你决定。请妥善管理这些文件，避免被他人读取。':
      '匯出 / 備份功能會將資料產生為 CSV 檔案儲存在本機儲存空間，是否匯出、匯出到哪裡、是否分享，完全由你決定。請妥善管理這些檔案，避免被他人讀取。',
  '如何彻底删除': '如何徹底刪除',
  '想清空所有记录时，可在“设置 - 本地备份与恢复”中管理，或直接卸载应用——所有本地数据会随应用一同被清除，没有云端残留。':
      '想清除所有紀錄時，可在「設定 - 本機備份與還原」中管理，或直接解除安裝應用程式——所有本機資料會隨應用程式一同被清除，沒有雲端殘留。',
  '最后更新：2026 年 8 月': '最後更新：2026 年 8 月',

  // —— 個人化頁 ——
  '强调色 {accent} · 字体 {font} · 圆角 {shape}':
      '強調色 {accent} · 字體 {font} · 圓角 {shape}',
  '小': '小',
  '标准': '標準',
  '大': '大',
  '方正': '方正',
  '圆润': '圓潤',
  '已恢复默认设置': '已恢復預設設定',
  '恢复默认设置': '恢復預設設定',
  '强调色': '強調色',
  '影响导航选中圆、按钮、开关与图表高亮；周期阶段四色不变': '影響導覽選取圓、按鈕、開關與圖表高亮；週期階段四色不變',
  '字体大小': '字體大小',
  '最终系数 = max(所选档位, 系统字号缩放)': '最終係數 = max(所選檔位, 系統字級縮放)',
  '圆角与阴影': '圓角與陰影',
  '影响卡片圆角与阴影强度；图表与圆形元素不缩放': '影響卡片圓角與陰影強度；圖表與圓形元素不縮放',
  '首页模块': '首頁模組',
  '仅影响首页显示；周期卡片始终保留': '僅影響首頁顯示；週期卡片始終保留',
  '可关闭': '可關閉',
  '核心模块，始终显示': '核心模組，始終顯示',
  '周期卡片': '週期卡片',
  '快捷记录': '快速紀錄',
  '今日状态': '今日狀態',
  '周期环图': '週期環圖',
  '提醒提示': '提醒提示',
  '预览': '預覽',
  '这是一行正文，用于预览字号档位的实际效果。': '這是一行正文，用於預覽字級檔位的實際效果。',
  '主按钮': '主按鈕',
  '次按钮': '次按鈕',
  '玫瑰': '玫瑰',
  '薰衣草': '薰衣草',
  '矢车菊蓝': '矢車菊藍',
  '鼠尾草绿': '鼠尾草綠',
  '蜜桃橙': '蜜桃橙',
  '石墨灰': '石墨灰',

  // —— 頭像 ——
  '已选择「{name}」': '已選擇「{name}」',
  '当前头像：{name}': '目前頭像：{name}',
  '内置头像，纯本地保存': '內建頭像，純本機儲存',
  '头像: {name}': '頭像：{name}',
  '晨曦': '晨曦',
  '薄荷': '薄荷',
  '珍珠': '珍珠',
  '晴空': '晴空',
  '丁香': '丁香',
  '暖沙': '暖沙',
  '珊瑚': '珊瑚',
  '松林': '松林',
};
