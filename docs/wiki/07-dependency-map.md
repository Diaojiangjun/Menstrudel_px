# 07 · 依赖关系与扩展点

本章给出模块级依赖图、文件级依赖表、关键调用链与修改时的约束，帮助评估改动影响面。

---

## 1. 模块依赖图

```mermaid
graph TD
    Main["main.dart"] --> Screens
    Main --> CycleService
    Main --> Storage
    Main --> Theme

    Screens["screens/*"] --> CycleService
    Screens --> Models
    Screens --> Theme
    Screens --> Widgets
    Screens --> Data
    Screens --> Services["其他 services"]
    Screens --> Screens

    CycleService["CycleService"] --> Storage
    CycleService --> Notification
    CycleService --> WidgetCtrl["WidgetController"]
    CycleService --> Predictors["PeriodPredictor / CyclePhasePredictor"]
    CycleService --> Models
    CycleService --> Data
    CycleService --> Constants

    Predictors --> Models
    Predictors --> Constants

    Storage --> Models
    Notification --> Plugins["flutter_local_notifications / timezone"]
    WidgetCtrl --> HomeWidget["home_widget"]
    Report --> PDF["pdf / path_provider"]
    Export --> PathProvider["path_provider"]
    Report --> CycleService
    Report --> Storage
    Export --> Models
    Auth --> Storage

    Widgets["widgets/*"] --> Theme
    Widgets --> Models

    Android["Android HomeScreenWidgetProvider"] -.->|"SharedPreferences"| WidgetCtrl
```

**要点**

- `CycleService` 是唯一同时依赖存储、通知、算法、小组件与内容数据的模块，属于高耦合中心。
- `models` 与 `utils` 不反向依赖服务或 UI，可独立测试。
- 页面之间通过 `Navigator.push` 直接 import 目标页面，存在页面级耦合（见第 4 节）。

---

## 2. 文件级依赖表

### 2.1 入口与主题

| 文件 | 依赖 |
|---|---|
| `lib/main.dart` | flutter、flutter_localizations、intl、`screens/{lock,main_shell,onboarding}`、`services/{auth,cycle,storage}`、`theme/app_theme`、`widgets/app_lock_gate` |
| `lib/theme/app_theme.dart` | flutter/material |

### 2.2 模型与算法

| 文件 | 依赖 |
|---|---|
| `lib/models/cycle_models.dart` | flutter/material（仅为 `Color` / `IconData`） |
| `lib/utils/constants.dart` | 无 |
| `lib/utils/period_predictor.dart` | `dart:math`、models、constants |
| `lib/utils/cycle_phase_predictor.dart` | models |
| `lib/utils/insight_aggregator.dart` | models、constants、cycle_phase_predictor |
| `lib/utils/pin_hasher.dart` | `dart:convert`、`dart:math`、crypto、flutter/foundation |
| `lib/utils/pin_lockout.dart` | 无（纯 Duration 策略） |

### 2.3 服务

| 文件 | 依赖 |
|---|---|
| `lib/services/storage_service.dart` | `dart:convert`、flutter/foundation、hive_flutter、models、`hive_key_store` |
| `lib/services/hive_key_store.dart` | `dart:convert`、`dart:math`、cryptography、flutter_secure_storage、`pin_credential_store`、`utils/pin_hasher` |
| `lib/services/cycle_service.dart` | flutter/material、models、auth_service、storage、notification、constants、period_predictor、cycle_phase_predictor、insight_aggregator、widget_controller、phase_care_data |
| `lib/services/notification_service.dart` | flutter_local_notifications、timezone、flutter_timezone |
| `lib/services/export_service.dart` | `dart:convert`、`dart:io`、path_provider、models |
| `lib/services/report_service.dart` | `dart:io`、flutter/services、intl、pdf、path_provider、cycle_service、storage、models |
| `lib/services/widget_controller.dart` | flutter/foundation、home_widget |
| `lib/services/auth_service.dart` | storage、`hive_key_store`、`utils/pin_hasher`、`utils/pin_lockout`、`pin_credential_store` |
| `lib/services/pin_credential_store.dart` | flutter_secure_storage |

### 2.4 页面

