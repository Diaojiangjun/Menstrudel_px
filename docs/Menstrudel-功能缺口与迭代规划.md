# Menstrudel 功能缺口盘点与迭代规划

> 依据：现有 10 张界面截图（首页 / 日历 / 日历详情 / 洞察-趋势 / 洞察-症状 / 洞察-情绪与疼痛 / 护理-阶段 / 护理-菜单 / 迷思列表 / 迷思详情）
> 目的：把「还缺什么」落成可开工的功能点，标注优先级、字段、交互位置，直接能拆任务。

优先级定义：
- **P0** 影响核心可用性或数据安全，不做会掉用户
- **P1** 提升专业度与留存，决定同类产品里的位置
- **P2** 差异化亮点，可作为版本宣传点

---

## 一、现状基线（避免重复建设）

| 模块 | 已具备 | 备注 |
| --- | --- | --- |
| 首页 | 周期阶段、今日状态、预测入口 | 预测需 ≥2 次经期记录 |
| 日历 | 月视图、阶段着色、单日详情 | 详情以记录展示为主 |
| 洞察 | 周期长度趋势、症状分布、情绪与疼痛 | 目前是单维图表 |
| 护理 | 阶段化建议、科普列表、迷思详情 | 内容为通用文案 |
| 记录 | 经期起止、少量症状（失眠、痘痘）、情绪、疼痛 | 字段偏少 |

结论：**记录颗粒度、预测可靠性、数据主权（导出/备份/加密）** 三块是最大短板。

---

## 二、P0：核心可用性缺口

### 2.1 预测置信度与区间（不是单点日期）

**问题**：现在只输出一个预测日期。周期一旦波动（比如 28→34→26），单点日期会直接说错，用户信任度崩得很快。

**方案**
- 用最近 3 / 6 / 12 次周期做滑动窗口，算均值与标准差
- 输出区间而不是日期：`预计 12月18日 起，±3 天`
- 给出三档置信度：`样本 <3 次 → 低`、`标准差 ≤2 → 高`、`2 < 标准差 ≤5 → 中`、`>5 → 低`
- 点击展开「为什么是这个日期」，用一句话解释：*"按你最近 6 次平均 29 天推算"*

**数据**
```dart
class CycleStats {
  final int sampleCount;   // 参与计算的周期数
  final double avgLength;  // 平均周期长度
  final double stdDev;     // 标准差
  final int minLength;
  final int maxLength;
  final double confidence; // 0~1
}
```

**交互位置**：首页预测卡片下方加一行灰色小字；洞察-趋势页头部加「预测可靠性」标识。

---

### 2.2 周期异常识别与提示

不是诊断，是「值得去看医生」的信号灯。规则清单：

| 规则 | 触发条件 | 文案方向 |
| --- | --- | --- |
| 周期过短 | 长度 < 21 天，连续 2 次 | 建议记录并咨询医生 |
| 周期过长 | 长度 > 35 天，连续 2 次 | 同上 |
| 经期过长 | 出血天数 > 7 天 | 关注是否有拖尾 |
| 波动过大 | 相邻两次差值 > 7 天 | 提示周期不规律 |
| 长期无记录 | 距上次经期 > 90 天 | 排除怀孕/闭经可能 |
| 出血异常 | 大量 + 血块频繁 | 优先提示就医 |

**实现要点**
- 只在「洞察」页与首页角落以卡片形式出现，不弹窗打扰
- 每条提示必须带 **"仅供参考，不构成医疗诊断"** 的后缀
- 提示可「稍后再看 / 不再提示」，但保留在设置里的健康提醒列表

---

### 2.3 数据主权：加密、备份、导出

这是经期 App 的信任底线，比任何功能都重要。

1. **数据库加密**：Drift + SQLCipher（`sqlcipher_flutter_libs`），密钥存 `flutter_secure_storage`（Android 走 Keystore，iOS 走 Keychain）
2. **应用锁**：生物识别（`local_auth`）+ 6 位备用密码；切后台 30 秒后自动锁定（可选开关）
3. **导出**
   - CSV：逐日记录全字段，方便自己算
   - PDF 报告：周期统计表 + 症状分布图 + 备注，**给医生看的那一版**
   - 导出前二次确认，并提示「文件含敏感健康信息」
