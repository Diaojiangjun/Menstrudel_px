# 02 · 数据模型

源文件：[lib/models/cycle_models.dart](../../lib/models/cycle_models.dart)

该文件同时容纳枚举、核心实体、预测结果、统计结果、用户设置与 BMI 计算，是 UI、服务和算法共享的“领域语言”。

---

## 1. 模型一览

| 类型 | 种类 | 作用 | 是否持久化 |
|---|---|---|---|
| `FlowRate` | enum | 流量强度 | 以 `int` 索引存入 `DailyLog.flow` |
| `PainLevel` | enum | 痛感等级 | 以 `int` 索引存入 `DailyLog.painLevel` |
| `Mood` | enum | 内置情绪标签 | 以标签文本存入 `DailyLog.moods` |
| `Symptom` | enum | 内置症状标签 | 以标签文本存入 `DailyLog.symptoms` |
| `CervicalMucus` | enum | 宫颈粘液性状（备孕） | 以 `int` 索引存入 `DailyLog.cervicalMucus` |
| `LhTest` | enum | 排卵试纸结果（备孕） | 以 `int` 索引存入 `DailyLog.lhTest` |
| `AppMode` | enum | 使用模式（普通/备孕/避孕） | 以字符串键存入 `CycleSettings.appMode` |
| `Medication` | class | 服药提醒计划 | 以 JSON 数组存入 `CycleSettings.medications` |
| `CyclePhase` | enum | 周期阶段 | 不持久化（派生） |
| `Period` | class | 一次完整经期 | 不持久化（派生） |
| `DailyLog` | class | 一天的记录 | SQLCipher 加密 SQLite `zhixu_secure.db` 的 `daily_logs` 表，JSON 字符串 |
| `PeriodPredictionResult` | class | 下次经期预测 | 不持久化 |
| `PredictedCycle` | class | 本轮各阶段关键日 | 不持久化 |
| `CycleStats` | class | 周期长度统计 | 不持久化 |
| `PeriodStats` | class | 经期长度统计 | 不持久化 |
| `CycleSettings` | class | 用户设置 | SQLCipher 加密 SQLite `zhixu_secure.db` 的 `app_settings` 表，JSON 字符串 |
| `BmiResult` | class | BMI 值 / 分类 / 颜色 | 不持久化 |
| `CycleAnomaly` | class | 异常提醒条目 | 不持久化 |

---

## 2. 枚举

### 2.1 `FlowRate` 流量强度

| 值 | label | `intValue` | color |
|---|---|---|---|
| `none` | 无 | 0 | `#9DB4E8` |
| `spotting` | 点滴 | 1 | `#FBD3E0` |
| `light` | 量少 | 2 | `#F3A6BC` |
| `medium` | 中等 | 3 | `#E15F86` |
| `heavy` | 量多 | 4 | `#B23A63` |

- `static List<FlowRate> get periodFlows`：排除 `none` 后的真实经期档位，供记录页分段器使用。
- `DailyLog.isPeriod` 的判定是 `flow != FlowRate.none`。

### 2.2 `PainLevel` 痛感等级

| 值 | label | icon | color |
|---|---|---|---|
| `none` | 无痛 | `sentiment_very_satisfied_outlined` | `#9DB4E8` |
| `mild` | 轻微 | `sentiment_satisfied_outlined` | `#7FC8B0` |
| `moderate` | 中度 | `sentiment_neutral_outlined` | `#F5B360` |
| `severe` | 严重 | `sentiment_dissatisfied_outlined` | `#E15F86` |
| `unbearable` | 剧烈 | `sentiment_very_dissatisfied_outlined` | `#B896DE` |

### 2.3 `Mood` 情绪

`calm` 平静、`happy` 开心、`sad` 低落、`anxious` 焦虑、`irritable` 易怒、`tired` 疲惫、`sensitive` 敏感、`energetic` 精力充沛。每个值带 `label` 与 `color`。

### 2.4 `Symptom` 症状

`breastTenderness` 乳房胀痛、`headache` 头痛、`acne` 痘痘、`bloating` 腹胀、`fatigue` 乏力、`insomnia` 失眠、`cravings` 食欲增加、`backache` 腰酸、`dizziness` 头晕、`nausea` 恶心、`abdominalPain` 腹痛、`jointPain` 关节痛、`diarrhea` 腹泻、`constipation` 便秘、`hotFlash` 潮热、`palpitations` 心悸、`edema` 水肿。每个值带 `label` 与 `color`。

