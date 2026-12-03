# 知序（ZhiXu）Code Wiki

> 离线优先的经期记录与周期追踪 Flutter 应用。数据全部保存在本机，无账号、无联网、无云端备份。
>
> 文档版本：v1.8 · 生成时间：2026-12-03 · 对应代码版本：`1.0.0+1`（`android` applicationId `com.px.zhixu`）

---

## 1. 项目速览

| 项目 | 说明 |
|---|---|
| 应用名称 | 知序 / ZhiXu（工程名 `menstrudel`） |
| 类型 | Flutter 移动应用（Android / iOS / Web / Windows / macOS / Linux 工程齐备） |
| 核心定位 | 经期记录、周期预测、阶段关怀、月经科普 |
| 架构风格 | 单例服务 + `ChangeNotifier` + `ListenableBuilder`，无 DI / 路由 / 状态管理第三方库 |
| 本地存储 | Hive AES 加密（JSON 字符串），Box：`dailyLogsEnc`、`settingsEnc`；旧 `dailyLogs` / `settings` 自动迁移；数据密钥由 PIN 派生 KEK 或设备 KEK 包装后存于系统安全存储 |
| 联网依赖 | 无。所有计算、通知、导出、PDF 均在本地完成 |
| 主要依赖 | Hive、table_calendar、fl_chart、intl、crypto、cryptography、flutter_secure_storage、flutter_local_notifications、timezone、flutter_timezone、home_widget、pdf、open_filex、path_provider |
| 原生扩展 | Android 桌面小组件 `HomeScreenWidgetProvider`（Kotlin + RemoteViews） |

### 功能地图

- **今日**：周期环形进度、当前阶段、距离下次经期、快捷记录、今日状态、异常提醒。
- **日历**：月视图标记经期 / 卵泡期 / 易孕期 / 排卵日 / 黄体期，支持查看与补录任意日期。
- **分析**：平均周期 / 经期 / 波动、周期长度对比、症状与情绪堆叠柱状图（点按看明细）、症状 × 周期阶段、痛感分布、体重与 BMI、异常提醒。
- **关怀**：按当前阶段给出饮食 / 运动 / 情绪 / 睡眠建议，每日一条去谣科普。
- **我的**：昵称、提醒开关、桌面小组件、数字密码、周期参数、身高、备份恢复、CSV 导出、PDF 报告、隐私与关于。

---

## 2. 文档导航

| 文档 | 内容 |
|---|---|
| [01-architecture.md](01-architecture.md) | 整体架构、分层、启动流程、数据流、目录结构、设计决策 |
| [02-data-models.md](02-data-models.md) | 枚举、`DailyLog`、`CycleSettings`、`Period`、`PredictedCycle`、统计与异常模型、序列化兼容 |
| [03-services-and-algorithms.md](03-services-and-algorithms.md) | 存储、周期编排、预测算法、通知、导出、PDF、小组件桥接、PIN 认证 |
| [04-ui-and-navigation.md](04-ui-and-navigation.md) | 启动路由、五大主页面、子页面、通用组件、导航图、关键方法 |
| [05-content-data.md](05-content-data.md) | 去谣科普库、阶段关怀文案、通知文案、静态健康建议及其维护方式 |
| [06-platform-build-run.md](06-platform-build-run.md) | 环境要求、运行 / 测试 / 构建、Android 原生小组件、依赖清单、权限、已知限制 |
| [07-dependency-map.md](07-dependency-map.md) | 模块依赖图、调用链、分层约束、扩展点 |
| [08-optimization-plan.md](08-optimization-plan.md) | 安全、数据、架构、性能、体验的分阶段优化方案与验收清单 |

建议阅读顺序：`01 → 02 → 03 → 04 → 06 → 07 → 08`，内容数据文档可按需查阅。

```mermaid
flowchart LR
    A["01 整体架构<br/>先建立全局视图"] --> B["02 数据模型<br/>理解领域对象"]
    B --> C["03 服务与算法<br/>掌握核心逻辑"]
    C --> D["04 UI 与导航<br/>对应页面实现"]
    D --> E["06 平台与运行<br/>跑起来 / 打包"]
    E --> F["07 依赖与扩展<br/>评估改动影响"]
    F --> H["08 优化方案<br/>按优先级落地"]
    C -.-> G["05 内容数据<br/>按需查阅文案与科普"]
```

