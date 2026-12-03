# 08 · 优化方案（代码 / 架构 / 文档）

> 适用范围：当前代码版本 `1.0.0+1`，基于 [Code Wiki 索引](README.md) 与源码分析。
>
> 本文只给方案与验收标准，不直接改动业务代码。优先级：**P0 安全 / 数据正确性 → P1 架构与性能 → P2 体验与工程保障**。复杂度用「低 / 中 / 高」表示，不使用时间估算。

---

## 1. 执行摘要

| # | 优化项 | 优先级 | 复杂度 | 预期收益 |
|---|---|---|---|---|
| 1 | PIN 哈希 + 失败退避 + 后台重锁（已完成） | P0 | 中 | 消除明文密码；降低本地暴力破解与旁人偷看风险 |
| 2 | Android 13+ 通知运行时权限（已完成） | P0 | 低 | 提醒真正可达；避免“开关开了却收不到” |
| 3 | 「清空全部数据」入口（已完成） | P0 | 低 | 兑现隐私文案；用户可彻底删除本地数据 |
| 4 | 备份 schema 版本 + 原子恢复（已完成） | P0 | 中 | 避免坏文件导致半导入 / 数据污染 |
| 5 | `CycleSnapshot` + 日期索引 + 单遍统计 | P1 | 中 | 减少重复扫描；刷新逻辑更可测、更一致 |
| 6 | 拆分 `CycleService` 与大页面 | P1 | 中 / 高 | 降低改动波及面；页面文件可维护 |
| 7 | 副作用按需触发（通知 / 小组件） | P1 | 中 | 减少无意义排程与重建 |
| 8 | 修复 `CycleRing` 阶段区间与重绘 | P1 | 低 | 环形图与真实周期参数一致 |
| 9 | 测试补齐 + CI 校验 | P2 | 中 | 预测 / 存储 / 迁移回归可拦截 |
| 10 | 文档导航、图示索引、术语表、维护约定 | P2 | 低 | 降低新人和后续维护成本 |

---

## 2. 现状诊断

| 领域 | 现象 | 证据 | 影响 | 优先级 |
|---|---|---|---|---|
| 安全 | PIN 已改为 PBKDF2 + 随机盐哈希；失败退避与后台 30 秒重新锁定已实现 | [auth_service.dart](../../lib/services/auth_service.dart)、[pin_lockout.dart](../../lib/utils/pin_lockout.dart)、[app_lock_gate.dart](../../lib/widgets/app_lock_gate.dart) | 明文、暴力尝试与切后台偷看风险均已处理 | 已完成 |
| 通知 | 已支持 Android 13+ 运行时权限；被拒绝后无跳转设置引导 | [notification_service.dart](../../lib/services/notification_service.dart) | 权限已可请求，拒绝后的恢复路径不完整 | P1 |
| 数据 | 已实现「清空全部数据」 | [settings_screen.dart](../../lib/screens/settings_screen.dart)、[cycle_service.dart](../../lib/services/cycle_service.dart) | 可删除记录 / 设置、取消通知、重置小组件 | 已完成 |
| 数据 | 备份已带 `schemaVersion`，导入全量校验 + `putAll` + `pre_restore` 备份 | [export_service.dart](../../lib/services/export_service.dart) | 坏备份不会半导入；跨 Box 仍非数据库级事务 | 已完成 |
| 架构 | `CycleService` 同时负责编排、统计、通知、小组件 | [cycle_service.dart](../../lib/services/cycle_service.dart) | 单文件职责过多，改动易波及多端 | P1 |
| 性能 | 每次刷新全量解码日志；`getLog` 线性扫描 | `StorageService.getAllLogs()`、`CycleService.getLog()` | 日志增长后刷新与日历逐格查询变慢 | P1 |
| 性能 | 分析页在 `build` 中重复计算全部统计 | [insights_screen.dart](../../lib/screens/insights_screen.dart) | 每次 rebuild 都重扫日志 | P1 |
| UI | `CycleRing` 阶段区间硬编码 5/13/16；`shouldRepaint` 恒 false | [cycle_ring.dart](../../lib/widgets/cycle_ring.dart) | 与用户实际周期不符；参数变化可能不重绘 | P1 |
| 可维护 | 设置页 970 行、分析页 1437 行 | 对应源文件 | 单文件认知负担高，Review 困难 | P1 |
| 工程 | 仅 1 个冒烟测试；无预测 / 模型单测 | [widget_test.dart](../../test/widget_test.dart) | 算法与存储改动缺少回归保护 | P2 |
| 依赖 | `printing`、`cupertino_icons` 未实际使用 | [pubspec.yaml](../../pubspec.yaml) | 体积与审计面增加 | P2 |
| 产品 | `importCsv` 已实现但无 UI；PDF 依赖外部阅读器 | `ExportService.importCsv`、设置页 | 能力未暴露；打开失败体验一般 | P2 |

