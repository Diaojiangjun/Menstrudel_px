# 04 · UI 页面与导航

本章按“启动 → 主框架 → 五大主页 → 子页面 → 通用组件”的顺序说明 UI 层。所有页面均直接依赖 `CycleService.instance` 与 `AppColors/AppTheme`，没有额外的 ViewModel。

---

## 1. 启动与入口

### 1.1 `ZhixuApp`

文件：[lib/main.dart](../../lib/main.dart)

| 成员 | 说明 |
|---|---|
| `main()` | 绑定初始化 → `CycleService.instance.init()` → 设置 `Intl.defaultLocale = 'zh_CN'` → `runApp` |
| `ZhixuApp.build()` | 读取 `StorageService().getSettings()`，按 `onboardingDone` / `pinCode` 选择首页 |
| `MaterialApp` | 标题「知序」，`AppTheme.light`，仅支持 `zh_CN`，注册 Material/Widgets/Cupertino 本地化代理 |

### 1.2 `OnboardingScreen` 首次引导

文件：[lib/screens/onboarding_screen.dart](../../lib/screens/onboarding_screen.dart)

- **状态**：`_cycleLength`、`_periodLength`、`_reminderEnabled`、`_reminderDaysBefore`、`_fertilityEnabled`、昵称与身高输入控制器。
- **初始化**：从现有 `CycleSettings` 回填，支持“重新设置引导”。
- **`_finish()`**：
  1. 保存昵称（空则 `null`）、平均周期 / 经期、身高（120–220 才保存）、提醒开关、`onboardingDone = true`；
  2. 若任一提醒开启，请求通知权限；
  3. `CycleService.updateSettings()`；
  4. `pushReplacement` 到 `LockScreen`。
- **布局**：英雄区（logo/标题）→ 昵称卡 → 平均周期滑杆（21–35）→ 平均经期滑杆（3–8）→ 身高 → 提醒设置 → 「开始使用」。
- **辅助方法**：`_buildHeader`、`_buildNameCard`、`_buildCard`、`_buildSliderRow`、`_buildToggle`。

### 1.3 `LockScreen` PIN 锁屏

文件：[lib/screens/lock_screen.dart](../../lib/screens/lock_screen.dart)

- **双模式 + 启动解锁**：
  - `bootstrap = true`：Hive 尚未打开，输入 PIN 后调用 `HiveKeyStore.unlockWithPin()` 解包 DEK，再初始化服务。
  - `_isSetupMode = !bootstrap && !_auth.hasPin`：设置 4–6 位 PIN，需要二次确认；提供“暂不设置，直接进入”。
  - 已有 PIN 且非启动模式：验证解锁。
- **生物识别（可选）**：
  - `_initBiometric()`：冷启动以安全存储中是否存在 `zhixu.hive.biometric` 副本判断；会话内以设置开关 + PIN 判断。
  - `_unlockWithBiometric()`：调用 `AuthService.unlockWithBiometrics(bootstrap:)`，成功后解包 DEK 并进入主界面；自动弹窗仅一次，之后可点指纹按钮重试。
  - PIN 始终兜底，生物识别失败不扣减 PIN 尝试次数。
- **交互**：
  - `_onKey(String)`：数字追加、`del` 退格，满 6 位自动提交。
  - `_submitPin()`：异步并带 `_isSubmitting` 防重复提交；长度 < 4 报错；设置模式二次确认后调用 `AuthService.setPin`；验证模式 `await AuthService.validatePin`，旧明文 PIN 成功后自动迁移；启动模式捕获 `WrongPinException` 并写入安全存储退避状态。
  - `_skipLock()`：`AuthService.disableLock()` 后进入主界面。
  - `_goHome()`：启动模式回调 `onUnlocked`；普通启动 `pushReplacement(MainShell)`。