| 文件 | 主要依赖 |
|---|---|
| `main_shell.dart` | cycle_service、storage、bottom_nav、Home/Calendar/Insights/Care/Settings |
| `home_screen.dart` | intl、models、cycle_service、storage、theme、cycle_ring、log_screen、insights_screen |
| `calendar_screen.dart` | intl、table_calendar、models、cycle_service、log_screen、theme |
| `insights_screen.dart` | fl_chart、models、cycle_service、theme |
| `care_screen.dart` | intl、models、cycle_service、theme、phase_care_data、myth_data、myth_list/detail、settings、diet、health_tips |
| `settings_screen.dart` | `dart:io`、models、auth_service、cycle_service、export_service、report_service、notification_service、storage、theme、home_widget、open_filex、about/onboarding/privacy |
| `log_screen.dart` | flutter/services、intl、models、cycle_service、storage、theme |
| `onboarding_screen.dart` | flutter/services、cycle_service、notification_service、storage、theme、lock_screen |
| `lock_screen.dart` | auth_service、hive_key_store、theme、`utils/pin_lockout`、main_shell |
| `myth_list_screen.dart` | cycle_service、theme、myth_data、myth_detail |
| `myth_detail_screen.dart` | cycle_service、theme、myth_data |
| `diet_screen.dart` | phase_care_data、cycle_service、theme |
| `health_tips_screen.dart` | theme |
| `privacy_screen.dart` / `about_screen.dart` | theme |

### 2.5 组件与内容

| 文件 | 依赖 |
|---|---|
| `lib/widgets/bottom_nav.dart` | flutter/material、theme |
| `lib/widgets/cycle_ring.dart` | `dart:math`、flutter/material、models |
| `lib/widgets/app_lock_gate.dart` | flutter/material、lock_screen、storage |
| `lib/data/phase_care_data.dart` | flutter/material、models |
| `lib/data/myth_data.dart` | 无 |

### 2.6 测试与脚本

| 文件 | 依赖 |
|---|---|
| `test/widget_test.dart` | flutter_test、`package:menstrudel/main.dart` |
| `tool/generate_icon.py` | Pillow（Python，构建期工具） |
| `android/.../HomeScreenWidgetProvider.kt` | `home_widget` Android 库、`MainActivity` |

---

## 3. 关键调用链

### 3.1 保存一条记录

```text
LogScreen._save()
  → CycleService.saveLog(DailyLog)
      → StorageService.saveLog()              写 Hive
      → CycleService.refresh()
          → StorageService.getAllLogs()
          → _derivePeriods()
          → _computePredictions()
              → PeriodPredictor.estimateNextPeriod()
              → PeriodPredictor.getCycleStats()
              → PeriodPredictor.getPeriodStats()
              → CyclePhasePredictor.predictCycle()
          → _scheduleNotifications()
              → NotificationService.scheduleXxx() × 6
          → _updateWidget()
              → WidgetController.update()
                  → HomeWidget.saveWidgetData() × 6
                  → HomeWidget.updateWidget()
          → notifyListeners()
              → 所有 ListenableBuilder rebuild
```

```mermaid
sequenceDiagram
    autonumber
    participant L as LogScreen
    participant CS as CycleService
    participant SS as StorageService
    participant PP as PeriodPredictor
    participant CP as CyclePhasePredictor
    participant NS as NotificationService
    participant WC as WidgetController
    participant UI as 所有 ListenableBuilder

    L->>CS: saveLog(DailyLog)
    CS->>SS: saveLog() 写 Hive
    CS->>SS: getAllLogs()
    SS-->>CS: DailyLog 列表
    CS->>CS: _derivePeriods()
    CS->>PP: estimateNextPeriod / getCycleStats / getPeriodStats
    PP-->>CS: 预测与统计
    CS->>CP: predictCycle()
    CP-->>CS: PredictedCycle
    CS->>NS: _scheduleNotifications()
    CS->>WC: _updateWidget()
    CS-->>UI: notifyListeners()
    UI->>CS: 读取 currentPhase / cycleDay / anomalies
```

### 3.2 设置页修改提醒

```text
SettingsScreen._buildReminderCard.onChanged
  → CycleService.updateSettings(settings)
      → StorageService.saveSettings()
      → CycleService._scheduleNotifications()
      → notifyListeners()
```

```mermaid
sequenceDiagram
    autonumber
    participant Set as SettingsScreen
    participant CS as CycleService
    participant SS as StorageService
    participant NS as NotificationService

    Set->>CS: updateSettings(settings)
    CS->>SS: saveSettings()
    CS->>NS: _scheduleNotifications()
    NS-->>CS: 6 类通知已重排 / 取消
    CS-->>Set: notifyListeners()
```

### 3.3 导出 PDF