---

## 3. 代码与架构优化

### 3.1 P0：安全与数据可靠性

> 本节保留 Phase 0 的原始诊断与设计说明，便于追溯“为什么这样改”；实际落地状态以第 5 节为准。

#### A1. PIN 哈希存储、失败限速与后台重新锁定

**现状**

- `CycleSettings.pinCode` 明文保存。
- `AuthService.validatePin()` 直接字符串比较。
- App 只在启动时进入 `LockScreen`；切后台再回来不会重新验证。

**方案**

1. `CycleSettings` 增加：
   - `pinSalt`（随机 16–32 字节，Base64）
   - `pinHash`（PBKDF2-HMAC-SHA256 派生值，Base64）
   - `pinVersion`（便于未来升级算法）
   - `pinFailedAttempts`、`pinLockedUntil`
2. 使用 `crypto` 或 `cryptography` 包实现 PBKDF2（建议至少 10 万次迭代，按设备性能调整）；比较使用常量时间比较。
3. **迁移策略**：登录时若 `pinHash == null` 且 `pinCode != null`，先按旧逻辑校验，成功后立即生成 salt/hash 并清除 `pinCode`。
4. **失败限速**：连续失败 5 次后进入退避（如 30 秒、2 分钟、5 分钟），持久化 `pinLockedUntil`；成功登录清零。
5. **后台重新锁定**：在 App 根部增加 `AppLockGate`（`WidgetsBindingObserver`）：
   - 记录 `pausedAt`；
   - 回到前台且离开超过阈值（如 30 秒）且已设置 PIN，则推入 `LockScreen`；
   - 可同时开启 Android `FLAG_SECURE`（防截屏 / 最近任务预览），作为可选增强。

```dart
// 目录建议：lib/services/auth_service.dart
Future<bool> verifyPin(String input) async {
  final s = StorageService().getSettings();
  if (s.pinHash == null) return _migrateLegacyPin(s, input);
  if (s.isLockedOut) return false;
  final ok = constantTimeEquals(_derive(input, s.pinSalt!), s.pinHash!);
  await _recordAttempt(s, ok);
  return ok;
}
```

**验收**

- 旧 PIN 仍可登录，登录后存储中不再出现明文 `pinCode`。
- 连续错误触发退避；重启 App 后退避仍生效。
- 切后台超过阈值后返回，必须重新验证。
- 忘记 PIN 的唯一出口是「清空数据」，需在 UI 明确提示。

**风险**

- 迁移逻辑出错会导致用户被锁死 → 保留旧字段回退路径，并在迁移成功后清理。
- 本地哈希无法抵御拥有设备 root 权限的攻击者，但能防止普通文件读取与肩窥。

---

#### A2. Android 13+ 通知运行时权限

**现状**

改造前：`NotificationService.requestPermission()` 只对 iOS 调用 `requestPermissions`；Android 仅声明了 `POST_NOTIFICATIONS`。

**方案**

```dart
Future<bool> requestPermission() async {
  final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  if (android != null) {
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }
  final ios = _plugin.resolvePlatformSpecificImplementation<
      IOSFlutterLocalNotificationsPlugin>();
  if (ios != null) {
    return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }
  return true;
}
```

补充：

- 在设置页开启任一提醒时调用，而不是启动即弹。
- 增加 `areNotificationsEnabled()` 检查；被拒绝时显示「去系统设置开启」的引导。
- 通知被关闭时，开关 UI 应给出明确状态，而不是仍显示“已开启”。

**验收**