4. **备份**
   - 本地：导出加密 `.mdb` 文件到用户选择目录
   - 云端：不做强制账号。可选 WebDAV / 自建同步，让用户自己选存储位置
5. **删除**：一键清空 + 二次输入确认，清空后不可恢复

---

### 2.4 通知与提醒体系

现状完全没有主动触达，留存会很难看。

| 提醒类型 | 默认时间 | 可配置 |
| --- | --- | --- |
| 经期前预警 | 预测日提前 2 天，09:00 | 提前天数、时间 |
| 易孕窗口提醒 | 排卵前 3 天 | 开/关 |
| 记录提醒 | 每日 21:00（仅未记录时） | 时间 |
| 服药提醒 | 用户设定 | 次数、间隔 |
| 复查提醒 | 用户设定 | 日期 |

**技术注意**
- Android 13+ 需 `POST_NOTIFICATIONS` 运行时权限；精确提醒需 `SCHEDULE_EXACT_ALARM`，商店审核要写用途
- iOS 用 `UNUserNotificationCenter`，按周重复即可，不必精确定时
- 统一「静默时段」（默认 22:00–08:00），避免夜间推送
- 首次启动不要一次性弹权限，等用户添加第一条记录后再引导

---

## 三、P1：专业度与留存

### 3.1 记录字段扩展

现在的症状只有失眠、痘痘两个，撑不起"洞察"这个模块。

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `flow` | enum(spotting/light/medium/heavy) | 出血量，决定"经期有效性"判定 |
| `clots` | bool | 血块 |
| `bbt` | double | 基础体温，备孕核心 |
| `cervicalMucus` | enum(dry/sticky/creamy/eggwhite) | 宫颈粘液 |
| `lhTest` | enum(negative/positive/peak) | 排卵试纸 |
| `weight` | double | 体重（可选，按周记录） |
| `sleepHours` | double | 睡眠时长 |
| `medications` | json | 名称、剂量、时间 |
| `sexualActivity` | bool + 避孕方式 | 隐私字段，可整块隐藏 |
| `note` | text | 自由备注（诱因、就诊记录） |

**症状库补全建议**（按分组呈现，避免一屏 30 个选项）
- 疼痛类：腹痛、腰酸、乳房胀痛、头痛、关节痛
- 消化类：恶心、腹泻、便秘、食欲增加/下降、腹胀
- 情绪类：易怒、焦虑、低落、情绪波动（现已有）
- 皮肤类：痘痘（现已有）、皮肤干燥、色素沉着
- 其他：头晕、心悸、潮热、水肿、口疮、疲倦

每条症状带 **强度 0–3** 与可选的持续时间，否则洞察只能算"出现/未出现"，做不出强度曲线。

---

### 3.2 症状自定义

- 用户可新增自定义症状（名称 + 所属分组 + 图标）
- 自定义症状与内置症状在统计中地位一致
- 支持隐藏不关心的内置症状，减少每日记录摩擦

---

### 3.3 洞察升级

1. **跨周期对比**：本次周期 vs 最近 6 次均值，差异用颜色标出
2. **阶段相关性**：症状 × 周期阶段（卵泡期 / 排卵期 / 黄体期 / 经期）的交叉分布，这才是"洞察"该有的深度
3. **症状趋势筛选**：选中某个症状，看它跨周期的出现频率曲线
4. **图表导出**：洞察页支持导出 PNG / PDF，方便分享或就医

---

### 3.4 备孕 / 避孕双模式

同一套数据，两种视角，切换不隐藏历史。

- **备孕模式**：易孕窗口放大显示、排卵日高亮、BBT 折线 + LH 结果叠加、体温升高判定提示
- **避孕模式**：只展示风险评估，**强制免责声明**：「不能替代任何避孕手段，安全期避孕失败率高」
- **普通模式**：默认，只做周期管理

实现上建议用 `enum AppMode { normal, tryingToConceive, avoidingPregnancy }` 挂在设置里，UI 层读它决定首页卡片与洞察视图。

---

### 3.5 科普内容个性化

- 现在迷思/科普是通用文案。改为按用户高频症状与当前阶段排序
- 内容带「已读 / 收藏 / 进度」，避免每次重来
- 本地缓存全文，离线可读（护理页是低频高价值场景，地铁里刷很常见）

