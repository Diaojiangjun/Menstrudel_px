# 03 · 服务层与核心算法

本章覆盖 `lib/services/` 与 `lib/utils/` 的实现细节：谁负责什么、关键函数如何工作、边界条件与调用方。

---

## 1. 服务总览

| 服务 | 文件 | 实例形态 | 核心职责 |
|---|---|---|---|
| `StorageService` | `storage_service.dart` | 工厂单例 | SQLCipher 加密 SQLite + 内存缓存，读写 `DailyLog` 与 `CycleSettings` |
| `CycleService` | `cycle_service.dart` | 静态单例 + `ChangeNotifier` | 业务编排、派生计算、通知排程、小组件刷新、UI 广播 |
| `NotificationService` | `notification_service.dart` | 静态单例 | 6 类本地通知的初始化、授权、排程、取消 |
| `ExportService` | `export_service.dart` | 全静态 | CSV 导出/导入、JSON 全量备份、AES-GCM 加密备份（`.zhixu`） |
| `WebDavService` | `webdav_service.dart` | 静态单例 | WebDAV 连接测试、加密备份上传 / 下载（仅手动触发） |
| `WebDavCredentialStore` | `webdav_credential_store.dart` | 接口 + `SecureWebDavCredentialStore` | WebDAV 密码 / 同步密码的安全存储读写与清除 |
| `AiAnalysisReportService` | `ai_analysis_report_service.dart` | 全静态 | AI 智能分析 PDF 生成、保存与系统分享 |
| `ReportService` | `report_service.dart` | 全静态 | 生成中文 PDF 周期健康报告并落盘 |
| `WidgetController` | `widget_controller.dart` | 静态单例 | 通过 `home_widget` 写数据并刷新 Android 小组件 |
| `AuthService` | `auth_service.dart` | 普通类（多处 new） | PIN 校验（PBKDF2 + 安全存储）、设置、修改、关闭、失败退避 |
| `PinCredentialStore` | `pin_credential_store.dart` | 接口 + `SecurePinCredentialStore` | PIN salt / hash / version 的安全存储读写与删除 |
| `HiveKeyStore` | `hive_key_store.dart` | 静态单例 | 生成 DEK；用 PIN 派生 KEK 或设备 KEK 通过 AES-GCM 包装 / 解包 Hive 密钥 |
| `PeriodPredictor` | `lib/utils/period_predictor.dart` | 全静态 | 周期统计与下次经期预测 |
| `CyclePhasePredictor` | `lib/utils/cycle_phase_predictor.dart` | 全静态 | 由最近经期推算各阶段关键日 |

---

## 2. `StorageService` 本地存储

文件：[lib/services/storage_service.dart](../../lib/services/storage_service.dart)

### 2.1 结构

```dart
class StorageService {
  static const String _dbFileName = 'zhixu_secure.db';
  static const String _migrationMetaKey = 'hive_migrated';
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;

  SecureStore? _store;                 // 生产：SqlCipherStore；测试：MemoryStore
  final Map<String, DailyLog> _logs;   // 启动时一次性载入
  CycleSettings? _settings;
}
```

- 生产后端 [secure_store.dart](../../lib/services/secure_store.dart)：`SqlCipherStore`（`sqflite_sqlcipher`）把日志 / 设置写入加密 SQLite；表为 `daily_logs(date,payload)`、`app_settings(id,payload)`、`meta(key,value)`。
- SQLCipher 密码 = 已解锁的 Hive 数据密钥（Base64），因此 PIN / 生物识别 / 设备 KEK 的密钥体系保持原样。
- 读接口保持同步：`init()` 打开数据库后一次性载入内存缓存；`getLog/getAllLogs/getSettings` 直接读缓存。
- 写接口先更新缓存再写库（write-through），页面无需改为异步读取。
- 首次启动自动迁移旧版 Hive Box：明文 `dailyLogs` / `settings` 先读，加密 `dailyLogsEnc` / `settingsEnc` 覆盖；迁移成功后写 `meta.hive_migrated` 并删除旧 Box；失败保留旧 Box 并在启动错误页提示，避免静默丢数据。
- 后续启动检测到 `hive_migrated` 标记后不再初始化 Hive，Hive 仅作为一次性迁移来源保留依赖。

### 2.2 方法

| 方法 | 行为 |
|---|---|
| `init({List<int>? dataKey, String? hivePath})` | 打开 SQLCipher 库 → 迁移旧 Hive（如需）→ 载入缓存 |
| `saveLog(DailyLog)` | 更新缓存 + `INSERT OR REPLACE`，key = `yyyy-MM-dd` |
| `getLog(DateTime)` | 从缓存读单日 |
| `getAllLogs()` | 返回缓存中的全部日志 |
| `deleteLog(DateTime)` | 删除缓存与数据库行 |
| `getSettings()` | 返回缓存设置；载入时解析失败回落默认值 |
| `saveSettings(CycleSettings)` | 更新缓存 + 覆盖写入 `app_settings` |
| `clearAll()` | 清空日志 / 设置行与缓存（保留库文件） |
| `wipe()` | 关闭并删除 SQLCipher 库，同时清理旧 Hive Box |

### 2.3 注意

- 测试通过 `StorageService.debugStoreFactory` 注入 `MemoryStore`，不依赖 SQLCipher 原生插件；`debugReset()` 清理单例缓存。
- 未初始化时写操作仅更新内存缓存（正常启动流程不会出现）。
- 模型兼容性仍依赖各自 `fromJson` 的默认值；数据库 schema 版本见 `SqlCipherStore.schemaVersion`。
- PIN 凭据不在此层：数据库只保存 `pinConfigured` 标记；salt / hash 与失败退避状态都在系统安全存储。
- 恢复备份前仍会生成 `pre_restore` 备份；SQLCipher 库内批量写入使用 batch。

---

## 3. `CycleService` 业务编排层

文件：[lib/services/cycle_service.dart](../../lib/services/cycle_service.dart)

### 3.1 单例与状态

```dart
class CycleService extends ChangeNotifier {
  static final CycleService instance = CycleService._();
  CycleService._();
}
```

内部持有：