- Android 13+ 首次开启提醒时出现系统权限弹窗。
- 拒绝后 UI 有可操作提示；再次开启可重新请求或跳转设置。
- iOS 行为不回归。

---

#### A3. 「清空全部数据」入口

**现状**

隐私页称可在设置中管理，但设置页没有删除入口。

**方案**

在 `CycleService` 增加：

```dart
Future<void> clearAllData() async {
  await NotificationService.instance.cancelAll();
  await WidgetController.instance.reset();       // 新增：写入占位数据并刷新
  await _storage.clearLogs();                    // Box.clear()
  await _storage.saveSettings(CycleSettings());  // 恢复默认
  await refresh();
}
```

UI：

- 设置页「本地备份与恢复」下增加「清空全部数据」危险操作项。
- 二次确认，要求输入「清空」或勾选确认；说明不可恢复。
- 清空后 `Navigator` 回到引导页（`onboardingDone = false`）。

**验收**

- 清空后 Hive 两个 Box 为空 / 默认，通知全部取消，小组件显示占位。
- 重启后进入引导页，不再出现旧数据。
- 操作有明确的不可恢复提示。

---

#### A4. 备份 schema 版本与原子恢复

**现状**

- JSON 备份只有 `app/version/exportedAt/settings/logs`。
- 恢复时先 `saveSettings`，再逐条 `importLogs`；中途失败会留下半恢复状态。

**方案**

1. 备份结构升级：

```json
{
  "app": "知序",
  "schemaVersion": 2,
  "exportedAt": "ISO8601",
  "settings": { "...": "..." },
  "logs": [ { "...": "..." } ]
}
```

2. `importBackup` 先**完整解析并校验**：`app`、`schemaVersion`、字段类型、日期格式、枚举范围；任何一条失败则整体拒绝。
3. `StorageService` 增加 `putAllLogs(Map<String, DailyLog>)`，使用 Hive `putAll` 一次性写入；写入前自动生成 `pre_restore_*.json` 备份。
4. 恢复顺序：校验 → 预备份 → `putAll` → 保存设置 → `refresh()`；异常时提示并保留预备份。
5. `CycleSettings` 增加 `schemaVersion`，为后续迁移预留。

**验收**

- 非法 / 截断 / 缺字段的备份被拒绝，且本地数据不变。
- 旧版备份仍可恢复（schemaVersion 缺省按 1 处理）。
- 恢复后只触发一次 `refresh()`。

---

#### A5. 数据迁移管线

- 在 `StorageService.init()` 后执行 `MigrationRunner`：读取 `settings.schemaVersion`，按版本顺序执行幂等迁移。
- 迁移步骤示例：`v0 → v1` 补默认字段；`v1 → v2` PIN 明文转哈希；`v2 → v3` 新增字段。
- 每次迁移完成后写回新版本号；失败时保留原数据并记录本地错误（不上传）。

---

### 3.2 P1：架构、性能与可测试性

#### B1. 引入 `CycleSnapshot`，刷新只算一次

**问题**

页面每次读取 `currentPhase`、`anomalies`、`symptomFrequencies()` 等都会触发重复扫描；`refresh()` 与 `build` 的计算边界不清晰。

**方案**

```dart
class CycleSnapshot {
  final List<DailyLog> logs;
  final Map<String, DailyLog> logsByDay;
  final List<Period> periods;
  final PeriodPredictionResult? prediction;
  final PredictedCycle? predictedCycle;
  final CycleStats? cycleStats;
  final PeriodStats? periodStats;
  final List<CycleAnomaly> anomalies;
  final AnalyticsBundle analytics;
}
```

- `CycleService.refresh()` 构建一个不可变 `CycleSnapshot`；
- UI 读取 `svc.snapshot.currentPhase` / `svc.snapshot.anomalies`；
- 旧 getter 保留并委托到 snapshot，保证渐进迁移；
- `AnalyticsBundle` 预计算症状 / 情绪 / 痛感 / 体重索引，按需生成频率列表。

**收益**

- 一次刷新只扫一遍日志；
- 页面 rebuild 不再重复计算；
- 快照可直接用于单元测试与 PDF 报告。

**验收**