- **失败退避**：`initState` 异步读取安全存储中的失败状态；连续失败后显示“还可尝试 N 次”或“请 X 秒后再试”；锁定期间不执行哈希。
- **可见性标记**：`LockScreen.isVisible` 静态计数，避免后台锁定时在启动锁屏上再叠一层。
- **解锁回调**：`LockScreen({VoidCallback? onUnlocked, bool bootstrap = false, VoidCallback? onForgotPin})`；非空时仅回调，由 `AppLockGate` 或 `ZhixuStartupApp` 继续初始化 / 移除遮罩。
- **忘记密码**：仅启动解锁页显示“忘记密码？”，二次确认后由 `onForgotPin` 清除 PIN 凭据与本地数据并重新开始（不可恢复）。
- **响应式**：按屏幕高度计算 `scale`（< 640、880 区间），键盘宽度 `clamp(260, 360/可用宽度)`，适配小屏与平板。
- **视觉**：渐变背景 + 三个装饰圆 + 玫瑰渐变 logo + 6 个 PIN 圆点 + 3×4 数字键盘；开启生物识别时在键盘上方显示指纹按钮。

### 1.4 `AppLockGate` 后台重新锁定

文件：[lib/widgets/app_lock_gate.dart](../../lib/widgets/app_lock_gate.dart)

`AppLockGate` 放在 `MaterialApp.builder` 中包裹 Navigator，不改变启动路由：

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant OS as 系统
    participant G as AppLockGate
    participant L as LockScreen

    U->>OS: 切到后台
    OS->>G: paused（记录时间）
    U->>OS: 返回 App
    OS->>G: resumed
    alt 离开 >= 30 秒 且已设置 PIN 且已完成引导
        G->>G: 检查 LockScreen.isVisible
        alt 当前没有锁屏
            G->>L: 叠加 LockScreen(onUnlocked)
            U->>L: 输入正确 PIN
            L->>G: onUnlocked()
            G->>G: 移除遮罩，保留原导航栈
        else 启动锁屏仍可见
            G->>G: 跳过，避免重复锁定
        end
    else 未达阈值 / 未设置 PIN
        G->>G: 不锁定
    end
```

- 阈值固定 30 秒（`_lockAfter`）。
- 只监听 `paused` / `resumed`，短暂 `inactive`（如下拉通知栏）不会触发。
- 解锁后不回退到首页，用户回到离开前的页面。

---

## 2. 主框架

### 2.1 `MainShell`

文件：[lib/screens/main_shell.dart](../../lib/screens/main_shell.dart)

| 成员 | 说明 |
|---|---|
| `_index` | 当前 Tab（0–4） |
| `_screens` | `const [Home, Calendar, Insights, Care, Settings]` |
| `initState()` | 注册 post-frame 回调 `_maybeShowPrivacy()` |
| `_maybeShowPrivacy()` | `privacyAccepted == false` 时弹一次不可关闭的隐私说明；确认后写回设置 |
| `build()` | `Scaffold(body: _screens[_index], bottomNavigationBar: BottomNav)` |

> 当前实现每次切换 Tab 会重建目标页面（非 `IndexedStack`），但业务状态保存在单例中，不会丢失。

### 2.2 `BottomNav`

文件：[lib/widgets/bottom_nav.dart](../../lib/widgets/bottom_nav.dart)

- 5 个固定项：今日 / 日历 / 分析 / 关怀 / 我的。
- 选中项用玫瑰色胶囊背景 + 白色图标文字，带 200ms `AnimatedContainer` 过渡。
- 参数：`currentIndex`、`onTap`。

---

## 3. 五大主页面

### 3.1 `HomeScreen` 今日

文件：[lib/screens/home_screen.dart](../../lib/screens/home_screen.dart)

**数据来源**：`currentPhase`、`cycleDay`、`prediction`、`getLog(today)`、`anomalies`。

| 区块 | 方法 | 说明 |
|---|---|---|
| 问候 | `_greeting`、`_displayName`、`_buildHeader` | 早/午/晚安 + 昵称 + 日期 |
| 异常提醒 | `build` 内联 | 有异常时显示琥珀色卡片，点击进入 `InsightsScreen` |
| 周期卡 | `_buildCycleCard` | 阶段标签 + `CycleRing` + 倒计时/延迟文案 + 预测可靠性（`enhancedPrediction`：区间 / 置信度 / 依据）+ `_buildLegend` |
| 使用模式卡 | `_buildModeCard` | 非普通模式时显示：备孕 → 易孕窗口/排卵日 + BBT 建议；避孕 → 强制免责声明 |
| 快捷记录 | `_buildQuickLogGrid` | 横向 4 个入口：记经期 / 记流量 / 记痛感 / 记情绪，对应 `LogScreen(initialTab: 0..3)` |
| 今日状态 | `_buildTodayStatus`、`_summaryText` | 显示流量/痛感/症状（含强度）/情绪摘要，点击进入当天 `LogScreen` |

- 周期卡副标题：无预测 → “记录两次经期后可预测”；`daysUntilDue >= 0` → “预计 X 天后下次经期”；否则 “经期已延迟 X 天”。
- 周期卡在 `enhancedPrediction != null` 时追加一行「预测可靠性 高/中/低」胶囊 + 「预计 12月18日 · ±3 天」+「根据你最近 N 次周期推算，前后可能浮动 X 天」，回答“为什么是这个日期”。
- 空数据时由 `CycleRing` 显示「—」与“首次记录后开始预测”。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant H as HomeScreen
    participant L as LogScreen
    participant CS as CycleService
    participant SS as StorageService

    U->>H: 点击快捷记录（记经期 / 流量 / 痛感 / 情绪）
    H->>L: push LogScreen(initialTab: 0..3)
    L->>CS: getLog(选中日期)
    alt 已存在记录
        CS-->>L: DailyLog，回填各 Tab
    else 无记录
        L->>L: 流量 / 痛感均从「无」开始（不沿用历史值）
    end
    U->>L: 修改并点击「保存」
    L->>CS: saveLog(DailyLog)
    CS->>SS: 写入 Hive
    CS->>CS: refresh()
    CS-->>H: notifyListeners()
    L-->>H: pop(true)
    H-->>U: 今日状态 / 周期卡已更新
```