### 2.1 按任务查找

| 我想… | 先看 |
|---|---|
| 跑起来 / 打包 / 排查原生插件 | [06 §2-3](06-platform-build-run.md) |
| 理解一次记录如何变成预测与日历标记 | [01 §3](01-architecture.md)、[03 §3-5](03-services-and-algorithms.md) |
| 改页面 / 加入口 / 查导航 | [04](04-ui-and-navigation.md) |
| 新增字段 / 改存储 / 兼容旧备份 | [02 §9/§12](02-data-models.md)、[07 §4.3](07-dependency-map.md) |
| 改通知 / 桌面小组件 | [03 §6/§10](03-services-and-algorithms.md)、[06 §4](06-platform-build-run.md) |
| 做安全 / 隐私 / 数据删除加固 | [08 §3.1](08-optimization-plan.md) |
| 评估重构 / 性能优化 | [08 §3.2](08-optimization-plan.md) |
| 维护科普 / 关怀 / 通知文案 | [05](05-content-data.md) |
| 了解已知坑与限制 | [06 §8](06-platform-build-run.md) |

### 2.2 图示索引

| 文档 | 图示数量 | 关键图示 |
|---|---|---|
| README | 2 | 阅读路径、核心记录闭环 |
| 01 架构 | 6 | 五层架构、启动时序、引导/锁屏时序、导航图、refresh 流程、预测回退 |
| 02 数据模型 | 4 | 标签兼容解析、`DailyLog` 存取、阶段判定、BMI 分级 |
| 03 服务与算法 | 10 | 经期推导、通知排程、小组件决策、预测流程、阶段时间轴、备份恢复、PDF、异常检测、小组件桥接、调用关系 |
| 04 UI 与导航 | 6 | 首页记录、日历详情、时间范围、提醒开关、保存流程、后台重新锁定 |
| 05 内容数据 | 3 | 今日科普、关怀回退、每日提醒 |
| 06 平台与运行 | 4 | 构建运行、冷启动、签名、小组件添加 |
| 07 依赖关系 | 5 | 依赖图、保存记录、提醒、备份恢复、小组件刷新 |
| 08 优化方案 | 1 | 分阶段实施流程 |
| **合计** | **41** | 覆盖启动、记录、预测、通知、导出、原生小组件与文档阅读路径 |

---

## 3. 快速开始

```bash
# 1. 安装依赖
flutter pub get

# 2. 运行（首次启动进入引导页，完成后进入锁屏 / 主界面）
flutter run

# 3. 静态检查
flutter analyze

# 4. 单元 / Widget 测试
flutter test

# 5. 构建 Android 发布包
flutter build apk --release
```

> 原生插件（通知、桌面小组件、`flutter_secure_storage`、`open_filex`、`path_provider`）改动后热重载不会生效，需要**冷启动**应用。
>
> Android 发布签名从 `android/key.properties` 读取；文件不存在时回退 debug 签名，构建不会失败。
>
> 构建环境：Flutter 3.50.1 + JDK 21 + Gradle 9.5.0 + AGP 9.3.1 + Kotlin 2.4.20。若 Gradle 报 Java 版本不兼容：
>
> ```bash
> flutter config --jdk-dir="D:\JDK21"
> flutter doctor -v
> ```

---

## 4. 一眼看懂核心机制