- UI 行为不变；预测 / 统计结果与旧实现一致（用固定样例对比）。
- 分析页 build 不再调用多次全量扫描方法。

---

#### B2. 拆分 `CycleService` 职责

建议的模块边界（保持对外 API 兼容）：

| 模块 | 职责 |
|---|---|
| `CycleRepository` | 日志 / 设置读写，缓存 `logsByDay` |
| `CycleAnalytics` | `_derivePeriods`、统计、趋势、异常检测 |
| `PredictionEngine` | 组合 `PeriodPredictor` / `CyclePhasePredictor` |
| `ReminderCoordinator` | 根据预测与设置生成 / 同步通知计划 |
| `WidgetCoordinator` | 生成小组件 payload 并刷新 |
| `CycleService` | 门面 + `ChangeNotifier` + `CycleSnapshot` |

**迁移顺序**

1. 先抽纯函数（分析、预测）——不改 UI；
2. 再抽副作用（通知、小组件）——引入 `syncSideEffects()`；
3. 最后保留 `CycleService` 作为门面，内部委托。

**验收**

- 原有页面无需修改即可运行；
- 每个模块可独立单测；`CycleService` 行数明显下降。

> 不建议引入完整 DI 框架；构造函数注入即可，避免过度设计。

---

#### B3. 日期索引与单遍统计

**现状**

- `StorageService.getAllLogs()` 每次全量 `jsonDecode`。
- `CycleService.getLog()` 线性遍历 `_logs`；日历每个单元格都会调用。
- `symptomFrequencies` / `moodFrequencies` / `painFrequencies` / `weightTrend` 各自遍历一遍。

**方案**

1. `CycleRepository` 维护 `Map<String, DailyLog> logsByDay`，`getLog` 变为 O(1)。
2. 一次遍历构建：

```dart
class AnalyticsBundle {
  final Map<String, Set<String>> symptomDays; // label -> 去重后的日期 key
  final Map<String, Set<String>> moodDays;
  final Map<PainLevel, Set<String>> painDays;
  final List<(DateTime, double)> weights;
}
```

3. 频率 / 趋势从索引派生；`cycleLengthTrend` 仍基于 `Period` 列表。
4. 缓存 `analyticsLogs`，仅在 `refresh()` 时重建。

**验收**

- 日历月份切换不再出现随日志量增长的卡顿。
- 分析页统计结果与旧实现一致。
- 新增单测覆盖“同日重复标签只计 1 天”。

---

#### B4. 副作用按需触发

**现状**

每次 `refresh()` 都会：

- 取消并重排 6 类通知；
- 写入 6 个小组件字段并触发原生刷新；
- 通知所有页面重建。

**方案**

- 生成 `ReminderPlan`（各通知的触发时间 + 开关）与 `WidgetPayload`；
- 与上一次计划 / payload 做签名比较（如 `hashCode` 或字符串拼接），相同则跳过；
- `refresh({bool syncSideEffects = true})`，导入 / 清空等批量操作结束时只同步一次；
- 页面通知仍保留，但可对高频输入做防抖（记录页保存仍是显式动作，影响不大）。

**验收**

- 只修改昵称等与周期无关的设置时，不重排通知、不刷新小组件。
- 保存同一条记录两次，第二次不产生重复排程。

---

#### B5. 修复 `CycleRing`

**问题**

- 阶段区间硬编码 `[0,5) / [5,13) / [13,16) / [16,cycleLength)`；
- `shouldRepaint` 恒为 `false`。

**方案**

```dart
class CycleRing extends StatelessWidget {
  final int cycleDay;
  final int cycleLength;
  final int periodLength; // 新增
  final List<PhaseSegment> segments; // 或直接传 PredictedCycle
}

bool shouldRepaint(covariant _CycleRingPainter old) =>
    old.cycleLength != cycleLength ||
    old.periodLength != periodLength ||
    !listEquals(old.segments, segments);
```

- 用 `periodLength` 计算经期结束，用 `cycleLength - 14` 计算排卵日，再生成易孕期 / 黄体期区间；
- 无预测时显示占位环 + “首次记录后开始预测”。

**验收**

- 修改设置中的周期 / 经期长度后，环形图与日历标记同步变化。
- 组件参数变化时确实重绘。