### 3.2 `CalendarScreen` 日历

文件：[lib/screens/calendar_screen.dart](../../lib/screens/calendar_screen.dart)

**依赖**：`table_calendar`。

| 成员/方法 | 说明 |
|---|---|
| `_focusedDay` / `_selectedDay` | 当前聚焦与选中日期 |
| `_buildCalendarCard` | `TableCalendar`，范围 2020–2030，周一开始，仅月视图 |
| `onDaySelected` | 更新选中并调用 `_showDayDetail` |
| `onDayLongPressed` | 直接打开当天 `LogScreen` 编辑 |
| `_buildMarkedCell` | 根据当天日志 / 预测阶段决定单元格颜色与角标 |
| `_dayCell` | 实心圆（有经期记录）或浅色圆（预测阶段），今天加边框，排卵日加粗边框 |
| `_buildFertilitySummary` | 下次经期 / 排卵日 / 易孕期三段摘要；排卵日来自试纸或体温时追加「排卵日依据」说明 |
| `_buildLegend` | 经期 / 卵泡期 / 易孕排卵 / 黄体期颜色图例 |
| `_showDayDetail` | 底部弹窗展示流量、痛感、情绪、备注、症状，并提供“在此日记录 / 编辑” |

**标记规则**：

- 当天 `log.isPeriod == true` → 玫瑰色实心圆。
- 否则若有阶段（非 `unknown/late`）→ 阶段浅色圆。
- 易孕期角标：`易孕N`（从易孕期首日算第 N 天，1–10 内显示）。
- 排卵日角标：`排卵`，使用琥珀色加粗边框。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Cal as CalendarScreen
    participant CS as CycleService
    participant Sheet as 日期详情弹窗
    participant L as LogScreen

    U->>Cal: 点击某一天
    Cal->>CS: getLog(day) / predictedCycle.getPhaseForDate(day)
    CS-->>Cal: 当日记录 + 阶段
    Cal->>Sheet: showModalBottomSheet(展示流量/痛感/情绪/症状)
    alt 点击「在此日记录 / 编辑」
        Sheet->>L: push LogScreen(date: day)
        U->>L: 修改并保存
        L->>CS: saveLog() → refresh()
    else 关闭弹窗
        Sheet-->>Cal: 返回日历
    end
    Cal-->>U: 标记与摘要随 notifyListeners 更新