| 字段 | 类型 | 说明 |
|---|---|---|
| `_logs` | `List<DailyLog>` | 全部日志 |
| `_periods` | `List<Period>` | 推导出的经期 |
| `_prediction` | `PeriodPredictionResult?` | 下次经期预测 |
| `_predictedCycle` | `PredictedCycle?` | 本轮阶段关键日 |
| `_cycleStats` | `CycleStats?` | 周期统计 |
| `_periodStats` | `PeriodStats?` | 经期统计 |
| `_isLoading` | `bool` | 初始 `true` |

### 3.2 生命周期方法

| 方法 | 说明 |
|---|---|
| `Future<void> init()` | `StorageService.init()` → `NotificationService.init()` → `refresh()`；通知权限改为在引导页 / 设置页开启提醒时请求 |
| `Future<void> refresh()` | 重载日志 → `_derivePeriods()` → `_computePredictions()` → `_scheduleNotifications()` → `_updateWidget()` → `notifyListeners()` |
| `Future<void> updateSettings(CycleSettings)` | 保存设置 → 重排通知 → `notifyListeners()`（不重算周期） |

### 3.3 日志读写

| 方法 | 说明 |
|---|---|
| `DailyLog? getLog(DateTime)` | 按“日”比较，忽略时分秒；包含未来日期 |
| `Future<void> saveLog(DailyLog)` | 写库后 `refresh()` |
| `Future<void> deleteLog(DateTime)` | 删库后 `refresh()` |
| `Future<int> importLogs(List<DailyLog>)` | `StorageService.saveLogs()` 一次 `putAll`，只 `refresh()` 一次，返回导入条数 |
| `Future<void> restoreBackup(CycleSettings, List<DailyLog>)` | 批量写日志 → 保存设置 → 统一刷新（恢复前由 UI 生成 `pre_restore` 备份） |
| `Future<void> clearAllData()` | 取消通知 → 清空 Hive → 重置小组件 → 刷新，回到空数据状态 |

### 3.4 分析视图

```dart
List<DailyLog> get _analyticsLogs =>
    _logs.where((l) => !_dayKey(l.date).isAfter(today)).toList();

List<DailyLog> get validLogs => _analyticsLogs;
```

- `today` 截断到零点。
- 未来日期的记录可编辑、可在日历显示，但不参与周期推导、统计、图表、异常检测。

### 3.5 关键派生 getter

| Getter | 逻辑 |
|---|---|
| `CyclePhase get currentPhase` | 无 `_predictedCycle`：今日在经期则 `menstruation`，否则 `unknown`；有预测则 `_predictedCycle.getPhaseForDate(now)` |
| `int get cycleDay` | 无经期返回 `0`；否则 `today - 最近经期首日 + 1`，`clamp(1, 平均周期长度 ?? 28)` |
| `bool get isPeriodOngoing` | 今日日志 `isPeriod` |
| `BmiResult? get currentBmi` | 最新体重 + 设置身高 |
| `List<CycleAnomaly> get anomalies` | 见第 9 节规则 |

### 3.6 经期推导 `_derivePeriods()`

```text
1. 取 _analyticsLogs 中 isPeriod == true 的记录，按日期升序
2. 首条作为 runStart
3. 遍历：若当前日期与上一条间隔 > 1 天，则把 [runStart, prev] 收为一次 Period，并令 runStart = 当前日期
4. 循环结束收尾
```

- “有流量”= `flow != none`，包括点滴、量少、中等、量多。
- 间隔 1 天（即连续两天）仍算同一次经期；间隔 2 天及以上断开。

```mermaid
flowchart TD
    A["取 _analyticsLogs 中 isPeriod 的记录"] --> B["按日期升序"]
    B --> C{"列表为空？"}
    C -->|"是"| Z["_periods = []"]
    C -->|"否"| D["runStart = 第一条日期<br/>prev = 第一条日期"]
    D --> E["遍历下一条 cur"]
    E --> F{"cur 与 prev 间隔大于 1 天？"}
    F -->|"是"| G["收束 Period(runStart, prev)<br/>runStart = cur"]
    F -->|"否"| H["继续"]
    G --> I["prev = cur"]
    H --> I
    I --> J{"还有记录？"}
    J -->|"是"| E
    J -->|"否"| K["收束最后一段 Period(runStart, prev)"]
```

### 3.7 预测计算 `_computePredictions()`

```text
recent = 最近 365 天内的 Period
_prediction   = PeriodPredictor.estimateNextPeriod(recent, now)
_cycleStats   = PeriodPredictor.getCycleStats(recent)
_periodStats  = PeriodPredictor.getPeriodStats(recent)

若 _periods 非空：
    cycleLength    = _prediction?.averageCycleLength ?? settings.defaultCycleLength.clamp(21, 60)
    periodDuration = _prediction?.averagePeriodDuration ?? settings.defaultPeriodLength.clamp(2, 10)
    _predictedCycle = CyclePhasePredictor.predictCycle(
        lastPeriodStartDate: _periods.last.startDate,
        averageCycleLength: cycleLength,
        averagePeriodDuration: periodDuration,
    )
否则 _predictedCycle = null
```

> 关键设计：只记录一轮经期时，`_prediction` 为 `null`，但 `_predictedCycle` 会用设置默认值生成，因此日历能显示未来阶段；首页/分析页仍以 `prediction == null` 提示“记录两次后可预测”。

### 3.8 分析数据方法

| 方法 | 返回 | 说明 |
|---|---|---|
| `cycleLengthTrend()` | `List<(String, int)>` | 相邻经期首日差在 10–130 天内，标签为“下次经期所在月份”，如 `('8月', 28)` |
| `symptomFrequencies()` | `List<(String,int)>` | 每个症状标签出现的**天数**，降序；同一天重复只计 1 |
| `moodFrequencies()` | `List<(String,int)>` | 每个情绪标签出现天数，降序 |
| `moodStackByDay({days})` | `List<(DateTime, List<String>)>` | 最近 N 天（含今天）每天的情绪，按标签排序；无记录返回空列表 |
| `symptomStackByDay({days})` | 同上 | 每天的症状 |
| `painFrequencies()` | `List<(PainLevel,int)>` | 排除 `none`，按天数统计，等级升序 |
| `weightTrend({from})` | `List<(DateTime,double)>` | 按日期升序，仅含有体重的记录，支持起始日期过滤 |

排序策略保证堆叠柱状图每天的颜色段顺序一致，不会因 Map 遍历顺序而跳动。

### 3.9 科普收藏与反馈