---

#### B6. 拆分大文件

| 文件 | 建议拆分 |
|---|---|
| `settings_screen.dart` | `settings/profile_card.dart`、`reminder_card.dart`、`widget_card.dart`、`data_section.dart`、`about_section.dart` |
| `insights_screen.dart` | `insights/stats_row.dart`、`cycle_trend_card.dart`、`symptom_card.dart`、`mood_card.dart`、`pain_card.dart`、`weight_card.dart`、`anomaly_card.dart` |

- 保持 `SettingsScreen` / `InsightsScreen` 为唯一公开入口；
- 抽取时只搬 UI，不改业务逻辑；
- 配合 `const` 构造与 `RepaintBoundary` 优化重绘。

**验收**

- 页面行为与视觉不变；单文件显著缩小；Review 更容易。

---

#### B7. 表现层与模型解耦（渐进）

**现状**

`FlowRate`、`Mood`、`Symptom`、`CyclePhase` 在模型中带 `label/color/icon`。

**方案**

- 短期：保留字段，新增 `lib/theme/presentation_maps.dart`，逐步把新 UI 映射迁出；
- 长期：模型只保留领域值，UI 用扩展方法映射：

```dart
extension FlowRateUi on FlowRate {
  String get label => switch (this) { ... };
  Color get color => switch (this) { ... };
}
```

**收益**

- 模型可脱离 Flutter 单测；
- 为未来多语言 / 多主题留出空间。

> 这是渐进重构，不建议一次性全改。

---

#### B8. 时间与时钟注入

- `PeriodPredictor` 已接收 `now`，保持；
- `CycleService` / 通知 / 小组件大量使用 `DateTime.now()`；
- 引入 `DateTime Function() now` 或轻量 `Clock` 接口，便于测试“跨天 / 延迟 / 排程”场景；
- `NotificationService` 的 `Asia/Shanghai` 固定时区改为可配置（默认设备时区或用户选择）。

---

### 3.3 P2：体验与产品优化

| 项 | 方案 | 验收 |
|---|---|---|
| 通知精确度 | 明确选择 `inexactAllowWhileIdle`（省电、可能延迟）或 `exactAllowWhileIdle`（需 Android 12+ 精确闹钟权限）；在文档与 UI 中说明 | 用户能理解提醒可能延迟；权限拒绝时有降级 |
| 跨天刷新 | App 恢复前台 / 日期变化时触发 `refresh()`；小组件与倒计时随之更新 | 隔夜打开 App，倒计时与日历标记正确 |
| 小组件进度 | ✅ 已统一为“已过天数”，原生端 `coerceIn(0, max)` | 经期与倒计时两种模式方向都符合直觉 |
| 导出 / 分享 | 用 `printing` 的 `sharePdf` 或 `share_plus` 替代仅 `open_filex`；保留“保存路径”兜底 | 无 PDF 阅读器时也能分享 |
| 备份导入 | 增加文件选择器（如 `file_picker`），支持从外部目录导入 JSON / CSV | 用户可恢复非 App 目录下的备份 |
| CSV 导入 UI | ✅ 设置页「本地备份与恢复」已提供「从 CSV 导入」，选择应用目录内 CSV 并二次确认 | CSV 可导入并合并同日记录（同日覆盖） |
| 无障碍 | 为大字体、屏幕阅读器补充 `Semantics`；检查颜色对比与点击区域 | 系统字体放大后不溢出；TalkBack 可读出关键操作 |
| 备份加密（可选） | 若威胁模型需要，使用 PIN 派生密钥加密 JSON；明确“忘记 PIN 无法恢复” | 加密备份无法被明文读取；恢复流程有说明 |

---

### 3.4 工程保障

#### 测试补齐

| 测试 | 覆盖点 |
|---|---|
| `period_predictor_test.dart` | 0 / 1 / 2 / 多轮经期；异常间隔过滤；`daysUntilDue` 正负；平均值为 0 |
| `cycle_phase_predictor_test.dart` | 28 天 / 35 天周期；黄体期固定 14 天；阶段边界日 |
| `models_test.dart` | `toJson/fromJson` 往返；旧 int 标签；缺失字段默认值；`clamp` |
| `export_service_test.dart` | CSV 引号 / 逗号 / 分号；坏行跳过；备份 schema 校验 |
| `cycle_service_test.dart` | 假存储 + 假时钟；快照一致性；清空数据；导入只刷新一次 |
| Widget 测试 | 引导 → 锁屏 → 主界面；记录保存后首页更新；提醒开关 |