```

### 3.3 `InsightsScreen` 分析

文件：[lib/screens/insights_screen.dart](../../lib/screens/insights_screen.dart)

**时间范围**：`_TimeRange { week, month, cycle, all }`，`_rangeDays()`：

| 范围 | 天数 |
|---|---|
| 7天 | 7 |
| 30天 | 30 |
| 本周期 | `today - 最近经期首日 + 1`，`clamp(7, 180)`；无经期返回 7 |
| 全部 | `today - 最早日志 + 1`，`clamp(7, 365)`；无日志返回 7 |

```mermaid
flowchart TD
    A["用户切换时间范围"] --> B{"_range"}
    B -->|"week"| C["days = 7"]
    B -->|"month"| D["days = 30"]
    B -->|"cycle"| E{"periods 为空？"}
    E -->|"是"| C
    E -->|"否"| F["days = today - 最近经期首日 + 1<br/>clamp(7, 180)"]
    B -->|"all"| G{"validLogs 为空？"}
    G -->|"是"| C
    G -->|"否"| H["days = today - 最早日志 + 1<br/>clamp(7, 365)"]
    C --> I["from = today - (days - 1)"]
    D --> I
    F --> I
    H --> I
    I --> J["体重趋势 / 情绪堆叠 / 症状堆叠按 from 过滤"]