| 方法 | 说明 |
|---|---|
| `isFavoriteMyth(String id)` | 读设置中的 `favoriteMythIds` |
| `favoriteMythIds` | 返回副本 |
| `toggleFavoriteMyth(String id)` | 增删收藏并保存，`notifyListeners()` |
| `mythFeedbackFor(String id)` | 返回 1 / -1 / 0 |
| `setMythFeedback(String id, int value)` | `0` 表示移除，其他值写入并保存 |

### 3.10 通知排程 `_scheduleNotifications()`

- 若无 `_prediction` 或无 `_predictedCycle`：`NotificationService.cancelAll()` 后返回。
- 否则依次调用 6 个排程方法，全部依据 `CycleSettings` 的开关：

| 通知 | 时间点 |
|---|---|
| 经期提醒 | 预计经期首日 - `reminderDaysBefore` 天 |
| 易孕期提醒 | 易孕期首日 |
| 经期当天提醒 | 预计经期首日 08:00 |
| 排卵日提醒 | 排卵日 08:00 |
| PMS 关怀 | 黄体期首日 - 2 天 20:00 |
| 每日健康一句 | 每天 09:00（按星期排 7 条，轮流展示文案） |

```mermaid
sequenceDiagram
    autonumber
    participant CS as CycleService
    participant NS as NotificationService
    participant OS as 系统通知调度

    CS->>CS: _scheduleNotifications()
    alt _prediction == null 或 _predictedCycle == null
        CS->>NS: cancelAll()
        NS->>OS: 取消全部已排程通知
    else 有预测
        CS->>NS: schedulePeriodReminder(预计首日 - N 天)
        CS->>NS: scheduleFertilityReminder(易孕期首日)
        CS->>NS: schedulePeriodDayReminder(预计首日 08:00)
        CS->>NS: scheduleOvulationReminder(排卵日 08:00)
        CS->>NS: schedulePmsReminder(黄体期首日 - 2 天 20:00)
        CS->>NS: scheduleDailyTip(每天 09:00)
        loop 每个 scheduleXxx
            NS->>NS: cancel(id)
            alt enabled = true 且时间未过
                NS->>OS: zonedSchedule(...)
            else disabled 或时间已过
                NS->>NS: 不排程
            end
        end
    end
```

### 3.11 小组件更新 `_updateWidget()`

按优先级：

1. **正在经期**：环形进度 = `cycleDay / 平均经期长度`，大字 `X`，小字“经期中”，日期文案“第 X 天”。
2. **有预测且未到期**：环形进度 = `daysUntil / 平均周期长度`，大字 `X`，小字“天后”，日期文案“预计 M月D日”。
3. **兜底**：大字 `—`，小字“天”，文案“记录后显示预测”。

```mermaid
flowchart TD
    A["_updateWidget()"] --> B{"isPeriodOngoing？"}
    B -->|"是"| C["currentValue = cycleDay<br/>maxValue = 平均经期长度<br/>大字 = 第 X 天"]
    B -->|"否"| D{"prediction 非空且 daysUntil 大于 0？"}
    D -->|"是"| E["currentValue = daysUntil<br/>maxValue = 平均周期长度<br/>大字 = X 天后"]
    D -->|"否"| F["占位：— / 天 / 记录后显示预测"]
    C --> G["tip = careFor(currentPhase).highlight"]
    E --> G
    F --> G
    G --> H["WidgetController.update()"]
```

`tip` 取当前阶段 `careFor(phase).highlight`，无阶段时为空字符串。

---

## 4. `PeriodPredictor` 周期统计与预测

文件：[lib/utils/period_predictor.dart](../../lib/utils/period_predictor.dart)

### 4.1 常量与有效性

| 常量 | 值 | 来源 |
|---|---|---|
| `_defaultCycleLength` | 28 | 类内常量 |
| `_minPeriodsLogged` | 2 | 最少经期轮数 |
| `minValidCycleLength` | 10 | `lib/utils/constants.dart` |
| `maxValidCycleLength` | 130 | `lib/utils/constants.dart` |

### 4.2 `estimateNextPeriod(periods, now)`

```text
若 periods.length < 2 → null
按 startDate 升序
validCycleLengths = 相邻首日差，且落在 [10,130]
若为空 → null
averageCycleLength = 平均后四舍五入
periodDurations = 所有 totalDays > 0
averagePeriodDuration = 平均后四舍五入
若任一平均值 <= 0 → null
estimatedStartDate = 最近一次首日 + averageCycleLength
estimatedEndDate   = estimatedStartDate + averagePeriodDuration - 1
daysUntilDue       = estimatedStartDate(截断到日) - today(截断到日)
```

```mermaid
flowchart TD
    A["estimateNextPeriod(periods, now)"] --> B{"periods 至少 2 轮？"}
    B -->|"否"| N1["返回 null"]
    B -->|"是"| C["按 startDate 升序"]
    C --> D["计算相邻首日差<br/>保留 10-130 天"]
    D --> E{"有效周期长度为空？"}
    E -->|"是"| N2["返回 null"]
    E -->|"否"| F["平均周期长度（四舍五入）"]
    F --> G["平均经期长度（四舍五入）"]
    G --> H{"任一平均值小于等于 0？"}
    H -->|"是"| N3["返回 null"]
    H -->|"否"| I["estimatedStart = 最近首日 + 平均周期"]
    I --> J["estimatedEnd = start + 平均经期 - 1"]
    J --> K["daysUntilDue = start - today"]
    K --> L["PeriodPredictionResult"]
```

### 4.3 `getCycleStats(periods)`

- 同样要求 ≥2 轮且存在有效周期长度。
- 返回平均 / 最短 / 最长 / 有效段数 / 有效长度列表。
- 平均值为 0 时回退 28（防御性分支）。

### 4.4 `getPeriodStats(periods)`

- 要求 ≥2 轮。
- 使用所有 `Period.totalDays` 计算平均 / 最短 / 最长 / 次数。
- **不做** 10–130 过滤（该范围是周期长度，不是经期长度）。

### 4.5 边界与误差

- 经期间隔异常（漏记、跨月）会被 10–130 过滤，避免极端值拉偏平均。
- 预测只使用线性平均，不识别趋势、不剔除近期异常，适合作为轻量估算。
- `daysUntilDue` 可为负数，UI 用它显示“经期已延迟 X 天”。