```text
SettingsScreen._exportPdf()
  → ReportService.saveReportToFile()
      → buildPdfBytes()
          → rootBundle.load(NotoSansSC-Regular.ttf)
          → 读取 CycleService 派生数据 + StorageService 设置
          → pw.Document.save()
      → getExternalStorageDirectory() / getApplicationDocumentsDirectory()
      → File.writeAsBytes()
  → OpenFilex.open(path)
```

> PDF 生成的详细交互时序见 [03-services-and-algorithms.md](03-services-and-algorithms.md) 第 8.3 节。

### 3.4 备份恢复

```text
SettingsScreen._openBackupDialog()
  → ExportService.listBackups()
  → _restoreBackup(file)
      → ExportService.importBackup(file)       全量校验 → (settings, logs)
      → ExportService.exportBackup(..., prefix: 'pre_restore')
      → CycleService.restoreBackup(settings, logs)
          → StorageService.saveLogs(logs)      一次 putAll
          → StorageService.saveSettings(settings)
          → CycleService.refresh()             仅一次
```

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant ES as ExportService
    participant SS as StorageService
    participant CS as CycleService

    U->>Set: 选择备份文件
    Set->>ES: importBackup(file)
    alt 校验失败
        ES-->>Set: FormatException，不写数据
    else 校验通过
        ES-->>Set: (settings, logs)
        Set->>ES: exportBackup(..., prefix: pre_restore)
        Set->>CS: restoreBackup(settings, logs)
        CS->>SS: saveLogs(logs) 一次 putAll
        CS->>SS: saveSettings(settings)
        CS->>CS: refresh() 仅一次
        CS-->>Set: notifyListeners()
        Set-->>U: 显示恢复结果
    end
```

### 3.5 桌面小组件

```text
CycleService.refresh()
  → _updateWidget()
      → 计算阶段/天数/文案
      → WidgetController.update()
          → HomeWidget.saveWidgetData(...)
          → HomeWidget.updateWidget(androidName: 'HomeScreenWidgetProvider')
              → Android HomeScreenWidgetProvider.onUpdate()
                  → RemoteViews 渲染 widget_layout.xml
```

```mermaid
sequenceDiagram
    autonumber
    participant CS as CycleService
    participant WC as WidgetController
    participant HW as home_widget
    participant P as Android Provider
    participant UI as 桌面

    CS->>WC: update(current, max, large, small, date, tip)
    WC->>HW: saveWidgetData() × 6
    WC->>HW: updateWidget(androidName)
    HW->>P: onUpdate()
    P->>HW: 读取 SharedPreferences
    P->>UI: updateAppWidget(RemoteViews)