```

| 区块 | 方法 | 说明 |
|---|---|---|
| AI 智能分析入口 | `_buildAiAnalysisEntry` | 卡片流最前的入口卡，push `AiAnalysisScreen` |
| 范围选择器 | `_buildRangeSelector` | 四段胶囊，切换 `_range` |
| 预测可靠性 | `_buildPredictionReliability` | 页头展示 `enhancedPrediction` 的区间、置信度与依据；排卵日来自试纸 / 体温时追加来源 |
| 使用模式提示 | `_buildModeBanner` | 备孕 → 提示关注易孕窗口与 BBT；避孕 → 强制免责声明 |
| 空态横幅 | `_buildEmptyReportBanner` | `cycleStats == null` 时提示“专属报告即将生成” |
| 概要 | `_buildStatsRow` | 平均周期 / 平均经期 / 周期波动（最长 - 最短） |
| 体重与 BMI | `_buildWeightCard` | 最新 / 平均 / 区间 + 体重折线图；用 `_periodBands` 在图上叠加经期竖向色带；点按数据点显示日期与体重 |
| 周期长度对比 | `_buildCycleCompareCard` | `cycleComparisons()` → 每周期一根柱，高于 / 低于平均分色，叠加平均虚线；点按显示周期长度与差值 |
| 常见症状 | `_buildSymptomStackCard` | `symptomStackByDay()` 堆叠柱状图 + 同范围症状占比 chips + 平均强度 + 记录天数/类型/最常见；点按柱显示日期与症状清单 |
| 症状 × 周期阶段 | `_buildSymptomPhaseCard` | `symptomPhaseStats()` 按实际历史周期归类，四个阶段各一行水平堆叠条 + 占比图例 |
| 情绪色彩 | `_buildMoodStackCard` | 同上，数据来自 `moodStackByDay()`；点按柱显示日期与情绪清单 |
| 痛感分布 | `_buildPainCard` | `_BarList` 横向占比条 |
| 异常提醒 | `_buildAnomalyCard` | 琥珀色卡片，严重项用玫瑰色图标；每条带「仅供参考，不构成医疗诊断」；底部「不再提示」写入 `dismissedAnomalyIds` |

**辅助**：

- `_entrance(Widget)`：600ms 淡入 + 上移动画，不依赖 `fl_chart` 内部 API。
- `_freqFromStack`：从范围内每日堆叠数据汇总标签天数，保证 chips 与柱状图同范围。
- `_avg/_min/_max`：体重序列统计。
- `_periodBands`：把经期区间映射到体重图的 x 轴索引，生成 `VerticalRangeAnnotation`。
- 底部 `_BarList` / `_BarItem`：通用横向条形列表。

### 3.4 `CareScreen` 关怀

文件：[lib/screens/care_screen.dart](../../lib/screens/care_screen.dart)

| 区块 | 方法 | 说明 |
|---|---|---|
| 头部 | `_header` | 「关怀」+ 日期 + 当前阶段胶囊 |
| 阶段关怀 | `_phaseCareCard` | 阶段名 + “本阶段还剩 X 天” + `care.highlight` + 饮食/运动/情绪/睡眠四维建议 |
| 今日去谣 | `_todayMythCard` | `myths[todaysMythIndex(today)]`，显示分类与误区，按钮进入详情 |
| 入口网格 | `_entryTiles` | 月经去谣 / 饮食建议 / 女生注意 / 提醒设置 |

- 数据全部来自 `careFor(phase)` 与 `CycleService`。
- “提醒设置”push `SettingsScreen(showBackButton: true)`（非切换底部 Tab），页面左上角提供返回按钮。

### 3.5 `SettingsScreen` 我的

文件：[lib/screens/settings_screen.dart](../../lib/screens/settings_screen.dart)

| 区块 | 方法 | 说明 |
|---|---|---|
| 资料卡 | `_buildProfileCard`、`_editName` | 昵称 + 已记录天数，点击修改昵称（最长 12 字） |
| 语言 | `_buildLanguageCard`、`_pickLanguage` | 跟随系统 / 简体中文 / 繁體中文 / English；保存后立即重建 `MaterialApp`，通知按新语言重排 |
| 提醒设置 | `_buildReminderCard`、`_buildToggle`、`_buildTimeRow`、`_ensureNotificationPermission` | 8 个开关（经期 / 易孕 / 经期当天 / 排卵日 / PMS / 每日健康 / 每日记录 / 静默时段）+ 提前天数滑杆 + 记录提醒时间与静默时段时间选择；开启提醒前请求通知权限 |
| 使用模式 | `_buildModeCard` | 普通 / 备孕 / 避孕三档；备孕显示 BBT 建议，避孕强制免责声明；切换只影响首页与洞察视角 |
| 服药提醒 | `_buildMedicationCard`、`_addMedication`、`_editMedicationTime` | 添加名称/剂量/每日时间；启停与删除；最多 10 条，按静默时段校正后每天重复提醒 |
| 桌面小组件 | `_buildWidgetCard`、`_pinWidget` | `HomeWidget.requestPinWidget('HomeScreenWidgetProvider')` |
| 数字密码 | `_setPin`、`_disablePin`、`_promptPin`、`_promptNewPin` | 未设置时直接设置；已设置时先验证当前 PIN 再修改；关闭也需验证当前 PIN。凭据写入系统安全存储 |
| 生物识别解锁 | `_toggleBiometric`、`AuthService.enableBiometricUnlock` | 仅在已设置 PIN 时显示；开启需设备已录入且当场验证一次生物识别，关闭即删除 DEK 副本 |
| 周期参数 | `_editInt` | 平均周期（21–35）、平均经期（3–8） |
| 身高 | `_editHeight` | 120–220 cm，用于 BMI |
| 阶段图例 | `_buildPhaseLegend` | 四种阶段颜色说明 |
| 本地备份与恢复 | `_openBackupDialog`、`_backupData`、`_backupDataEncrypted`、`_restoreBackup`、`_restoreEncryptedBackup`、`_openCsvImportDialog`、`_importCsvFile` | 加密备份（AES-GCM + 密码，`.zhixu`）与明文 JSON 备份；恢复前自动生成 `pre_restore` 备份；加密备份恢复需输入密码并展示记录数 / 日期范围；支持 CSV 合并导入 |
| WebDAV 云同步 | 内联导航 → `WebDavScreen` | 手动上传 / 恢复 AES-GCM 加密备份；副标题显示未配置或上次同步时间；凭据只存系统安全存储 |
| 导出数据 | `_exportData`、`_openFile`、`_showPath` | CSV 导出，SnackBar 提供「打开」（`open_filex`），失败回退路径说明 |
| 导出周期报告 | `_exportPdf` | `ReportService.saveReportToFile()` + `OpenFilex.open` |
| 清空全部数据 | `_clearAllData` | 二次确认后删除记录与设置、取消通知、重置小组件，并回到引导页 |
| 重新引导 | `_reOnboard` | 置 `onboardingDone = false` 并跳转引导页（不删除记录） |
| 隐私说明 | 内联导航 | push `PrivacyScreen` |
| 关于 | 内联导航 | push `AboutScreen` |

- 统一通过 `_saveSettings(CycleSettings)` → `CycleService.updateSettings()` 保存并刷新通知。
- 提醒开关开启前先请求通知权限，被拒绝时回滚开关；提醒天数滑块拖动过程只更新界面，`onChangeEnd` 才写 Hive 并重排通知。
- 导出/备份类 SnackBar 显式 `persist: false`，避免带 action 时长期遮挡页面。
- 备份恢复流程：解析并全量校验 → 二次确认 → 生成 `pre_restore` 备份 → `restoreBackup()` 批量写入并刷新。
- 清空流程：二次确认 → `CycleService.clearAllData()` → `pushAndRemoveUntil(OnboardingScreen)`。
- 设置分组使用 `Material` 包裹 `ListTile`（而不是带背景色的 `Container` / `DecoratedBox`），确保点击水波纹与背景可见，避免 debug 下反复抛出 “ListTile background color or ink splashes may be invisible”。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant NS as NotificationService
    participant CS as CycleService
    participant SS as StorageService

    U->>Set: 打开 / 关闭某个提醒开关
    alt 开启提醒
        Set->>NS: requestPermission()
        NS-->>Set: 权限结果
    end
    Set->>Set: 修改 CycleSettings 字段
    Set->>CS: updateSettings(settings)
    CS->>SS: saveSettings()
    CS->>NS: _scheduleNotifications() 重排 6 类通知
    CS-->>Set: notifyListeners()
    Set-->>U: 开关与副标题刷新
```