#### CI 建议

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

- 缓存 `.pub-cache` 与 Gradle；
- 对 `docs/wiki` 增加链接 / Mermaid 围栏检查（可选脚本）。

#### 依赖清理

- `printing`：要么用于分享 PDF，要么移除；
- `cupertino_icons`：未使用则移除；
- PIN 哈希若使用 `crypto`，将其从传递依赖提升为直接依赖；
- 更新 `README.md` 中过时的 `local_auth` / 生物识别描述（或在实现后同步）。

---

### 3.5 实施顺序与验收

```mermaid
flowchart TD
    A["Phase 0<br/>安全与数据可靠性"] --> G0{"验收通过？"}
    G0 -->|"否"| A
    G0 -->|"是"| B["Phase 1<br/>Snapshot / 索引 / 副作用 / CycleRing"]
    B --> G1{"行为一致 + 测试通过？"}
    G1 -->|"否"| B
    G1 -->|"是"| C["Phase 2<br/>拆分服务 / 页面 / 迁移管线"]
    C --> G2{"公开 API 兼容？"}
    G2 -->|"否"| C
    G2 -->|"是"| D["Phase 3<br/>测试 / CI / 体验优化 / 依赖清理"]
```

| 阶段 | 内容 | 完成标准 |
|---|---|---|
| Phase 0 | A1 PIN 哈希 / 限速 / 后台锁定；A2 通知权限；A3 清空数据；A4 备份 schema + 原子恢复 | 安全与数据操作可验证；旧数据可迁移；现有 UI 不回归 |
| Phase 1 | B1 Snapshot；B3 日期索引 + 单遍统计；B4 副作用按需；B5 CycleRing | 行为一致；性能指标改善；预测测试通过 |
| Phase 2 | B2 拆分服务；B6 拆分页面；A5 迁移管线；B8 时钟注入 | 公开 API 兼容；单文件缩小；测试可注入假时钟 |
| Phase 3 | 测试补齐、CI、依赖清理、P2 体验项 | `flutter analyze` / `flutter test` 稳定通过；文档同步 |

**回滚策略**

- 每个阶段保持对外 API 兼容；
- 数据迁移前自动备份；迁移失败保留旧数据；
- 大重构优先“提取 + 委托”，避免一次性重写。

---

### 3.6 不建议现在做

| 项 | 原因 |
|---|---|
| 引入后端 / 云同步 | 与“离线优先、无账号”的产品定位冲突 |
| 全量迁移 SQLite | 当前数据量小，Hive + 内存索引足够；迁移收益低于风险 |
| 重写为 Riverpod / BLoC | 现有 `ChangeNotifier` 没有明显瓶颈；先完成 Snapshot 与拆分 |
| 多语言 | 当前仅面向中文用户；先把文案集中，再评估 ARB |
| 加密备份（默认开启） | 会增加“忘记密码即失去数据”的支持成本；按威胁模型决定 |
| 复杂 DI 框架 | 构造函数注入足够；避免为小项目引入额外抽象 |

---

## 4. Wiki 文档优化

### 4.1 已落地（本次）

| 项 | 说明 |
|---|---|
| 按任务查找 | README 增加“我想… → 先看哪篇”导航 |
| 图示索引 | README 汇总 41 个 Mermaid 图示的分布与用途 |
| 术语表 | README 增加领域术语，降低阅读门槛 |
| 维护约定 | README 增加“代码变更 → 文档更新”的触发条件与校验命令 |
| 版本信息 | README 标注文档版本与对应代码版本 |
| 优化方案 | 本文作为后续重构的统一入口 |

### 4.2 后续建议