---

## 5. `CyclePhasePredictor` 阶段推算

文件：[lib/utils/cycle_phase_predictor.dart](../../lib/utils/cycle_phase_predictor.dart)

```dart
static const int _lutealPhaseLength = 14;

predictedOvulation = lastPeriodStartDate + (averageCycleLength - 14) 天;
// 优先用真实记录：排卵试纸 → 基础体温 → 回落 predictedOvulation
fertileStart       = ovulationDay - 5 天;
lutealStart        = ovulationDay + 2 天;
follicularStart    = lastPeriodStartDate + averagePeriodDuration 天;
nextPeriodStart    = lastPeriodStartDate + averageCycleLength 天;
```

- **排卵日来源** `OvulationSource`：
  1. `lhTest`：周期内最近一次「强阳」当天；只有「阳性」则按次日估算；
  2. `bbt`：连续 3 天基础体温 ≥ 前 6 天均值 + 0.2℃，取升温前一天；
  3. `predicted`：无有效记录时按「平均周期 - 14 天」反推。
- 检测窗口限定在当前周期 `[最近经期首日, 首日 + 平均周期)`，周期外记录不参与。
- **黄体期固定 14 天**：这是从 Menstrudel 移植的简化模型，仅适用于自然周期。
- 示例：周期 28 天、经期 5 天 → 排卵日 = 首日 + 14 天，易孕期 = 首日 + 9 天起，黄体期 = 首日 + 16 天起，下次经期 = 首日 + 28 天。
- 不处理服用避孕药、多囊、产后等特殊周期。

```mermaid
flowchart LR
    A["最近经期首日<br/>D0"] --> B["经期结束<br/>D0 + 经期长度"]
    A --> C["易孕期开始<br/>排卵日 - 5"]
    C --> D["排卵日<br/>试纸 / 体温 / 预测"]
    D --> E["黄体期开始<br/>排卵日 + 2"]
    E --> F["下次经期<br/>D0 + 周期长度"]
```

> 以 28 天周期、5 天经期为例：预测排卵日 = D0+14，易孕期 = D0+9 起，黄体期 = D0+16 起；有试纸 / 体温记录时以实测信号为准。

---

## 6. `NotificationService` 本地通知

文件：[lib/services/notification_service.dart](../../lib/services/notification_service.dart)

### 6.1 初始化

- `tz_data.initializeTimeZones()`。
- 通过 `flutter_timezone` 读取设备时区；读取失败时回退 `Asia/Shanghai`，再失败退回 UTC。
- Android 使用 `@mipmap/ic_launcher` 作为通知图标。
- iOS 初始化时不主动请求权限（`requestAlertPermission: false` 等）。
- `_initialized` 防止重复初始化。

### 6.2 渠道与 ID

| 常量 | 值 |
|---|---|
| 渠道 ID | `luna_cycle` |
| 渠道名 | 周期提醒 |
| 经期提醒 | `1` |
| 易孕期提醒 | `2` |
| 经期当天 | `3` |
| 排卵日 | `4` |
| PMS | `5` |
| 每日健康一句 | `6`–`12`（周一至周日各一条） |

### 6.3 排程行为

- `_schedule()`：把 `DateTime` 转为 `tz.TZDateTime`；若时间已过则**不排程**；使用 `AndroidScheduleMode.inexactAllowWhileIdle`（非精确、省电）。
- 每个 `scheduleXxx()` 都会先 `cancel(id)`，再根据 `enabled` 决定是否重新排程；因此关闭开关会清除旧通知。
- `scheduleDailyTip()` 先取消 ID 6–12，再按星期 1–7 各排一条 09:00 的 `dayOfWeekAndTime` 通知，文案按星期轮换，避免"每天重复同一条"。
- `requestPermission()` 在 Android 上先检查 `areNotificationsEnabled()`，未授权时调用 `requestNotificationsPermission()`；iOS 调用系统 `requestPermissions`。权限请求由引导页 / 设置页在开启提醒时触发，不在启动时强制弹出。
- `cancelAll()` 取消所有已排程通知。

### 6.4 通知文案

| 通知 | 标题 | 正文 |
|---|---|---|
| 经期提醒 | 经期提醒 | 还有 N 天可能来月经，记得备好卫生用品～ |
| 易孕期 | 易孕期提醒 | 易孕期即将开始，留意身体变化 |
| 经期当天 | 经期开始 | 今天可能是经期第一天，备好卫生用品，对自己温柔点～ |
| 排卵日 | 排卵日 | 今天是排卵日，留意身体变化并做好规划 |
| PMS | PMS 关怀 | 黄体期将至，情绪与胃口可能波动，提前照顾好自己 |
| 每日一句 | 每日健康一句 | 13 条文案按日期轮换（详见 05 文档） |

---

## 7. `ExportService` CSV / JSON 备份

文件：[lib/services/export_service.dart](../../lib/services/export_service.dart)

### 7.1 导出目录

```dart
static const String _dirName = 'Documents/luna/menstrudel';
base = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
dir  = Directory('${base.path}/$_dirName');
```

- 优先使用外部存储（Android 上通常是 `Android/data/<package>/files`），不可用时回退应用文档目录。
- 目录不存在会递归创建。
- 文件名：
  - CSV：`zhixu_yyyyMMdd_HHmmss.csv`
  - JSON：`zhixu_backup_yyyyMMdd_HHmmss.json`
  - 加密备份：`zhixu_backup_enc_yyyyMMdd_HHmmss.zhixu`

### 7.2 `exportCsv(List<DailyLog>)`

表头：

```csv
date,flow,pain,moods,symptoms,weight,note,clots,bbt,sleep,cervicalMucus,lhTest,symptomIntensity
```

- `moods` / `symptoms` 用 `;` 连接；`symptomIntensity` 为 `标签:等级;…`。
- 日期只取 `yyyy-MM-dd`。
- `note` 使用双引号包裹并转义内部双引号；空备注写成 `""`。
- 按日期升序写入，UTF-8。

### 7.3 `importCsv(File)`

- 逐行解析，跳过表头与空行。
- 字段数 < 4 跳过；单行解析异常也跳过，不中断整文件。
- `flow` / `pain` 索引 `clamp(0, 4)`。
- 兼容旧 CSV：字段不足时，`symptoms` / `weight` / `note` 按空值处理。