---

## 4. 子页面

### 4.1 `LogScreen` 记录

文件：[lib/screens/log_screen.dart](../../lib/screens/log_screen.dart)

- **参数**：`DateTime? date`（默认今天）、`int initialTab`（0–4）。
- **五个 Tab**：经期 / 流量 / 痛感 / 情绪 / 症状。
- **初始化**：
  - 有记录：回填流量、痛感、情绪、症状、备注、体重。
  - 无记录：流量默认「无」、痛感默认「无痛」，均不沿用上次值，避免只补记情绪/症状时静默写入流量或痛感。
- **布局**：`Column(Expanded(TabBarView) + SafeArea(保存按钮))`，键盘弹出时保存按钮仍可见；各 Tab 内容可滚动。
- **`_save()`**：
  1. `_saving` 防重入并显示 loading；
  2. 构造 `DailyLog`（体重 `double.tryParse`，空备注存 `null`）；
  3. `CycleService.saveLog()`；
  4. `Navigator.pop(context, true)`。
- **删除记录**：已有记录时 AppBar 显示删除按钮，二次确认后删除当天记录并返回。
- **情绪 / 症状**：内置标签 + 自定义标签；`_addCustomChip` 弹窗输入（最长 10 字）并持久化到设置。
- **症状强度**：选中症状后出现「症状强度」区，每个症状可选 1 轻 / 2 中 / 3 重，写入 `DailyLog.symptomIntensity`。
- **体重**：`FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}'))`，最多 1 位小数。
- **备孕与身体指标（症状 Tab 内）**：基础体温（℃）、睡眠时长（小时）、宫颈粘液（干爽/粘稠/乳状/蛋清样）、排卵试纸（阴性/阳性/强阳）、经期观察「有血块」；均为可选，写入 `DailyLog` 新字段。
- **经期 Tab**：“正在经期”开关打开时默认设为 `FlowRate.medium`，关闭设为 `none`。

```mermaid
flowchart TD
    A["点击保存"] --> B["读取 weight / note 输入"]
    B --> C["double.tryParse(weight)"]
    C --> D["构造 DailyLog<br/>空备注 → null"]
    D --> E["CycleService.saveLog()"]
    E --> F["StorageService 写 Hive"]
    F --> G["CycleService.refresh()<br/>重算周期 / 预测 / 通知 / 小组件"]
    G --> I["Navigator.pop(context, true)"]
```

### 4.2 `MythListScreen` 去谣列表

文件：[lib/screens/myth_list_screen.dart](../../lib/screens/myth_list_screen.dart)

- 展示全部 `myths`（22 条）。
- `_favOnly` 开关：仅显示 `CycleService.favoriteMythIds` 中的条目；空时提示“还没有收藏”。
- 点击进入 `MythDetailScreen`；右侧显示收藏心形。

### 4.3 `MythDetailScreen` 去谣详情