---

## 四、P2：差异化亮点

1. **伴侣共享**
   - 只读权限、可分享周期与经期提醒，不共享备注与症状细节
   - 分享链接可随时撤销，有效期可选
2. **穿戴设备联动**
   - Android `Health Connect`、iOS `HealthKit` 读睡眠、步数、HRV
   - 分析「熬夜 / 高强度训练 → 周期推迟或痛经加重」的相关性
3. **孕期模式**
   - 确认怀孕后切换，停经周数计算、产检提醒、经期记录自动暂停
4. **深色模式 + 字号无障碍**：经期 App 夜间使用比例高，深色模式是体验刚需（可提前到 P1）
5. **多语言**：英文 / 繁体，为海外上架预留（文案集中管理，别硬编码）
6. **周期可视化分享卡**：生成一张好看的阶段卡，社交传播用

---

## 五、数据模型扩展建议（Drift）

```dart
// 逐日记录：一天一条，症状/情绪用 json 承载，便于扩字段
class DailyLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();                 // 归一化到当天 0 点
  IntColumn get flow => integer().withDefault(const Constant(0))(); // 0=无 1=点滴 2=少 3=中 4=多
  BoolColumn get clots => boolean().withDefault(const Constant(false))();
  RealColumn get bbt => real().nullable()();
  IntColumn get cervicalMucus => integer().nullable()();
  IntColumn get lhTest => integer().nullable()();
  TextColumn get symptoms => text().withDefault(const Constant('[]'))(); // [{key,intensity,duration}]
  IntColumn get mood => integer().nullable()();              // 1~5
  IntColumn get painLevel => integer().nullable()();         // 0~3
  TextColumn get meds => text().withDefault(const Constant('[]'))();
  RealColumn get sleepHours => real().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
}

// 周期：一条 = 一次完整经期（起止 + 派生数据）
class Cycles extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  IntColumn get lengthDays => integer().nullable()();        // 与上一次 start 的差值
  IntColumn get periodDays => integer().nullable()();         // 持续天数
  BoolColumn get isPredicted => boolean().withDefault(const Constant(false))();
}

// 用药与提醒
class Medications extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get dose => text().nullable()();
  TextColumn get schedule => text()();       // 简单 RRULE 或 cron 表达
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}
```

要点：
- 症状不用单独建表（除非要做跨用户统计），json + 枚举映射足够
- `Cycles` 表把「周期长度」「经期天数」物化下来，洞察页查询不用每次现算
- 所有日期统一存本地 0 点，避免时区切换导致跨天错位

---

## 六、迭代排期建议

| 版本 | 周期 | 内容 |
| --- | --- | --- |
| V1.1 | 2–3 周 | 预测区间与置信度、异常提示、通知提醒、CSV/PDF 导出、深色模式 |
| V1.2 | 3–4 周 | 记录字段扩展、症状库补全与自定义、洞察跨周期对比、阶段相关性 |
| V1.3 | 3 周 | SQLCipher 加密 + 应用锁、本地/WebDAV 备份、备孕模式、科普个性化 |
| V2.0 | 4–6 周 | 伴侣共享、穿戴设备联动、孕期模式、分享卡、多语言 |

建议 V1.1 就把「预测可靠性 + 导出 + 加密」三件套做完——这三件是用户不会主动夸、但一旦缺失就会直接卸载的部分，也是应用商店健康类目审核最在意的。

---

## 七、风险与合规清单

1. **医疗免责**：所有预测、异常提示、科普内容必须标注「不构成医疗建议」，且文案不用"诊断""治疗"等词
2. **隐私合规**
   - 默认不上传任何数据，云同步为 opt-in
   - 隐私政策单独说明「收集哪些健康数据、存在哪里、如何删除」
   - 不采集设备唯一标识做广告归因
3. **商店审核**
   - Android：通知权限、精确闹钟、健康数据访问都要写清用途
   - iOS：HealthKit 使用需提供用途说明，且不得用于广告
4. **避孕模式伦理风险**：明确标注不能替代避孕，避免任何"低风险=安全"的误导表述
5. **未成年人**：经期 App 用户群包含青少年，症状与情绪内容措辞需避免暗示性、避免引导用药

> （注：部分内容由豆包 AI 生成）