### 7.4 `exportBackup(logs, settings, {prefix})`

JSON 结构：

```json
{
  "app": "知序",
  "version": 1,
  "schemaVersion": 2,
  "exportedAt": "ISO8601",
  "settings": { ...不含 PIN 凭据的 CycleSettings },
  "logs": [ { ...DailyLog.toJson() } ]
}
```

- PIN 相关字段（`pinConfigured/pinCode/pinSalt/pinHash/pinVersion/pinFailedAttempts/pinLockedUntilEpochMs`）会在导出前剔除，备份文件不包含可验证凭据。

### 7.5 `importBackup(File)`

- 返回 `(CycleSettings, List<DailyLog>)`。
- **先完整校验再返回**：`app`、`schemaVersion`（高于当前版本拒绝）、设置类型、每条日志类型与日期；任何一条失败抛 `FormatException`，调用方不会写入半份数据。
- 兼容旧备份：无 `schemaVersion` 时读取 `version`，缺省视为 `1`。
- 恢复时 `SettingsScreen` 先生成 `pre_restore_*.json`，再调用 `CycleService.restoreBackup()`：先保留本机 PIN 字段，再 `saveLogs()` 一次 `putAll` → 保存设置 → 统一刷新。
- 备份不改变本机 PIN：恢复后仍使用当前设备的 PIN 与安全存储凭据。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant ES as ExportService
    participant SS as StorageService
    participant CS as CycleService

    U->>Set: 打开「本地备份与恢复」
    Set->>ES: listBackups()
    ES-->>Set: 备份文件列表
    U->>Set: 选择备份并确认恢复
    Set->>ES: importBackup(file)
    ES->>ES: 全量校验 schema / 设置 / 每条日志
    alt 校验失败
        ES-->>Set: 抛出 FormatException（不写任何数据）
    else 校验通过
        ES-->>Set: (settings, logs)
        Set->>ES: exportBackup(..., prefix: pre_restore)
        Set->>CS: restoreBackup(settings, logs)
        CS->>SS: saveLogs(logs) 一次 putAll
        CS->>SS: saveSettings(settings)
        CS->>CS: refresh() 仅一次
        CS-->>Set: notifyListeners()
        Set-->>U: 提示恢复条数
    end
```

### 7.6 加密备份（`.zhixu`）

- `exportEncryptedBackup(logs, settings, password)`：
  - 明文备份 payload 用 **AES-256-GCM** 加密，密钥由 `PBKDF2-HMAC-SHA256(password, 随机盐, 10 万次)` 派生；
  - 文件信封：`format / version / kdf / iterations / salt / nonce / cipherText / mac / exportedAt`；
  - 文件内不出现任何明文记录、设置或密码。
- `importEncryptedBackup(file, password)`：
  - 校验格式与版本 → 派生密钥 → GCM 解密（认证失败统一提示「密码错误或文件已损坏」）→ 复用与 `importBackup` 相同的全量校验；
  - 密码 / 文件被篡改时抛 `FormatException`，不写入任何数据。
- 备份文件列表：`listBackups()`（JSON）与 `listEncryptedBackups()`（`.zhixu`）分别列出。

### 7.7 CSV 解析器

`_parseLine()` 是手写状态机，支持：

- 双引号包裹的字段；
- 字段内部逗号；
- `""` 转义为一个双引号。

不处理字段内部的真实换行（写入端也未产生）。

---

## 8. `WebDavService` WebDAV 云同步

文件：[lib/services/webdav_service.dart](../../lib/services/webdav_service.dart)

### 8.1 定位与安全边界

- **仅手动联网**：只有用户在「设置 → WebDAV 云同步」点击「测试连接 / 立即上传 / 从云端恢复」时才发起请求，无后台自动同步。
- 云端固定文件名 `zhixu_sync.zhixu`，上传覆盖旧文件，不产生多版本。
- 上传内容复用 `ExportService.exportEncryptedBackup`：AES-256-GCM + 同步密码，云端始终是密文。
- WebDAV 密码与同步密码只存系统安全存储（`zhixu.webdav.password` / `zhixu.webdav.syncPassword`），不进入 `CycleSettings`、备份、CSV、PDF。
- `CycleSettings` 只保存非敏感字段：`webdavUrl` / `webdavUsername` / `webdavLastSyncEpochMs`。

### 8.2 API

| 方法 | 说明 |
|---|---|
| `Uri resolveFileUrl(String baseUrl)` | 目录地址 + `zhixu_sync.zhixu`，容忍结尾斜杠；非法地址抛 `WebDavException` |
| `testConnection({url, username, password})` | `PROPFIND` + `Depth: 0`，200 / 207 视为成功 |
| `upload({logs, settings})` | 本地加密到临时目录 → `PUT` → 清理临时目录；非 2xx 抛错 |
| `download({settings})` | `GET` → 临时文件 → `importEncryptedBackup` → 清理 |

- 认证：`Authorization: Basic base64(username:password)`；单次请求超时 20 秒。
- 状态码映射：401 认证失败 / 403 权限不足 / 404 目录不存在或云端无文件 / 405・501 非 WebDAV / 507 空间不足。
- 构造参数 `client` 与 `credentials` 可注入，测试使用 `package:http/testing.dart` 的 `MockClient` 与内存凭据存储。

### 8.3 与设置页的协作

- 保存配置：`CycleService.patchSettings()` 写地址 / 用户名；密码写安全存储。
- 上传成功 / 恢复成功后写 `webdavLastSyncEpochMs`，设置页显示「上次同步」时间。
- 恢复前先 `ExportService.exportBackup(..., prefix: 'pre_restore')` 生成本地备份，再 `CycleService.restoreBackup()`。
- 同步密码至少 6 位；忘记后无法解密云端备份（云端文件没有明文恢复入口）。

---

## 9. `ReportService` PDF 周期报告

文件：[lib/services/report_service.dart](../../lib/services/report_service.dart)

### 8.1 字体与主题

- 嵌入 `assets/fonts/NotoSansSC-Regular.ttf`。
- `pw.ThemeData.withFont(base/bold/italic/boldItalic: ttf)`：四个字形全部指向同一 CJK 字体，避免默认 Helvetica 渲染中文崩溃。
- 颜色：玫瑰 `#E15F86`、正文 `#2A2130`、次要 `#8A7F8C`。