| 项 | 说明 |
|---|---|
| 单一事实来源 | 数据流以 01 为准、调用链以 07 为准、算法以 03 为准；其他文档只链接不复制，减少漂移 |
| ADR | 新增 `09-adr.md`，记录“为什么用 Hive / 固定黄体期 / 单例服务 / 离线优先”等决策及替代方案 |
| 文档校验 | 增加脚本检查：Markdown 链接可达、标题锚点存在、Mermaid 围栏与 `alt/end` 配对 |
| 截图更新 | UI 改动后同步 `screenshots/` 与 README 截图表 |
| 代码引用 | 尽量链接到文件与符号，不粘贴大段实现，降低过期风险 |
| 迁移记录 | 每次 schema / 算法变更在 08 或 ADR 中追加一条记录 |

### 4.3 文档维护触发条件

| 代码变更 | 需要更新 |
|---|---|
| 新增 / 修改模型字段 | 02、07 的修改影响面 |
| 修改预测算法 | 03 §4-5、01 的预测回退图、08 的 ADR |
| 新增页面 / 导航 | 04、01 的导航图 |
| 修改通知 / 小组件 | 03 §6/§10、06 §4 |
| 修改存储 / 备份格式 | 02 §9、03 §7、06 §7、08 |
| 修改依赖 | 06 §6、07 |
| 修改构建 / 签名 | 06 §2-3 |

---

## 5. Phase 0 落地记录（2026-12-03）

| 项 | 状态 | 变更摘要 |
|---|---|---|
| A1 PIN 哈希 | 完成 | 新增 `lib/utils/pin_hasher.dart`（PBKDF2-HMAC-SHA256，10 万次，隔离区执行）；`CycleSettings` 增加 `pinSalt/pinHash/pinVersion`；`AuthService` 改为异步校验并支持旧明文迁移；锁屏与设置页接入 |
| A1 失败退避 / 后台重锁 | 完成 | `pin_lockout.dart`：5/10/15/20 次分别 30 秒 / 2 分钟 / 5 分钟 / 15 分钟；`pinFailedAttempts/pinLockedUntilEpochMs` 持久化；`AppLockGate` 在离开 30 秒后叠加锁屏并保留导航栈 |
| A2 Android 通知权限 | 完成 | `requestPermission()` 检查 `areNotificationsEnabled()` 并调用 `requestNotificationsPermission()`；启动时不再强制请求，改为开启提醒时请求 |
| A3 清空全部数据 | 完成 | `StorageService.clearAll()`、`CycleService.clearAllData()`、`WidgetController.reset()`；设置页新增危险操作入口与二次确认 |
| A4 备份 schema / 原子恢复 | 完成 | `schemaVersion=2`；导入前全量校验；`StorageService.saveLogs()` 一次 `putAll`；`CycleService.restoreBackup()`；恢复前自动生成 `pre_restore` 备份 |
| 测试 | 完成 | `test/phase0_test.dart`：哈希确定性、盐/PIN 差异、常量时间比较、退避分级与剩余时间、备份版本与坏日志拒绝、旧版兼容 |
| 验证 | 通过 | `flutter test` 9/9 通过；`flutter analyze` 无 error/warning（仅 Flutter SDK 3.47 的 `material.dart` deprecated info） |

---

## 6. Phase 1（PIN 安全与加密存储）落地记录（2026-12-03）

| 项 | 状态 | 变更摘要 |
|---|---|---|
| PIN 凭据加密存储 | 完成 | 新增 `pin_credential_store.dart`，使用 `flutter_secure_storage`（Android EncryptedSharedPreferences / iOS Keychain / Windows Credential Manager）；Hive 只保留 `pinConfigured` 与失败计数（Phase 2 已把失败计数迁到安全存储） |
| 本地数据加密 | 完成 | 新增 `hive_key_store.dart`；Hive Box 改为 `HiveAesCipher` 加密的 `dailyLogsEnc` / `settingsEnc`；旧 Box 复制成功后删除，失败回退旧 Box 并下次重试 |
| 旧数据迁移 | 完成 | `AuthService.reconcile()` 启动时把 Hive `pinHash/pinSalt` 迁移到安全存储；旧明文 `pinCode` 首次验证成功后迁移 |
| 重装残留处理 | 完成 | 安全存储有凭据但本机 `pinConfigured=false` 且无旧凭据时删除，避免 iOS Keychain 残留导致新用户被旧 PIN 锁住 |
| PIN 设置 / 修改 / 关闭 | 完成 | 设置页支持设置、修改、关闭；修改与关闭前必须验证当前 PIN；新 PIN 二次确认 |
| 备份隔离 | 完成 | 备份剔除所有 PIN 字段；恢复时保留本机 PIN 状态，不随备份覆盖 |
| Android 备份 | 完成 | `android:allowBackup="false"`，避免加密凭据随系统备份恢复到新设备后无法解密 |
| 测试 | 完成 | `test/phase0_test.dart` 增加 `pinConfigured` / 旧 `pinCode` 兼容测试；当前 11/11 通过 |