文件：[lib/screens/myth_detail_screen.dart](../../lib/screens/myth_detail_screen.dart)

- 参数：`Myth myth`。
- 展示分类、误区（删除线）、真相、为什么、来源。
- 反馈：`_feedbackChip(1, 有用)` / `(-1, 没用)`，再次点击取消。
- 收藏按钮：`toggleFavoriteMyth`。

### 4.4 `DietScreen` 饮食建议

文件：[lib/screens/diet_screen.dart](../../lib/screens/diet_screen.dart)

- 顶部显示当前阶段标签与 `care.diet`。
- 下方 5 条通用饮食原则：补铁、补钙与镁、温润为主、少盐少糖、咖啡因适量。

### 4.5 `HealthTipsScreen` 女生注意

文件：[lib/screens/health_tips_screen.dart](../../lib/screens/health_tips_screen.dart)

- 6 条静态建议：经期卫生、保暖、适度运动、睡眠与休息、记录观察、这些情况建议就医。
- 纯展示，无状态。

### 4.6 `PrivacyScreen` / `AboutScreen`

- [privacy_screen.dart](../../lib/screens/privacy_screen.dart)：数据本地、无收集、PIN、本地通知、备份由用户掌控、彻底删除方式、最后更新日期。
- [about_screen.dart](../../lib/screens/about_screen.dart)：产品定位、设计理念、核心功能、离线优先、免责声明、版本 1.0.0。

---

### 4.7 `WebDavScreen` WebDAV 云同步

文件：[lib/screens/webdav_screen.dart](../../lib/screens/webdav_screen.dart)

- 入口：设置页「WebDAV 云同步」，副标题显示「未配置 / 已配置 · 尚未同步 / 上次同步：…」。
- 三个区块：同步状态（测试连接）、服务器配置（地址 / 用户名 / WebDAV 密码 / 同步密码 + 保存）、云端备份（立即上传 / 从云端恢复）。
- 保存：地址与用户名经 `CycleService.patchSettings()` 落库；密码与同步密码写系统安全存储，保存后输入框清空且不回显。
- 同步密码至少 6 位；云端文件固定为 `zhixu_sync.zhixu`，上传覆盖旧文件。
- 恢复流程：二次确认 → 自动生成本地 `pre_restore` 明文备份 → 下载并解密 → `CycleService.restoreBackup()` → 更新上次同步时间。
- 网络调用期间 `_busy` 为 true，按钮禁用；`WebDavException` / `FormatException` 统一转中文 SnackBar。

### 4.8 `AiAnalysisScreen` AI 智能分析

文件：[lib/screens/ai_analysis_screen.dart](../../lib/screens/ai_analysis_screen.dart)

- 入口：分析页顶部入口卡、AI 顾问页右上角「AI 智能分析」按钮。
- 本地规则分析（默认、零网络）：周期规律、周期趋势、症状与阶段、情绪与痛感（含共现比例）、睡眠与症状、生活方式、健康提醒；每节带等级色、标签与统一免责声明。
- 数据不足时只显示诚实的空态，不编造周期数字；此时导出 / 分享按钮禁用。
- 云端深度分析：仅 `aiCloudEnabled && Key 存在` 时可用；点击后先展示脱敏预览（`AiConsentSheet`），确认后才请求，失败自动降级并保留本地分析；请求不写入 AI 顾问的内存会话。
- 云端结果优先以结构化分区展示（总体结论、多维结论、需要关注、日常建议），并标明模型名与生成时间；解析失败自动回退原始文本；按钮在生成中禁用，成功后变为「重新生成」，失败可直接重试。
- 报告导出 / 分享：顶部「导出报告 / 分享报告」生成 `AiAnalysisReportService` PDF；先落盘再调用系统分享，分享失败时给出已保存路径。
- 继续追问：页面底部输入框，云端每次仍预览 + 确认，未联网时直接本地回答；追问记录仅存页面内存。
- 云端发送内容复用 `AiPayload` 白名单：聚合周期值、当前阶段 key、内置标签频次、BMI 区间与固定问题，不含日期 / 备注 / 精确体重 / 自定义标签原文。

---

## 5. 通用组件

### 5.1 `CycleRing`

文件：[lib/widgets/cycle_ring.dart](../../lib/widgets/cycle_ring.dart)