### 8.2 `buildPdfBytes()` 内容结构

1. **头部**：标题「知序 周期健康报告」+ 生成日期 + 昵称 + “数据仅存储在本机”说明。
2. **概览**：平均周期、平均经期、当前阶段、预计下次经期。
3. **周期长度趋势**：`cycleLengthTrend()` 表格；无数据时提示。
4. **分布**：常见症状、情绪分布、痛感分布，水平彩色条（最多 8 项），颜色与 App 一致。
5. **体重与 BMI**：最新 / 平均 / BMI；有 `predictedCycle` 时补充排卵日与易孕期。
6. **周期异常提醒**：`anomalies` 列表，严重项用玫瑰色圆点。
7. **免责声明**。

### 8.3 `saveReportToFile()`

- 先 `buildPdfBytes()`。
- 文件名：`Zhixu_周期报告_yyyyMMdd_HHmm.pdf`。
- 路径：`getExternalStorageDirectory() ?? getApplicationDocumentsDirectory()` + `/Documents/luna/menstrudel`。
- 返回绝对路径；由设置页用 `OpenFilex.open(path)` 打开，失败时提示路径。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant RS as ReportService
    participant Bundle as rootBundle
    participant CS as CycleService
    participant SS as StorageService
    participant FS as 文件系统
    participant OF as OpenFilex

    U->>Set: 点击「导出周期报告」
    Set->>RS: saveReportToFile()
    RS->>Bundle: load(NotoSansSC-Regular.ttf)
    RS->>CS: 读取阶段 / 统计 / 趋势 / 异常
    RS->>SS: getSettings()
    RS->>RS: buildPdfBytes() 生成 A4 文档
    RS->>FS: 写入 Documents/luna/menstrudel/*.pdf
    RS-->>Set: 返回绝对路径
    Set->>OF: open(path)
    alt 打开成功
        OF-->>U: 系统 PDF 阅读器
    else 无阅读器 / 插件异常
        Set-->>U: SnackBar 提示文件路径
    end
```

### 8.4 依赖

- 读取 `CycleService.instance` 的派生数据与 `StorageService().getSettings()`。
- 不修改任何状态，纯读。

---

## 10. 周期异常检测规则

`CycleService.anomalies` 的判定（仅在对应统计非空时执行）：

| id | 条件 | 标题 | `serious` |
|---|---|---|---|
| `cycle-short` | `shortestCycleLength < 21` | 周期偏短 | `< 18` |
| `cycle-long` | `longestCycleLength > 35` | 周期偏长 | `> 45` |
| `period-long` | `longestLength > 8` | 经期偏长 | `> 10` |
| `period-short` | `shortestLength < 2` | 经期偏短 | 否 |
| `heavy-{日期}` | 任意一次经期中“量多”天数 ≥ 4 | 出血偏多 | 量多天数 ≥ 6 |

补充：

- “出血偏多”只对**第一轮**满足条件的经期提示一次，避免刷屏。
- 所有条目都带可读的 `detail`，包含数值与就医建议。
- 异常检测是启发式规则，不构成诊断。

```mermaid
flowchart TD
    A["anomalies 计算"] --> B{"_cycleStats 非空？"}
    B -->|"是"| C{"最短周期小于 21 天？"}
    B -->|"否"| E{"_periodStats 非空？"}
    C -->|"是"| C1["周期偏短<br/>serious = 最短小于 18 天"]
    C -->|"否"| D{"最长周期大于 35 天？"}
    D -->|"是"| D1["周期偏长<br/>serious = 最长大于 45 天"]
    D -->|"否"| E
    C1 --> E
    D1 --> E
    E -->|"是"| F{"最长经期大于 8 天？"}
    E -->|"否"| H["遍历每轮经期"]
    F -->|"是"| F1["经期偏长<br/>serious = 最长大于 10 天"]
    F -->|"否"| G{"最短经期小于 2 天？"}
    G -->|"是"| G1["经期偏短"]
    G -->|"否"| H
    F1 --> H
    G1 --> H
    H --> I{"某轮「量多」天数大于等于 4？"}
    I -->|"是"| I1["出血偏多<br/>serious = 量多大于等于 6<br/>只报第一轮"]
    I -->|"否"| J["返回异常列表"]
    I1 --> J
```

---

## 11. `WidgetController` 桌面小组件桥接

文件：[lib/services/widget_controller.dart](../../lib/services/widget_controller.dart)

```dart
await HomeWidget.saveWidgetData<int>('widget_current_value', currentValue);
await HomeWidget.saveWidgetData<int>('widget_max_value', maxValue);
await HomeWidget.saveWidgetData<String>('widget_large_text', largeText);
await HomeWidget.saveWidgetData<String>('widget_small_text', smallText);
await HomeWidget.saveWidgetData<String>('prediction_date', predictionDate);
await HomeWidget.saveWidgetData<String>('widget_tip', tip ?? '');
await HomeWidget.updateWidget(androidName: 'HomeScreenWidgetProvider');
```

| 参数 | 含义 |
|---|---|
| `currentValue` | 当前值（经期天数或倒计时天数） |
| `maxValue` | 环形最大值（经期长度或周期长度） |
| `largeText` | 环内大字 |
| `smallText` | 环内小字 |
| `predictionDate` | 环下方日期/状态文案 |
| `tip` | 阶段关怀一句话 |

- 异常会被捕获并 `debugPrint`，不向 UI 抛错。
- `reset()`：清空全部数据时写入占位（`—` / `天` / “记录后显示预测”）并刷新。
- iOS 名称同样传 `HomeScreenWidgetProvider`，但当前未实现 iOS 小组件。

```mermaid
sequenceDiagram
    autonumber
    participant CS as CycleService
    participant WC as WidgetController
    participant HW as home_widget
    participant SP as SharedPreferences
    participant P as HomeScreenWidgetProvider
    participant RV as RemoteViews

    CS->>WC: update(current, max, large, small, date, tip)
    loop 6 个字段
        WC->>HW: saveWidgetData(key, value)
        HW->>SP: 写入
    end
    WC->>HW: updateWidget(androidName)
    HW->>P: onUpdate(...)
    P->>SP: 读取 widget_* / prediction_date / widget_tip
    P->>RV: setTextViewText / setProgressBar / setVisibility
    P->>RV: setOnClickPendingIntent(widget_root)
    P->>P: appWidgetManager.updateAppWidget(widgetId, views)
```

---

## 12. `AuthService` PIN 认证

文件：[lib/services/auth_service.dart](../../lib/services/auth_service.dart)

凭据存储由 [pin_credential_store.dart](../../lib/services/pin_credential_store.dart) 负责：

| 类型 | 说明 |
|---|---|
| `PinCredential` | `salt` / `hash` / `version` 三元组 |
| `PinCredentialStore` | 抽象接口：`read / write / delete`，便于测试替换 |
| `SecurePinCredentialStore` | `FlutterSecureStorage` 实现，Android 使用 `EncryptedSharedPreferences`，iOS 使用 Keychain |
| `PinAttemptState` | `failedAttempts` / `lockedUntilEpochMs` |
| `PinAttemptStore` | 抽象接口：`read / write / reset` |
| `SecurePinAttemptStore` | 安全存储实现，Hive 尚未打开时也能读写退避状态 |

| 成员 | 行为 |
|---|---|
| `Future<void> reconcile()` | 启动时对齐：安全存储有凭据 → `pinConfigured=true` 并清理 Hive 旧凭据；Hive 有旧 hash → 迁移到安全存储；孤立凭据且本机未配置（如 iOS 重装 Keychain 残留）→ 删除；已配置 PIN 但数据仍为设备包装 → 写入 `markPinPending()` |
| `Future<bool> validatePin(String input)` | 未设置 PIN 返回 `true`；锁定期间直接 `false`；从安全存储读取凭据做 PBKDF2 + 常量时间比较；失败累加，成功清零；旧版 Hive / 明文凭据成功后迁移；成功后若 DEK 仍是设备包装则用本次 PIN 重新包装 |
| `Future<void> refreshAttempts()` | 从安全存储刷新失败次数与锁定截止时间 |
| `Future<void> registerFailure()` / `resetAttempts()` | 写入 / 清空失败退避状态 |
| `int get failedAttempts` | 最近一次读取/写入的连续失败次数 |
| `Duration get lockoutRemaining` | 距离解锁剩余时间；未锁定为 `Duration.zero` |
| `bool get isLockedOut` | `lockoutRemaining > 0` |
| `bool get hasPin` | `pinConfigured` 或旧版 `pinHash` / `pinCode` |
| `Future<void> setPin(String pin)` | 生成 16 字节随机盐，PBKDF2-HMAC-SHA256（10 万次）派生 32 字节哈希写入安全存储；再用 PIN 派生 KEK 重新包装 DEK；Hive 只写 `pinConfigured=true` |
| `Future<void> disableLock()` | 先把 DEK 改回设备 KEK 包装，再删除安全存储凭据；`pinConfigured=false` |
| `Future<void> clearCredentials()` | 删除安全存储凭据与失败状态（清空全部数据时调用） |

- **仅数字密码**，不涉及生物识别。
- 哈希在隔离区计算（`lib/utils/pin_hasher.dart`），避免 10 万次 HMAC 阻塞 UI；比较使用常量时间。
- **失败退避**（`lib/utils/pin_lockout.dart`）：少于 5 次不锁定；5–9 次 30 秒；10–14 次 2 分钟；15–19 次 5 分钟；20 次及以上 15 分钟。锁定期间不执行哈希。
- **设置 / 修改 / 关闭**：设置页修改或关闭 PIN 前必须先验证当前 PIN；新 PIN 需二次确认；成功/失败均有提示。
- **后台重新锁定**：`AppLockGate` 监听生命周期，App 离开超过 30 秒且已设置 PIN 时，在 `MaterialApp.builder` 顶层叠加 `LockScreen`；解锁后移除遮罩、保留原导航栈。启动锁屏（`LockScreen.isVisible`）不会重复叠加。
- **备份**：`exportBackup` 会剔除 `pinConfigured`、`pinCode`、`pinSalt`、`pinHash`、`pinVersion` 与失败计数；恢复时保留本机 PIN 状态，不随备份覆盖。

### 11.1 `HiveKeyStore` 密钥包装

文件：[lib/services/hive_key_store.dart](../../lib/services/hive_key_store.dart)

Hive 数据始终由随机 256 位 DEK 加密；DEK 不直接落盘，而是被 KEK 包装后存进系统安全存储：

| 场景 | KEK | 启动行为 |
|---|---|---|
| 已设置 PIN | `PBKDF2(PIN, hiveKeySalt, 10 万次)` | 必须先在启动页输入 PIN，解包 DEK 后才能打开 Hive |
| 未设置 / 关闭 PIN | 安全存储中的随机设备 KEK | 直接 `unlockWithDevice()` 打开 Hive |
| 旧版原始密钥 | 升级前 `zhixu.hive.key` 本身就是 DEK | 按是否存在 PIN 凭据迁移为 PIN / 设备包装 |

包装配置以 JSON 保存在 `zhixu.hive.vault`：

```json
{
  "version": 1,
  "mode": "pin",
  "iterations": 100000,
  "salt": "<base64 hiveKeySalt>",
  "nonce": "<base64>",
  "cipherText": "<base64 AES-GCM 密文>",
  "mac": "<base64 GCM tag>"
}
```

| 成员 | 行为 |
|---|---|
| `resolveUnlockMode()` | 返回 `pin` / `device`；旧版原始密钥 + PIN 凭据也返回 `pin` |
| `unlockWithDevice()` | 解包设备模式 DEK；首次生成随机 DEK；旧版原始密钥迁移为设备包装 |
| `unlockWithPin(String pin)` | PIN 模式：派生 KEK 解包，GCM 校验失败 → `WrongPinException`；旧版原始密钥 + PIN 凭据：先校验哈希再迁移 |
| `wrapWithPin(String pin)` | 用新 PIN 派生 KEK 重新包装当前 DEK（不需要重新加密日志） |
| `wrapWithDevice()` | 改回设备 KEK 包装（关闭 PIN / 清空数据） |
| `markPinPending()` | 旧版本升级标记：数据仍为设备包装但已配置 PIN，下次启动要求 PIN 并迁移 |
| `dataKey` / `isUnlocked` | 当前内存中的 DEK |

- **修改 PIN 只重包装 DEK**：`dailyLogsEnc` / `settingsEnc` 中的密文不变，避免全量重加密。
- **失败退避在安全存储**：启动解锁发生在 Hive 打开之前，因此 `PinAttemptStore` 不能依赖 Hive。
- **错误 PIN 判定**：PIN 模式下由 AES-GCM 认证标签校验，无需先读取 Hive 中的任何状态。

```mermaid
sequenceDiagram
    autonumber
    participant M as main()
    participant KS as HiveKeyStore
    participant L as LockScreen(bootstrap)
    participant CS as CycleService
    participant H as Hive

    M->>KS: resolveUnlockMode()
    alt pin
        M->>L: 显示启动解锁页
        L->>KS: unlockWithPin(pin)
        alt GCM 校验失败
            KS-->>L: WrongPinException
            L->>L: 记录失败 / 退避
        else 成功
            KS-->>L: DEK
            L->>CS: init()
            CS->>H: openBox(dailyLogsEnc / settingsEnc)
            L->>M: runApp(ZhixuApp(startupUnlocked: true))
        end
    else device
        M->>KS: unlockWithDevice()
        KS-->>M: DEK
        M->>CS: init()
        CS->>H: openBox(...)
        M->>M: runApp(ZhixuApp())
    end
```

---

## 13. 算法调用关系

```mermaid
graph LR
    Logs["DailyLog 列表"] --> DP["_derivePeriods"]
    DP --> Periods["Period 列表"]
    Periods --> PP["PeriodPredictor"]
    PP --> Pred["PeriodPredictionResult"]
    PP --> CS["CycleStats"]
    PP --> PS["PeriodStats"]
    Periods --> CPP["CyclePhasePredictor"]
    Pred --> CPP
    CPP --> PC["PredictedCycle"]
    PC --> Phase["currentPhase / getPhaseForDate"]
    PC --> Notify["NotificationService 排程"]
    PC --> Widget["WidgetController"]
    Logs --> Stats["症状/情绪/痛感/体重统计"]
    Stats --> Insights["InsightsScreen / PDF"]
    Phase --> Care["CareScreen / 小组件 tip"]
```

- 任何“写”操作最终都会触发 `CycleService.refresh()`，因此算法、通知、小组件始终与最新日志保持一致。
- 纯读操作（切 Tab、改筛选）不会重算，只读取现有派生数据。

---

## 14. AI 智能分析与顾问

### 14.1 `AIService` 路由与降级

文件：[lib/services/ai_service.dart](../../lib/services/ai_service.dart)

- 本地优先：`aiCloudEnabled=false` 或 Key 缺失时 `ask()` 直接走 `LocalInsight`，零网络请求。
- 云端需二次确认：`confirmed:false` 只返回脱敏预览；`confirmed:true` 才请求 LLM，失败 / 超时 / Key 失效统一降级本地并附 `degradedReason`。
- `remember:false` 的一次性请求（智能分析）不写入内存会话。
- 发送体只由 `AiPayloadBuilder.build()` 产出：周期聚合值、阶段 key、内置标签频次、BMI 区间与问题文本；自定义标签、日期、备注、精确体重与任何凭据均被过滤。
- 云端深度分析要求模型只返回 JSON；`CloudAnalysis.tryParse()`（[lib/utils/ai_cloud_analysis.dart](../../lib/utils/ai_cloud_analysis.dart)）宽松解析为摘要 / 分区结论 / 建议 / 关注点，容忍 Markdown 代码围栏与前后说明文字，失败时页面回退展示原始文本。

### 14.2 `AiAnalysisEngine` 本地智能分析

文件：[lib/utils/ai_analysis_engine.dart](../../lib/utils/ai_analysis_engine.dart)

输入 `AiAnalysisInput` 全部为聚合值，输出 `AiAnalysisReport`（摘要 + 若干 `AiAnalysisSection` + 等级 + 免责声明）：

| 区块 | 规则 |
|---|---|
| 周期规律 | 周期数 ≥ 2 时按最长-最短差值分级：≤7 平稳、8–14 留意、>14 提醒；附平均周期与预测天数 |
| 周期趋势 | 至少 4 个已结束周期时，比较近期一半与更早一半的平均周期；相差 ≥3 天升为留意 |
| 症状与阶段 | 取 `symptomDays` 最多的阶段与前两位症状，明确“共现趋势，不代表因果” |
| 情绪与痛感 | 最高频情绪 + 中重度痛感天数；≥3 天升为留意；同时统计痛感与低落/焦虑/易怒的同现天数与占比 |
| 睡眠与症状 | 比较有症状日与无症状日的平均睡眠；有症状日明显更少（>0.5h）时提示优先保证睡眠 |
| 生活方式 | 平均睡眠 <6.5h 升为留意；基础体温仅作趋势观察，不做诊断 |
| 健康提醒 | 复用 `CycleService.anomalies`（已含免责声明），严重项升为提醒 |

- 数据不足（无周期且无症状/情绪）时只返回空态，不编造数字。
- 所有文案走 `tr()`，等级色与图标仅由 UI 决定；结果只存在内存，不落盘。
- 页面入口：分析页卡片流顶部、AI 顾问页右上角。

### 14.3 `AiAnalysisReportService` 分析报告导出

文件：[lib/services/ai_analysis_report_service.dart](../../lib/services/ai_analysis_report_service.dart)

- `buildPdfBytes(report, cloudText?)`：A4 PDF，包含摘要、各结论区块（等级色圆点 + 标签）、可选的云端深度分析、免责声明；与周期报告共用嵌入字体。
- 页面把结构化云端结果转成纯文本（`CloudAnalysis.toPlainText()`）再写入 PDF；解析失败时写入原始文本。
- 不含逐日日期 / 备注 / 精确体重 / 自定义标签原文 / 任何凭据；日期使用手写格式化，不依赖后台 intl locale 数据。
- `saveToFile()` 写入 `<外部存储或文档目录>/Documents/luna/menstrudel/Zhixu_AI分析报告_*.pdf`；`share()` 复用 `Printing.sharePdf`。
- 页面先落盘再分享：分享失败时仍能把已保存路径提示给用户。

### 14.4 多轮追问

- 分析页「继续追问」复用 `AIService.ask()`：云端每次仍走「脱敏预览 → 二次确认 → 发送」，失败降级本地；`remember:false` 不写入 AI 顾问会话。
- 未开启联网时直接 `answerLocally()`，零网络请求。
- 追问记录只存在当前页面内存，退出即清空。
