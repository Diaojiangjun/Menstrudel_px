/// 引导 / 解锁 / 通用组件（导航栏、隐私弹窗、AI 同意、周期环）文案。
///
/// 由对应迁移任务补充词条；缺词时自动回落中文。
const Map<String, String> enOnboardingLock = <String, String>{
  // —— 引导页 ——
  '平均月经周期': 'Average cycle length',
  '从月经第一天到下次月经前一天':
      'From the first day of your period to the day before your next period',
  '平均经期长度': 'Average period length',
  '每次月经持续的天数': 'How many days your period lasts',
  '身高（可选）': 'Height (optional)',
  '用于自动计算 BMI，可稍后在设置里修改':
      'Used to calculate BMI automatically. You can change it later in Settings.',
  '例如 162': 'e.g. 162',
  '提醒设置': 'Reminders',
  '本地通知，全程离线': 'Local notifications, fully offline',
  '经期提醒': 'Period reminder',
  '提前 {n} 天通知': 'Notify me {n} days ahead',
  '易孕期提醒': 'Fertile window reminder',
  '易孕期开始时提醒': 'Remind me when the fertile window starts',
  '无账号 · 无联网 · 数据不上传': 'No account · no internet · no data uploads',
  '欢迎使用 知序': 'Welcome to Zhixu',
  '先告诉 知序 一些你的周期习惯，我们会更懂你':
      "Tell Zhixu about your cycle and we'll understand you better",
  '怎么称呼你？': 'What should we call you?',
  '用于首页问候，仅保存在本机': 'Used for your home greeting, stored only on this device',
  '例如：小雅 / 可可': 'e.g. Xiaoya / Coco',

  // —— 底部导航 ——
  '今日': 'Today',
  '分析': 'Analysis',

  // —— 隐私说明 ——
  '隐私说明': 'Privacy notice',
  '知序 的所有经期与健康数据仅存储在你本机设备上，不会上传到任何服务器。'
          'AI 顾问默认本地运行；只有你主动授权后才会联网，且发送前可预览、授权可随时撤销。'
          '你可以随时在「设置 → 隐私说明」中查看，并自行导出或删除数据。':
      'All of your cycle and health data in Zhixu is stored only on this device '
      'and is never uploaded to any server. The AI advisor runs locally by default; '
      'it only connects to the internet after you grant permission, and you can '
      'preview what will be sent before it leaves your device and revoke permission '
      'at any time. You can view this notice anytime under Settings → Privacy notice, '
      'and export or delete your data yourself.',
  '我已知晓': 'Got it',

  // —— AI 联网授权 ——
  '授权联网前，请确认本次发送的数据':
      'Before granting internet access, review the data being sent',
  '只有在你点击「确认发送」后，以下脱敏聚合数据才会发往你设置的服务商。'
          '不包含具体日期、备注、精确体重、自定义标签原文，也不包含 PIN、'
          '密码或 API Key。API Key 仅作为请求头发往你指定的服务商。':
      'Only after you tap "Send" will the anonymized, aggregated data below '
      'be sent to the provider you configured. It does not include exact dates, '
      'notes, precise weight, raw custom tags, or your PIN, password, or API key. '
      'Your API key is sent only as a request header to the provider you specify.',
  'AI 生成，仅供参考；如有不适请咨询医生。':
      'AI-generated, for reference only. Consult a doctor if you feel unwell.',
  '取消，仅本地': 'Cancel, stay local',
  '确认发送': 'Send',
  'AI 顾问': 'AI advisor',

  // —— 解锁页 ——
  '生物识别解锁失败，请使用密码': 'Biometric unlock failed. Use your PIN.',
  '尝试次数过多，请 {n} 秒后再试': 'Too many attempts. Try again in {n} seconds.',
  '忘记密码': 'Forgot PIN',
  '知序 的数据密钥由数字密码保护，忘记密码后无法解密并恢复原有记录。\n\n'
          '你可以清除本地数据后重新开始，此操作不可恢复。':
      'The data key for Zhixu is protected by your PIN. If you forget it, your '
      'existing records cannot be decrypted or recovered.\n\n'
      'You can erase local data and start over. This cannot be undone.',
  '清除并重新开始': 'Erase and start over',
  '请输入 6 位密码': 'Enter a 6-digit PIN',
  '请输入至少 4 位密码': 'Enter at least 4 digits',
  '密码不正确，还可尝试 {n} 次': 'Incorrect PIN. {n} attempts left.',
  '密码不正确，请重试': 'Incorrect PIN. Try again.',
  '无法解锁本地数据，请重试': 'Unable to unlock local data. Try again.',
  '两次输入的密码不一致': "The PINs don't match",
  '操作失败，请重试': 'Something went wrong. Try again.',
  '关闭密码锁失败，请重试': 'Failed to turn off the PIN lock. Try again.',
  '使用生物识别解锁': 'Unlock with biometrics',
  '点击使用指纹 / 面容解锁': 'Tap to unlock with fingerprint / Face ID',
  '暂不设置，直接进入': 'Skip for now',
  '忘记密码？': 'Forgot PIN?',
  '设置解锁密码': 'Set unlock PIN',
  '欢迎回来': 'Welcome back',
  '再次输入以确认': 'Enter it again to confirm',
  '设置一个 6 位数字密码，保护你的经期日记': 'Set a 6-digit PIN to protect your cycle diary',
  '请输入密码解锁知序': 'Enter your PIN to unlock Zhixu',
  '确定': 'Confirm',
  '解锁': 'Unlock',

  // —— 启动错误页 ——
  '本地数据初始化失败': 'Failed to initialize local data',
  '请重试。若反复失败，请不要清除应用数据，并联系支持。':
      'Please retry. If it keeps failing, do not erase app data and contact support.',
};