1. **启动**：`main()` 初始化 `CycleService`（Hive + 通知 + 首次数据刷新），再根据 `CycleSettings` 决定进入引导页、锁屏或主界面。
2. **记录**：`LogScreen` 生成 `DailyLog` → `CycleService.saveLog()` → `StorageService` 写入 Hive → `refresh()` 重算派生数据 → `notifyListeners()` 刷新所有页面。
3. **推导**：连续的“有流量”日期合并为一次 `Period`；两次经期首日之差即周期长度；`PeriodPredictor` 计算平均值与下次经期；`CyclePhasePredictor` 按“黄体期固定 14 天”反推排卵日、易孕期等关键日。
4. **消费**：页面通过 `ListenableBuilder(listenable: CycleService.instance)` 直接读取 `currentPhase`、`cycleDay`、`prediction`、`anomalies` 等派生属性。
5. **离线能力**：本地通知、桌面小组件、CSV/JSON 备份、PDF 报告全部由本机完成，不上传任何服务器。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant UI as 页面 LogScreen 等
    participant CS as CycleService
    participant SS as StorageService
    participant ALG as 预测算法
    participant NS as NotificationService
    participant WC as WidgetController

    U->>UI: 记录流量 / 痛感 / 情绪 / 症状
    UI->>CS: saveLog(DailyLog)
    CS->>SS: saveLog() 写入 Hive
    CS->>SS: getAllLogs() 重新读取
    CS->>ALG: 推导 Period + 预测阶段
    ALG-->>CS: Period / PredictedCycle / 统计
    CS->>NS: 重排 6 类本地通知
    CS->>WC: 更新桌面小组件
    CS-->>UI: notifyListeners()
    UI-->>U: 首页 / 日历 / 分析同步刷新
```

---

## 5. 阅读约定

- 文档中的路径均相对于仓库根目录，例如 `lib/services/cycle_service.dart`。
- “关键类与函数”以**当前实现**为准；`README.md` 或历史交付说明中的旧描述会在 [06-platform-build-run.md](06-platform-build-run.md#8-已知差异与限制) 中标注。
- 代码中的中文注释为产品文案或业务说明，文档不改变其含义。
- 优化建议与未来重构统一放在 [08-optimization-plan.md](08-optimization-plan.md)，不混入“现状说明”。

---

## 6. 术语表

| 术语 | 含义 |
|---|---|
| `DailyLog` | 一天的记录：流量、痛感、情绪、症状、体重、备注 |
| `Period` | 由连续“有流量”日期推导出的一次完整经期 |
| 有效周期 | 相邻经期首日之差落在 10–130 天内，才计入平均与统计 |
| `PredictedCycle` | 基于最近经期推算的本轮关键日：经期、卵泡期、易孕期、排卵日、黄体期、下次经期 |
| 派生数据 | 不落库、由 `DailyLog` 实时计算出的 `Period` / 预测 / 统计 / 异常 |
| 未来日志 | 日期晚于今天的记录；可编辑、可展示，但不参与分析与预测 |
| Hive Box | Hive 的键值容器；本项目使用 AES 加密的 `dailyLogsEnc` 与 `settingsEnc` 两个字符串 Box，旧 Box 首次启动自动迁移 |
| `CycleSnapshot` | 优化方案中提出的不可变刷新结果（见 08），当前代码尚未落地 |
| PIN | 4–6 位数字解锁密码；PBKDF2-HMAC-SHA256 + 随机盐，凭据保存在系统安全存储（Keystore / Keychain）；失败分级退避，后台离开 30 秒后重新锁定 |

---

## 7. 文档维护

### 7.1 单一事实来源

| 内容 | 权威文档 |
|---|---|
| 分层、启动、数据流 | 01 |
| 模型字段与序列化 | 02 |
| 服务行为与预测算法 | 03 |
| 页面职责与导航 | 04 |
| 文案与科普数据 | 05 |
| 构建、原生、权限、已知限制 | 06 |
| 依赖关系、调用链、改动影响面 | 07 |
| 优化路线与验收 | 08 |

其他文档需要引用时优先使用链接，避免复制整段实现，减少漂移。

### 7.2 更新触发条件

| 代码变更 | 需要更新 |
|---|---|
| 模型字段 / 枚举 | 02、07 |
| 预测 / 阶段算法 | 03、01 的预测图、08 |
| 新页面 / 导航 | 04、01 的导航图 |
| 通知 / 小组件 | 03、06 |
| 存储 / 备份格式 | 02、03、06、08 |
| 依赖 / 构建 / 签名 | 06、07 |

### 7.3 提交前检查

```bash
flutter analyze
flutter test
# 确认 Mermaid 代码围栏成对
Select-String -Path docs/wiki/*.md -Pattern '^```mermaid'
```

- Mermaid 序列图检查 `alt / opt / loop` 与 `end` 是否配对；
- 新增标题后检查文档内锚点链接是否仍有效；
- 业务行为变化时同步更新文档版本号与“文档生成时间”。