- 参数：`cycleDay`、`cycleLength`（默认 28）。
- 200×200 的 `CustomPaint` 环形，中心显示“第 X 天”与预测文案。
- `_predictionText`：
  - `cycleDay <= 0` → “首次记录后开始预测”；
  - 距排卵前 → “预计 N 天后排卵”；
  - 排卵日 → “今天可能是排卵日”；
  - 排卵后 → “预计 N 天后下次经期”或“经期可能快来了”。
- `_CycleRingPainter` 的阶段区间是**硬编码**的：`[0,5)` 经期、`[5,13)` 卵泡期、`[13,16)` 易孕期、`[16,cycleLength)` 黄体期，不读取用户实际经期长度。
- `shouldRepaint` 恒返回 `false`，当 `cycleLength` 等字段变化而 RenderObject 复用时，环形弧线可能不会重绘；中心文字由普通 `Text` 构建，不受影响。若需要随周期长度实时变化，应改为比较字段的 `shouldRepaint` 实现。

### 5.2 `BottomNav`

见 2.2 节。

---

## 6. 导航关系总表

| 起点 | 动作 | 目标 |
|---|---|---|
| `ZhixuApp` | 未完成引导 | `OnboardingScreen` |
| `ZhixuApp` | 已引导 + 有 PIN | `LockScreen` |
| `ZhixuApp` | 已引导 + 无 PIN | `MainShell` |
| `OnboardingScreen` | 开始使用 | `LockScreen`（`pushReplacement`） |
| `LockScreen` | 解锁 / 跳过 | `MainShell`（`pushReplacement`） |
| `HomeScreen` | 异常卡 | `InsightsScreen` |
| `HomeScreen` | 快捷记录 / 今日状态 | `LogScreen` |
| `CalendarScreen` | 点击日期 | 底部详情 → `LogScreen` |
| `CalendarScreen` | 长按日期 | `LogScreen` |
| `CareScreen` | 月经去谣 | `MythListScreen` |
| `CareScreen` | 去谣详情 | `MythDetailScreen` |
| `CareScreen` | 饮食建议 | `DietScreen` |
| `CareScreen` | 女生注意 | `HealthTipsScreen` |
| `CareScreen` | 提醒设置 | `SettingsScreen` |
| `MythListScreen` | 条目 | `MythDetailScreen` |
| `SettingsScreen` | 隐私 / 关于 | `PrivacyScreen` / `AboutScreen` |
| `SettingsScreen` | 重新引导 | `OnboardingScreen`（`pushReplacement`） |

---

## 7. UI 约定

- **主题颜色**：统一使用 `AppColors`（`bgPage #FFF6F4`、`rosePrimary #E15F86`、`bgCard #FFFFFF` 等），不直接写死颜色（少量图表色除外）。
- **卡片**：圆角 20–24，白底，无边框或 `borderSubtle` 细边，阴影很轻。
- **文本**：标题 `w600/w700`，正文 13–14，次要信息 `textSecondary/textTertiary`。
- **订阅方式**：需要随数据变化刷新的页面使用 `ListenableBuilder(listenable: CycleService.instance)`；纯静态页不使用。
- **异步上下文**：设置、导出等异步回调中先判断 `mounted` 再使用 `context`。
- **弹窗**：编辑类使用 `AlertDialog`，日期详情使用 `showModalBottomSheet`，破坏性操作（恢复备份、重新引导）都有二次确认。
- **弹窗控制器**：弹窗内的 `TextEditingController` 必须由弹窗自己的 `State` 持有并在 `State.dispose()` 释放；不要在 `await showDialog()` 返回后立即 dispose——路由退场动画仍会重建 `TextField`，真机会抛 “A TextEditingController was used after being disposed”。
- **文案**：所有用户可见文本统一走 `tr('中文')`（`lib/l10n/l10n.dart`）；带变量用 `{name}` 占位符；枚举展示用 `.l10nLabel`，不要改枚举 `label`（历史数据存储 key）。词典按功能域放在 `lib/l10n/strings_*.dart`，缺词自动回落中文。
- **日期**：使用 `DateFormat(..., Localizations.localeOf(context).toLanguageTag())`，保证英文 / 繁体界面不出现简体日期格式。