> 新增症状一律**追加在枚举末尾**：旧记录可能用下标存储，插入中间会导致历史数据错位。

### 2.5 `CyclePhase` 周期阶段

| 值 | label | color | 说明 |
|---|---|---|---|
| `menstruation` | 经期 | `#E15F86` | 月经持续期 |
| `follicular` | 卵泡期 | `#9DB4E8` | 经期结束到易孕期开始 |
| `fertileWindow` | 易孕期 | `#F5B360` | 排卵前 5 天至排卵后 2 天 |
| `ovulation` | 排卵日 | `#F5B360` | 排卵当天 |
| `luteal` | 黄体期 | `#B896DE` | 排卵后到下次经期前 |
| `late` | 经期延迟 | `#F08A5D` | 超过预测下次经期首日 |
| `unknown` | 未知 | `#B3A9B5` | 无预测或早于本轮经期 |

---

## 3. 标签的存储与兼容

### 3.1 自定义标签

`CycleSettings.customMoods` / `customSymptoms` 保存用户自定义文本；`DailyLog.moods` / `symptoms` 直接保存**标签文本**（内置与自定义统一）。

### 3.2 确定性配色

```dart
const List<int> _tagPalette = [ ... 10 种颜色 ... ];
Color _deriveTagColor(String key) {
  var hash = 0;
  for (final r in key.runes) hash = (hash * 31 + r) & 0x7fffffff;
  return Color(_tagPalette[hash % _tagPalette.length]);
}
```

- `resolveMood(String key)` / `resolveSymptom(String key)`：命中内置枚举时返回内置颜色，否则用文本哈希得到稳定颜色。
- 同一文本在任何页面、任何时间都映射同一颜色，保证图表堆叠段颜色不跳动。

### 3.3 旧数据兼容

`_parseTagList(raw, enumLen, labelOf)` 同时接受：

- `int`：旧版存储的枚举索引，转换为对应 label；
- `String`：新版存储的标签文本；
- 非法索引或空字符串会被忽略。

`DailyLog.fromJson` 用 `.clamp(0, 4)` 防御越界的流量 / 痛感索引。

```mermaid
flowchart TD
    A["读取 JSON 中的 moods / symptoms"] --> B{"元素类型"}
    B -->|"int 且索引在 0 到枚举长度-1 之间"| C["转换为对应 label"]
    B -->|"String 且非空"| D["直接作为标签文本"]
    B -->|"其他 / 越界 / 空串"| E["忽略"]
    C --> F["写入 Set 集合"]
    D --> F
    E --> F
```

---

## 4. `DailyLog` 每日记录

```dart
class DailyLog {
  final DateTime date;
  final FlowRate flow;          // 默认 FlowRate.none
  final PainLevel painLevel;    // 默认 PainLevel.none
  final Set<String> moods;      // 默认 {}
  final Set<String> symptoms;   // 默认 {}
  final Map<String, int> symptomIntensity; // 症状→1 轻/2 中/3 重，缺省按 1
  final double? weight;         // 可选，kg
  final String? note;           // 可选备注
  final bool clots;             // 默认 false，是否有血块
  final double? bbt;            // 可选，基础体温 ℃
  final double? sleepHours;     // 可选，睡眠时长（小时）
  final CervicalMucus? cervicalMucus; // 可选，宫颈粘液
  final LhTest? lhTest;         // 可选，排卵试纸
  final DateTime createdAt;     // 默认 DateTime.now()
}
```

| 成员 | 说明 |
|---|---|
| `bool get isPeriod` | `flow != FlowRate.none` |
| `toJson()` | `date/createdAt` 为 ISO8601；`flow/painLevel/cervicalMucus/lhTest` 为索引；`moods/symptoms` 为字符串数组；`symptomIntensity` 为 `标签→强度`；`clots/bbt/sleepHours` 直接写入 |
| `intensityOf(label)` | 返回 1–3；未记录强度时按「轻」处理 |
| `fromJson()` | 兼容旧索引与标签文本；缺失的新字段回落 `false` / `null`，旧备份可直接恢复 |

**持久化键**：`StorageService` 以 `date.toIso8601String().split('T').first`（即 `yyyy-MM-dd`）作为 SQLCipher 表 `daily_logs` 的主键，因此**同一天只有一条记录**，重复保存会覆盖。