### 6.1 Phase 2（PIN 派生 KEK 包装 Hive 数据密钥）落地记录（2026-12-03）

| 项 | 状态 | 变更摘要 |
|---|---|---|
| PIN 派生 KEK | 完成 | 新增 `cryptography: ^2.7.0`；随机 256 位 DEK 由 `PBKDF2(PIN, hiveKeySalt)` 派生的 KEK 通过 AES-GCM 包装；配置 PIN 时启动必须先解锁 |
| 无 PIN 设备 KEK | 完成 | 未设置 / 关闭 PIN 时由安全存储中的随机设备 KEK 包装 DEK，保留“跳过 PIN”能力，数据始终加密 |
| 启动门禁 | 完成 | `main()` 先 `resolveUnlockMode()`；PIN 模式进入 `ZhixuStartupApp` → `LockScreen(bootstrap)` → 解包 DEK → 打开 Hive → `ZhixuApp(startupUnlocked: true)` |
| 修改 / 关闭 PIN | 完成 | `AuthService.setPin` / `disableLock` 只重新包装 DEK，不重新加密全部日志 |
| 旧密钥迁移 | 完成 | `zhixu.hive.key` 自动迁移为 PIN / 设备包装；设备包装 + PIN 凭据写入待迁移标记，下次启动要求 PIN 并完成迁移 |
| 失败退避迁移 | 完成 | `PinAttemptStore` / `SecurePinAttemptStore` 把失败次数与锁定截止时间迁到安全存储，Hive 未打开时仍可退避 |
| 测试 | 完成 | 新增 `test/hive_key_store_test.dart`：设备包装、PIN 包装、错误 PIN、旧密钥迁移、待迁移标记；当前 17/17 通过 |
| 验证 | 通过 | `flutter test` 17/17；`flutter analyze` 无 error/warning（仅 Flutter SDK 的 deprecated info） |

---

## 7. 验收清单

- [x] 旧 PIN 可登录并自动迁移为 salt + hash
- [x] PIN 凭据保存在系统安全存储，Hive 不保存可验证凭据
- [x] 本地 Hive 数据使用 AES 加密，旧 Box 自动迁移
- [x] Hive 数据密钥由 PIN 派生 KEK 或设备 KEK 包装
- [x] 配置 PIN 时启动先解锁，再打开 Hive
- [x] 修改 / 关闭 PIN 只重新包装数据密钥，不重新加密全部日志
- [x] 修改 / 关闭 PIN 前必须验证当前 PIN
- [x] 备份不包含 PIN 凭据，恢复不覆盖本机 PIN
- [x] 连续错误触发退避；后台返回需重新验证
- [x] Android 13+ 开启提醒时弹出权限请求
- [x] 「清空全部数据」可用，通知 / 小组件 / 存储均重置
- [x] 非法备份被整体拒绝，不产生半导入
- [ ] 分析页 build 不再重复全量统计
- [ ] 日历查询不再随日志量线性变慢
- [ ] 修改周期参数后 `CycleRing` 正确重绘
- [x] `flutter test` 通过；`flutter analyze` 无 error/warning
- [x] README 导航、图示索引、术语表、维护约定可正常跳转

---

## 8. 相关文档

- [01-architecture.md](01-architecture.md) · 架构与数据流
- [02-data-models.md](02-data-models.md) · 模型与序列化
- [03-services-and-algorithms.md](03-services-and-algorithms.md) · 服务与算法
- [06-platform-build-run.md](06-platform-build-run.md) · 已知限制与运行方式
- [07-dependency-map.md](07-dependency-map.md) · 依赖与改动影响面