const Map<String, String> twOnboardingLock = <String, String>{
  // —— 引導頁 ——
  '平均月经周期': '平均月經週期',
  '从月经第一天到下次月经前一天': '從月經第一天到下次月經前一天',
  '平均经期长度': '平均經期長度',
  '每次月经持续的天数': '每次月經持續的天數',
  '身高（可选）': '身高（選填）',
  '用于自动计算 BMI，可稍后在设置里修改': '用於自動計算 BMI，可稍後在設定裡修改',
  '例如 162': '例如 162',
  '提醒设置': '提醒設定',
  '本地通知，全程离线': '本機通知，全程離線',
  '经期提醒': '經期提醒',
  '提前 {n} 天通知': '提前 {n} 天通知',
  '易孕期提醒': '易孕期提醒',
  '易孕期开始时提醒': '易孕期開始時提醒',
  '无账号 · 无联网 · 数据不上传': '無帳號 · 無網路 · 資料不上傳',
  '欢迎使用 知序': '歡迎使用 知序',
  '先告诉 知序 一些你的周期习惯，我们会更懂你': '先告訴 知序 一些你的週期習慣，我們會更懂你',
  '怎么称呼你？': '怎麼稱呼你？',
  '用于首页问候，仅保存在本机': '用於首頁問候，僅儲存在本機',
  '例如：小雅 / 可可': '例如：小雅 / 可可',

  // —— 底部導覽 ——
  '今日': '今日',
  '分析': '分析',

  // —— 隱私說明 ——
  '隐私说明': '隱私說明',
  '知序 的所有经期与健康数据仅存储在你本机设备上，不会上传到任何服务器。'
          'AI 顾问默认本地运行；只有你主动授权后才会联网，且发送前可预览、授权可随时撤销。'
          '你可以随时在「设置 → 隐私说明」中查看，并自行导出或删除数据。':
      '知序 的所有經期與健康資料僅儲存在你本機裝置上，不會上傳到任何伺服器。'
      'AI 顧問預設在本機執行；只有你主動授權後才會連上網路，且發送前可預覽、'
      '授權可隨時撤銷。你可以隨時在「設定 → 隱私說明」中查看，並自行匯出或刪除資料。',
  '我已知晓': '我已知曉',

  // —— AI 連網授權 ——
  '授权联网前，请确认本次发送的数据': '授權連網前，請確認本次傳送的資料',
  '只有在你点击「确认发送」后，以下脱敏聚合数据才会发往你设置的服务商。'
          '不包含具体日期、备注、精确体重、自定义标签原文，也不包含 PIN、'
          '密码或 API Key。API Key 仅作为请求头发往你指定的服务商。':
      '只有在你點選「確認傳送」後，以下去識別化的彙整資料才會傳送到你設定的服務商。'
      '不包含具體日期、備註、精確體重、自訂標籤原文，也不包含 PIN、密碼或 API Key。'
      'API Key 僅作為請求標頭傳送到你指定的服務商。',
  'AI 生成，仅供参考；如有不适请咨询医生。': 'AI 生成，僅供參考；如有不適請諮詢醫師。',
  '取消，仅本地': '取消，僅限本機',
  '确认发送': '確認傳送',
  'AI 顾问': 'AI 顧問',

  // —— 解鎖頁 ——
  '生物识别解锁失败，请使用密码': '生物辨識解鎖失敗，請使用密碼',
  '尝试次数过多，请 {n} 秒后再试': '嘗試次數過多，請 {n} 秒後再試',
  '忘记密码': '忘記密碼',
  '知序 的数据密钥由数字密码保护，忘记密码后无法解密并恢复原有记录。\n\n'
          '你可以清除本地数据后重新开始，此操作不可恢复。':
      '知序 的資料金鑰由數位密碼保護，忘記密碼後將無法解密並還原原有紀錄。\n\n'
      '你可以清除本機資料後重新開始，此操作無法復原。',
  '清除并重新开始': '清除並重新開始',
  '请输入 6 位密码': '請輸入 6 位數密碼',
  '请输入至少 4 位密码': '請輸入至少 4 位數密碼',
  '密码不正确，还可尝试 {n} 次': '密碼不正確，還可嘗試 {n} 次',
  '密码不正确，请重试': '密碼不正確，請重試',
  '无法解锁本地数据，请重试': '無法解鎖本機資料，請重試',
  '两次输入的密码不一致': '兩次輸入的密碼不一致',
  '操作失败，请重试': '操作失敗，請重試',
  '关闭密码锁失败，请重试': '關閉密碼鎖失敗，請重試',
  '使用生物识别解锁': '使用生物辨識解鎖',
  '点击使用指纹 / 面容解锁': '點擊使用指紋 / 面容解鎖',
  '暂不设置，直接进入': '暫不設定，直接進入',
  '忘记密码？': '忘記密碼？',
  '设置解锁密码': '設定解鎖密碼',
  '欢迎回来': '歡迎回來',
  '再次输入以确认': '再次輸入以確認',
  '设置一个 6 位数字密码，保护你的经期日记': '設定一個 6 位數密碼，保護你的經期日記',
  '请输入密码解锁知序': '請輸入密碼解鎖知序',
  '确定': '確定',
  '解锁': '解鎖',

  // —— 啟動錯誤頁 ——
  '本地数据初始化失败': '本機資料初始化失敗',
  '请重试。若反复失败，请不要清除应用数据，并联系支持。': '請重試。若反覆失敗，請不要清除應用程式資料，並聯絡支援。',
};