```mermaid
sequenceDiagram
    autonumber
    participant UI as LogScreen
    participant CS as CycleService
    participant SS as StorageService
    participant Hive as Hive Box dailyLogsEnc

    UI->>UI: 收集 flow / pain / moods / symptoms / weight / note
    UI->>CS: saveLog(DailyLog)
    CS->>SS: saveLog(log)
    SS->>Hive: put('yyyy-MM-dd', jsonEncode(log.toJson()))
    CS->>CS: refresh()
    CS->>SS: getAllLogs()
    SS->>Hive: values
    Hive-->>SS: JSON 字符串列表
    SS-->>CS: DailyLog 列表（逐条 fromJson）
    CS-->>UI: notifyListeners()
```

---

## 5. `Period` 一次经期

```dart
class Period {
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  factory Period.fromDays(DateTime start, DateTime end);
}
```

- 由 `CycleService._derivePeriods()` 从连续的“有流量”日志推导。
- `Period.fromDays` 会把时间截断到日期零点，`totalDays = end - start + 1`。
- 两次有流量日期间隔 `> 1` 天时，视为新的经期。

---

## 6. `PeriodPredictionResult` 下次经期预测

| 字段 | 含义 |
|---|---|
| `estimatedStartDate` | 预测下次经期首日 |
| `estimatedEndDate` | 预测下次经期末日（首日 + 平均经期长度 - 1） |
| `daysUntilDue` | 距今天数（可能为负，表示已延迟） |
| `averageCycleLength` | 有效周期长度平均值（四舍五入） |
| `averagePeriodDuration` | 经期持续天数平均值（四舍五入） |

由 `PeriodPredictor.estimateNextPeriod()` 生成；**至少需要 2 轮经期**，否则为 `null`。

---

## 7. `PredictedCycle` 本轮周期关键日

| 字段 | 含义 |
|---|---|
| `menstruationStart` | 最近一次经期首日 |
| `follicularStart` | 经期结束日（首日 + 平均经期长度） |
| `fertileWindowStart` | 排卵日 - 5 天 |
| `ovulationDay` | 排卵日 |
| `lutealStart` | 排卵日 + 2 天 |
| `nextPeriodStart` | 下次经期首日（最近经期首日 + 平均周期长度） |
| `ovulationSource` | 排卵日来源：`predicted` / `lhTest` / `bbt`，默认 `predicted` |

> 排卵日优先来自排卵试纸或基础体温记录，详见 `CyclePhasePredictor`；`isOvulationObserved` 表示是否来自真实记录。

### 7.1 `getPhaseForDate(DateTime date)`

按日期顺序判断：

1. `d < menstruationStart` → `unknown`
2. `d < follicularStart` → `menstruation`
3. `d < fertileWindowStart` → `follicular`
4. `d < ovulationDay` → `fertileWindow`
5. `d == ovulationDay` → `ovulation`
6. `d < lutealStart` → `fertileWindow`（排卵后 2 天仍算易孕）
7. `d < nextPeriodStart` → `luteal`
8. 其余 → `late`（经期延迟）

```mermaid
flowchart TD
    A["输入日期 d（截断到零点）"] --> B{"d 早于 menstruationStart？"}
    B -->|"是"| U["unknown"]
    B -->|"否"| C{"d 早于 follicularStart？"}
    C -->|"是"| M["menstruation"]
    C -->|"否"| D{"d 早于 fertileWindowStart？"}
    D -->|"是"| F["follicular"]
    D -->|"否"| E{"d 早于 ovulationDay？"}
    E -->|"是"| FW["fertileWindow"]
    E -->|"否"| G{"d 等于 ovulationDay？"}
    G -->|"是"| O["ovulation"]
    G -->|"否"| H{"d 早于 lutealStart？"}
    H -->|"是"| FW2["fertileWindow（排卵后 2 天）"]
    H -->|"否"| I{"d 早于 nextPeriodStart？"}
    I -->|"是"| L["luteal"]
    I -->|"否"| LT["late"]
```

### 7.2 `getDaysLeft(DateTime date, CyclePhase phase)`

返回距离当前阶段结束还有几天；`unknown/late` 等未覆盖阶段返回 `0`。

### 7.3 受孕概率与分级

`getPregnancyChance(date)` 只在 `fertileWindow` / `ovulation` 中按“距排卵日天数”返回概率：

| 距排卵日 | 概率 |
|---|---|
| 5 天 | 0.10 |
| 4 天 | 0.15 |
| 3 天 | 0.20 |
| 2 天 | 0.25 |
| 1 天 | 0.30 |
| 0 天 | 0.33 |
| -1 天 | 0.10 |
| 其他 | 0.05 |