```

---

## 4. 分层约束与耦合点

### 4.1 建议保持的规则

| 规则 | 原因 |
|---|---|
| `models` 不依赖 `services` / `screens` | 保证模型可独立测试与复用 |
| `utils` 只依赖 `models` 与常量 | 预测算法保持纯函数、可单测 |
| `services` 不依赖 `screens` | 避免业务层反向依赖 UI |
| `widgets` 不直接读写存储 | 组件应通过参数与回调工作 |
| 页面不直接 `CycleService.refresh()` | 写操作已在服务内部触发刷新 |
| 新增持久化字段必须兼容旧 JSON | 用户可能从旧备份恢复 |

### 4.2 现存耦合点

| 耦合 | 位置 | 影响 |
|---|---|---|
| `CycleService` 同时负责编排、统计、通知、小组件 | `cycle_service.dart` | 改动易波及多端；后续可拆为 `PredictionService` / `WidgetSyncService` |
| `ReportService` 直接读取 `CycleService.instance` 与 `StorageService` | `report_service.dart` | 难以替换数据源；可改为传入数据快照 |
| 页面之间直接 import 并 push | `care → settings/diet/...`、`settings → onboarding/...` | 导航关系分散；可引入集中路由表 |
| `CycleRing` 硬编码阶段区间 | `cycle_ring.dart` | 与真实周期参数不一致；可改为传入 `PredictedCycle` |
| `AuthService` 每次 `new` 但内部又用 `StorageService` 单例 | 多处 | 无状态，问题不大；但 PIN 策略分散在 `AuthService` 与 `SettingsScreen._setPin` |
| 模型/枚举与 UI 文案耦合 | `models` 中的 `label/color` | 模型带展示属性，跨端/多语言扩展受限 |

> 上述耦合点的拆分顺序、验收标准与不建议事项见 [08-optimization-plan.md](08-optimization-plan.md) §3.2。

### 4.3 修改影响面速查

| 想改什么 | 必改文件 | 可能波及 |
|---|---|---|
| 新增症状 | `cycle_models.dart`（枚举） | 记录页、分析页、PDF、CSV（自动按标签文本工作） |
| 修改周期算法 | `period_predictor.dart` / `cycle_phase_predictor.dart` | 首页、日历、分析、通知、小组件、PDF |
| 新增提醒类型 | `notification_service.dart`、`cycle_models.dart`、`cycle_service.dart`、`settings_screen.dart` | 权限、通知 ID、设置 UI |
| 修改阶段文案 | `phase_care_data.dart` | 关怀页、小组件 tip、饮食页 |
| 新增科普 | `myth_data.dart` | 列表、详情、今日科普 |
| 修改存储结构 | `storage_service.dart`、模型 `fromJson` | 备份恢复、迁移、测试 |
| 修改小组件样式 | `widget_layout.xml`、`HomeScreenWidgetProvider.kt` | Dart 侧 key 约定、设置页添加逻辑 |
| 修改 PDF 版式 | `report_service.dart` | 字体、分页、颜色 |

---

## 5. 扩展点

### 5.1 新增一种症状或情绪

1. 在 `Symptom` / `Mood` 枚举中添加值、`label`、`color`；
2. 记录页自动出现新 chip（`Symptom.values` / `Mood.values` 驱动）；
3. 分析页、PDF、CSV 使用标签文本，无需额外改动；
4. 注意：历史数据若存的是旧枚举索引，`_parseTagList` 会按新枚举长度解析，**在末尾追加**最安全。

### 5.2 新增一条去谣

- 在 `myths` 追加 `Myth`，保持 `id` 唯一；列表数量与今日轮换自动生效。

### 5.3 调整预测模型

- 可替换 `PeriodPredictor` 的平均策略（如加权平均、剔除最近异常）；
- 可让 `CyclePhasePredictor` 的黄体期长度可配置；
- 保持返回类型不变，UI 无需改动；
- 为算法补充纯单元测试（无需 Hive）。

### 5.4 增加导出格式

- 在 `ExportService` 增加静态方法，复用 `_exportsDir()`；
- 在设置页增加入口；
- 若需要新依赖（如 xlsx），同步更新 `pubspec.yaml` 与本文档。

### 5.5 支持 iOS 桌面小组件

- 目前 `WidgetController` 已传 `iOSName`，但 iOS 侧无实现；
- 需要在 Xcode 工程添加 Widget Extension，并读取同一组 `UserDefaults` key；
- 保持 key 与 Android 一致，避免双端逻辑分叉。

### 5.6 引入状态管理 / 路由

- 当前为单例 + `ListenableBuilder`，页面直接 `Navigator.push`；
- 若引入 Provider / Riverpod / go_router，建议先抽象 `CycleService` 接口，避免大范围改动；
- 迁移时优先处理 `main.dart` 路由分流与 `MainShell` 的 Tab 状态。

### 5.7 数据迁移

- 当前无 schema 版本；建议在 `CycleSettings` 增加 `schemaVersion`，并在 `StorageService.init()` 后执行迁移；
- 迁移逻辑应幂等，且兼容旧 JSON 缺失字段。

### 5.8 测试策略

| 层级 | 建议 |
|---|---|
| 算法 | 对 `PeriodPredictor` / `CyclePhasePredictor` 写纯单元测试，覆盖 0/1/2/多轮、异常间隔、延迟 |
| 模型 | 测 `toJson/fromJson` 往返、旧索引兼容、缺失字段默认值 |
| 服务 | 使用临时目录 / 内存 Box 测 `StorageService`、CSV 解析、备份恢复 |
| Widget | 现有冒烟测试可扩展为“引导 → 锁屏 → 主界面”流程 |
| 原生 | 小组件需真机/模拟器手动验证，重点看 `progress` 方向与空状态 |

---

## 6. 依赖健康度小结

| 维度 | 评价 |
|---|---|
| 编译期依赖 | 清晰，无循环 import |
| 运行时耦合 | `CycleService` 偏重，是主要复杂度来源 |
| 可测试性 | 算法与模型良好；服务层因单例与 Hive 需额外隔离 |
| 可替换性 | 存储、通知、导出均集中在服务类，替换成本可控 |
| 文档一致性 | 以本 Wiki 为准；`README.md` / `overview.md` 含历史描述 |