`fertilityLevel(date)` 把概率映射为「高（≥0.25）/ 中（≥0.10）/ 低」。当前 UI 未直接展示百分比，只用于分级提示场景。

---

## 8. 统计模型

### 8.1 `CycleStats`

| 字段 | 含义 |
|---|---|
| `averageCycleLength` | 平均周期长度 |
| `shortestCycleLength` | 最短周期 |
| `longestCycleLength` | 最长周期 |
| `numberOfCycles` | 有效周期段数 |
| `cycleLengths` | 有效周期长度列表 |

由 `PeriodPredictor.getCycleStats()` 生成，**至少 2 轮经期**且存在有效周期长度（10–130 天）。

### 8.2 `PeriodStats`

| 字段 | 含义 |
|---|---|
| `averageLength` | 平均经期长度 |
| `shortestLength` | 最短经期 |
| `longestLength` | 最长经期 |
| `numberOfPeriods` | 经期次数 |

由 `PeriodPredictor.getPeriodStats()` 生成，**至少 2 轮经期**；直接使用 `Period.totalDays`，不做 10–130 过滤。

---

## 9. `CycleSettings` 用户设置

### 9.1 字段与默认值

| 字段 | 类型 | 默认值 | 用途 |
|---|---|---|---|
| `defaultCycleLength` | `int` | `28` | 平均周期长度（引导页 / 设置页 / 预测回退） |
| `defaultPeriodLength` | `int` | `5` | 平均经期长度 |
| `usePinLock` | `bool` | `true` | 兼容字段，当前路由不使用 |
| `biometricLockEnabled` | `bool` | `false` | 是否允许用系统生物识别快速解锁（需先设置 PIN；DEK 副本在安全存储） |
| `pinConfigured` | `bool` | `false` | 本机是否已设置 PIN；凭据本身在系统安全存储 |
| `pinCode` | `String?` | `null` | **旧版**明文 PIN，仅用于迁移；新设置 PIN 后清空 |
| `pinSalt` | `String?` | `null` | 旧版 Hive 盐，仅迁移期间存在；正常为 `null` |
| `pinHash` | `String?` | `null` | 旧版 Hive 哈希，仅迁移期间存在；正常为 `null` |
| `pinVersion` | `int?` | `null` | 旧版哈希版本，仅迁移期间存在 |
| `pinFailedAttempts` | `int` | `0` | **旧版**连续失败次数；新版本已迁移到安全存储 |
| `pinLockedUntilEpochMs` | `int?` | `null` | **旧版**锁定截止时间；新版本已迁移到安全存储 |
| `reminderEnabled` | `bool` | `true` | 经期前提醒 |
| `reminderDaysBefore` | `int` | `3` | 提前天数（1–7） |
| `fertilityReminderEnabled` | `bool` | `true` | 易孕期提醒 |
| `periodDayReminderEnabled` | `bool` | `true` | 经期当天提醒 |
| `ovulationReminderEnabled` | `bool` | `false` | 排卵日提醒 |
| `pmsReminderEnabled` | `bool` | `false` | PMS 关怀 |
| `dailyTipReminderEnabled` | `bool` | `false` | 每日健康一句 |
| `logReminderEnabled` | `bool` | `false` | 每日记录提醒（当天未记录时提醒） |
| `logReminderHour` / `logReminderMinute` | `int` | `21` / `0` | 记录提醒时间 |
| `quietHoursEnabled` | `bool` | `true` | 是否启用静默时段 |
| `quietStartHour` / `quietEndHour` | `int` | `22` / `8` | 静默时段（支持跨零点），落在其中的提醒顺延到结束时刻 |
| `dismissedAnomalyIds` | `List<String>` | `[]` | 用户「不再提示」的异常 id |
| `onboardingDone` | `bool` | `false` | 是否完成首次引导 |
| `username` | `String?` | `null` | 昵称（首页问候） |
| `heightCm` | `double?` | `null` | 身高（BMI） |
| `lastFlowRate` | `FlowRate?` | `null` | 上次流量（历史字段，已不再作为新记录默认值） |
| `lastPainLevel` | `PainLevel?` | `null` | 上次痛感（历史字段，已不再作为新记录默认值） |
| `favoriteMythIds` | `List<String>` | `[]` | 收藏的科普 id |
| `customMoods` | `List<String>` | `[]` | 自定义情绪标签 |
| `customSymptoms` | `List<String>` | `[]` | 自定义症状标签 |
| `privacyAccepted` | `bool` | `false` | 是否已确认隐私弹窗 |
| `mythFeedback` | `Map<String,int>` | `{}` | 科普反馈：1 有用 / -1 没用 / 0 未反馈 |
| `appMode` | `String` | `'normal'` | 使用模式：`normal` / `tryingToConceive` / `avoidingPregnancy`；未知值回落 `normal` |
| `medications` | `List<Medication>` | `[]` | 服药提醒计划（名称/剂量/时间/开关），最多排 10 条本地通知 |
| `webdavUrl` | `String` | `''` | WebDAV 目录地址（不含文件名） |
| `webdavUsername` | `String` | `''` | WebDAV 用户名 |
| `webdavLastSyncEpochMs` | `int?` | `null` | 上次成功上传 / 恢复时间（epoch 毫秒） |
| `language` | `String` | `'zh'` | 界面语言：`system` / `zh` / `zh_TW` / `en`；未知值按跟随系统处理 |

### 9.2 序列化

- `toJson()`：枚举存 `index`，`mythFeedback` 直接存 `Map`；Hive 只写 `pinConfigured` 标记，不写可验证凭据。
- `fromJson()`：所有字段都有默认值；`lastFlowRate` / `lastPainLevel` 为 `null` 时不解析；列表字段用 `?? []` 防御。
- 设置整体以单个 key `settings` 存入 AES 加密的 `settingsEnc` Box。
- `bool get hasPin`：`pinConfigured`、旧版 `pinHash` 或更早的 `pinCode` 任一成立即视为已设置 PIN。
- PIN 的 salt / hash / version 与失败退避状态实际保存在 `FlutterSecureStorage`（Android Keystore / iOS Keychain），不进入 Hive。
- Hive 数据密钥（DEK）同样不进入 Hive：由 PIN 派生 KEK 或设备 KEK 包装后保存在安全存储。
- WebDAV 密码与同步密码**不在** `CycleSettings` 中，只存 `FlutterSecureStorage`（`zhixu.webdav.*`）；`toJson()` 不包含任何密码字段。

---

## 10. `BmiResult`

```dart
class BmiResult {
  final double value;
  final String category;
  final Color color;
  static BmiResult? from(double? weightKg, double? heightCm);
}
```

- 缺少体重或身高（或身高 ≤ 0）返回 `null`。
- 采用中国成人标准：

| BMI | 分类 | 颜色 |
|---|---|---|
| < 18.5 | 偏瘦 | `#9DB4E8` |
| 18.5 – 23.9 | 正常 | `#7FB79A` |
| 24 – 27.9 | 超重 | `#F5B360` |
| ≥ 28 | 肥胖 | `#E15F86` |

- `CycleService.currentBmi` 使用“最新一条体重 + 设置中的身高”计算。

```mermaid
flowchart TD
    A["weightKg / heightCm"] --> B{"任一为空 或身高小于等于 0？"}
    B -->|"是"| N["返回 null"]
    B -->|"否"| C["BMI = weight / (height/100)^2"]
    C --> D{"BMI 小于 18.5？"}
    D -->|"是"| R1["偏瘦"]
    D -->|"否"| E{"BMI 小于 24？"}
    E -->|"是"| R2["正常"]
    E -->|"否"| F{"BMI 小于 28？"}
    F -->|"是"| R3["超重"]
    F -->|"否"| R4["肥胖"]
```

---

## 11. `CycleAnomaly`

| 字段 | 含义 |
|---|---|
| `id` | 唯一标识（用于列表 key / 去重） |
| `title` | 标题，如“周期偏短” |
| `detail` | 详细说明（含数值与建议） |
| `serious` | 是否严重（UI 用不同图标 / 颜色） |

由 `CycleService.anomalies` 生成，规则见 [03-services-and-algorithms.md](03-services-and-algorithms.md#9-周期异常检测规则)。

---

## 12. 模型扩展注意事项

1. **新增字段**：同时修改构造函数默认值、`toJson()`、`fromJson()`，并给 `fromJson` 提供默认值，避免旧备份无法恢复。
2. **新增枚举值**：`fromJson` 中若按 `values[index]` 解析，需确保旧数据索引不越界；`FlowRate/PainLevel` 已用 `clamp` 防御。
3. **不要直接持久化派生模型**：`Period`、`PredictedCycle`、`CycleStats` 等应由 `refresh()` 重算。
4. **标签文本即身份**：修改内置 `Mood/Symptom` 的 `label` 会导致历史记录被当作“自定义标签”（颜色仍稳定，但不再命中内置配色）。
