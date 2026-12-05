# 01 · 整体架构

## 1. 架构总览

知序是一个典型的 **Flutter 单体应用**：没有后端、没有网络层，所有能力围绕“本地数据 + 派生计算 + 原生插件”展开。代码按职责分为五层：

```mermaid
graph TD
    A["表现层<br/>lib/screens · lib/widgets"] --> B["编排层<br/>lib/services/cycle_service.dart"]
    B --> C["服务层<br/>Storage / Notification / Export / Report / Widget / Auth"]
    B --> D["领域算法<br/>lib/utils/period_predictor.dart<br/>lib/utils/cycle_phase_predictor.dart"]
    C --> E["持久化 / 系统能力<br/>Hive · 本地通知 · 文件系统 · 桌面小组件"]
    D --> F["模型层<br/>lib/models/cycle_models.dart"]
    A --> F
    A --> G["内容层<br/>lib/data/myth_data.dart<br/>lib/data/phase_care_data.dart"]
    A --> H["主题层<br/>lib/theme/app_theme.dart"]
```

| 层 | 目录 | 职责 | 是否持有状态 |
|---|---|---|---|
| 表现层 | `lib/screens/`、`lib/widgets/` | 页面布局、交互、导航 | 局部 `State`（表单、Tab、筛选） |
| 编排层 | `lib/services/cycle_service.dart` | 聚合日志、推导经期、计算预测、通知排程、小组件刷新、向 UI 广播 | **全局单一状态源**（`ChangeNotifier`） |
| 服务层 | `lib/services/` 其余文件 | 存储、通知、导入导出、PDF、小组件桥接、PIN 校验 | 基本无状态（单例或静态方法） |
| 领域算法 | `lib/utils/` | 周期统计、下次经期预测、阶段关键日推算 | 纯函数 / 静态方法 |
| 模型层 | `lib/models/cycle_models.dart` | 枚举、实体、序列化 | 不可变数据为主 |
| 内容层 | `lib/data/` | 科普条目、阶段关怀文案 | 常量数据 |

**核心特征**

- **单一状态源**：`CycleService.instance` 是唯一跨页面共享的业务状态，所有页面通过 `ListenableBuilder` 订阅。
- **派生优先**：`periods`、`prediction`、`predictedCycle`、`cycleStats`、`anomalies` 都不落库，每次 `refresh()` 从原始 `DailyLog` 重新计算，避免缓存不一致。
- **AES 加密的 JSON-in-Hive**：Hive 只作为键值容器，值统一是 `jsonEncode` 后的字符串，模型自行负责 `toJson/fromJson`；Box 使用 `HiveAesCipher` 加密，256 位数据密钥（DEK）由 `PBKDF2(PIN)` 派生的 KEK 或系统安全存储中的随机设备 KEK 通过 AES-GCM 包装。
- **离线优先**：没有 `http`、`dio`、`firebase` 等依赖；通知、PDF、备份、小组件全部本地完成。

---

## 2. 启动流程

### 2.1 时序

```mermaid
sequenceDiagram
    participant OS as 系统
    participant Main as main()
    participant KS as HiveKeyStore
    participant CS as CycleService
    participant SS as StorageService
    participant App as ZhixuApp

    OS->>Main: 启动
    Main->>Main: WidgetsFlutterBinding.ensureInitialized()
    Main->>Main: Intl.defaultLocale = 'zh_CN'
    Main->>KS: resolveUnlockMode()
    alt 已配置 PIN（mode = pin）
        Main->>App: runApp(ZhixuStartupApp)
        App->>App: LockScreen(bootstrap)
        App->>KS: unlockWithPin(pin) → DEK
        App->>CS: init()
    else 无 PIN（mode = device）
        Main->>KS: unlockWithDevice() → DEK
        Main->>CS: init()
    end
    CS->>SS: init(dataKey) → Hive.initFlutter + openBox
    CS->>CS: refresh() → 读取日志/推导/预测/排程/刷新小组件
    Main->>App: runApp(ZhixuApp)
    App->>SS: getSettings()
    App->>App: 根据 onboardingDone / hasPin 选择首页
```

> 配置 PIN 时，DEK 由 PIN 派生的 KEK 包装，必须在打开 Hive 前输入 PIN；无 PIN / 关闭 PIN 时由安全存储中的随机设备 KEK 包装，可直接打开。

### 2.2 首页路由规则

`lib/main.dart` 中的 `ZhixuApp.build()` 按顺序判断：

| 条件 | 首页 |
|---|---|
| `settings.onboardingDone == false` | `OnboardingScreen`（首次引导） |
| `onboardingDone == true` 且 `hasPin` 且未在启动页解锁 | `LockScreen`（验证或设置 PIN） |
| `onboardingDone == true` 且（无 PIN 或启动页已解锁） | `MainShell`（直接进入主界面） |

> 判断用 `hasPin`（`pinConfigured` / 旧版 `pinHash` / 旧明文 `pinCode`），而不是 `usePinLock`。启动页已解锁时通过 `ZhixuApp(startupUnlocked: true)` 跳过重复锁屏。

### 2.3 首次启动交互时序

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant App as ZhixuApp
    participant Onb as OnboardingScreen
    participant Lock as LockScreen
    participant Shell as MainShell
    participant CS as CycleService

    App->>App: getSettings()
    alt onboardingDone = false
        App->>Onb: 显示引导页
        U->>Onb: 填写周期 / 经期 / 提醒 / 昵称
        Onb->>CS: updateSettings(onboardingDone = true)
        Onb->>Lock: pushReplacement
    else onboardingDone = true 且 hasPin 且未启动解锁
        App->>Lock: 显示验证模式
    else onboardingDone = true 且无 PIN 或已启动解锁
        App->>Shell: 直接进入主界面
    end

    opt 已进入 LockScreen
        alt 首次设置 PIN
            U->>Lock: 输入 4-6 位数字 + 二次确认
            Lock->>Lock: AuthService.setPin()
        else 已有 PIN
            U->>Lock: 输入 PIN
            Lock->>Lock: AuthService.validatePin()
        else 跳过
            U->>Lock: 暂不设置
            Lock->>Lock: AuthService.disableLock()
        end
        Lock->>Shell: pushReplacement
    end
    Shell->>U: 展示今日 / 日历 / 分析 / 关怀 / 我的
```

### 2.4 页面导航结构

```mermaid
graph TD
    Splash["ZhixuApp"] --> Onboarding["OnboardingScreen"]
    Splash --> Lock["LockScreen"]
    Splash --> Shell["MainShell"]

    Onboarding -->|"pushReplacement"| Lock
    Lock -->|"pushReplacement"| Shell

    Shell --> Home["HomeScreen 今日"]
    Shell --> Cal["CalendarScreen 日历"]
    Shell --> Ins["InsightsScreen 分析"]
    Shell --> Care["CareScreen 关怀"]
    Shell --> Set["SettingsScreen 我的"]

    Home -->|"快捷记录 / 今日状态"| Log["LogScreen"]
    Cal -->|"点击 / 长按"| Log
    Care --> Myth["MythListScreen"]
    Myth --> MythDetail["MythDetailScreen"]
    Care --> Diet["DietScreen"]
    Care --> Tips["HealthTipsScreen"]
    Care -->|"提醒设置"| Set
    Set --> Privacy["PrivacyScreen"]
    Set --> About["AboutScreen"]
    Set -->|"重新引导"| Onboarding
```

`MainShell` 通过 `_screens[_index]` 直接构建当前页面，在五个页面之间切换，底部是自定义 `BottomNav`。首次进入主界面会弹出一次隐私说明对话框（`privacyAccepted` 落库后不再出现）。

---

## 3. 数据流

### 3.1 写入链路

```text
用户操作（LogScreen / 设置页）
        │
        ▼
CycleService.saveLog / updateSettings / importLogs
        │
        ▼
StorageService.saveLog / saveSettings（AES 加密 Hive Box，值为 JSON 字符串）
        │
        ▼
CycleService.refresh()
   ├─ _derivePeriods()        由 DailyLog 推导 Period 列表
   ├─ _computePredictions()   PeriodPredictor + CyclePhasePredictor
   ├─ _scheduleNotifications 依据预测与设置重排 6 类本地通知
   ├─ _updateWidget()         写入 SharedPreferences 并通知原生小组件
   └─ notifyListeners()
        │
        ▼
所有 ListenableBuilder 重新 build
```

```mermaid
flowchart TD
    A["用户操作<br/>保存记录 / 修改设置 / 导入备份"] --> B["CycleService 写方法"]
    B --> C["StorageService 写入 Hive"]
    C --> D["CycleService.refresh()"]
    D --> E["重新读取全部日志"]
    E --> F["_derivePeriods()<br/>合并连续有流量日期"]
    F --> G["_computePredictions()<br/>统计 + 下次经期 + 阶段关键日"]
    G --> H["_scheduleNotifications()<br/>6 类本地通知"]
    H --> I["_updateWidget()<br/>SharedPreferences + 原生刷新"]
    I --> J["notifyListeners()"]
    J --> K["所有 ListenableBuilder 重建"]
    G -.->|"无预测"| L["回退设置默认周期 / 经期长度"]
    L --> H
```

### 3.2 读取链路

```text
CycleService.refresh() 读取 StorageService.getAllLogs()
        │
        ├─ _analyticsLogs     过滤掉“今天之后”的日志（日历可补录未来日期，但不参与分析）
        ├─ currentPhase       当前阶段
        ├─ cycleDay           当前周期第几天
        ├─ prediction         下次经期预测（需 ≥2 轮真实经期）
        ├─ predictedCycle     本轮各阶段关键日（有 ≥1 轮经期即可用默认值生成）
        ├─ cycleStats / periodStats
        ├─ cycleLengthTrend / symptomFrequencies / moodFrequencies / painFrequencies
        ├─ weightTrend / currentBmi
        └─ anomalies          异常提醒
        │
        ▼
Home / Calendar / Insights / Care / Settings / PDF 报告
```

### 3.3 关键约束

- **未来日志不参与分析**：`_analyticsLogs` 仅保留 `date <= today` 的记录；`getLog()` 仍能读取未来日期的记录，用于编辑与展示。
- **有一轮经期即可有阶段预测**：`_computePredictions()` 在 `PeriodPredictor` 返回 `null` 时，使用设置中的 `defaultCycleLength` / `defaultPeriodLength` 生成 `PredictedCycle`，让日历首次记录后就能显示阶段；但首页 `prediction` 仍保持 `null`，诚实提示“记录两次经期后可预测”。
- **失败静默降级**：存储解析失败返回 `null` / 默认设置；导入单行失败跳过；小组件刷新异常仅 `debugPrint`，不影响主流程。

```mermaid
flowchart TD
    A["_periods 是否为空？"] -->|"是"| B["predictedCycle = null<br/>currentPhase 回退为 unknown / menstruation"]
    A -->|"否"| C["取最近 365 天 Period"]
    C --> D["PeriodPredictor.estimateNextPeriod()"]
    D --> E{"prediction != null？"}
    E -->|"是"| F["使用统计平均周期 / 经期"]
    E -->|"否"| G["使用 settings 默认值<br/>周期 clamp 21-60，经期 clamp 2-10<br/>首页 prediction 仍为 null"]
    F --> H["CyclePhasePredictor.predictCycle()"]
    G --> H
    H --> I["predictedCycle 可用于日历 / 通知 / 小组件"]
```

---

## 4. 目录结构

```text
Menstrudel_px/
├── lib/
│   ├── main.dart                      # 应用入口与首页路由
│   ├── data/
│   │   ├── myth_data.dart             # 去谣科普条目 + 今日科普索引
│   │   └── phase_care_data.dart       # 四阶段关怀文案 + 回退文案
│   ├── l10n/
│   │   ├── l10n.dart                  # 全局当前语言、resolve、tr() 取词
│   │   ├── app_strings.dart           # 合并各域词典，缺词回落中文
│   │   ├── labels.dart                # 枚举展示标签（.l10nLabel）
│   │   └── strings_*.dart             # 按功能域拆分的 en / tw 词典
│   ├── models/
│   │   └── cycle_models.dart          # 枚举、DailyLog、CycleSettings、预测/统计模型
│   ├── screens/
│   │   ├── main_shell.dart            # 五 Tab 容器
│   │   ├── home_screen.dart           # 今日
│   │   ├── calendar_screen.dart       # 日历
│   │   ├── insights_screen.dart       # 分析
│   │   ├── care_screen.dart           # 关怀
│   │   ├── settings_screen.dart       # 我的 / 设置
│   │   ├── log_screen.dart            # 记录（5 个 Tab）
│   │   ├── onboarding_screen.dart     # 首次引导
│   │   ├── lock_screen.dart           # PIN 设置 / 验证
│   │   ├── myth_list_screen.dart      # 去谣列表
│   │   ├── myth_detail_screen.dart    # 去谣详情
│   │   ├── diet_screen.dart           # 饮食建议
│   │   ├── health_tips_screen.dart    # 女生注意
│   │   ├── privacy_screen.dart        # 隐私说明
│   │   └── about_screen.dart          # 关于
│   ├── services/
│   │   ├── cycle_service.dart         # 编排层（单例 ChangeNotifier）
│   │   ├── storage_service.dart       # Hive 持久化
│   │   ├── notification_service.dart  # 本地通知
│   │   ├── export_service.dart        # CSV / JSON 备份
│   │   ├── report_service.dart        # PDF 周期报告
│   │   ├── widget_controller.dart     # 桌面小组件桥接
│   │   └── auth_service.dart          # PIN 校验
│   ├── theme/
│   │   └── app_theme.dart             # 配色与 Material 3 主题
│   ├── utils/
│   │   ├── constants.dart             # 周期有效范围常量
│   │   ├── period_predictor.dart      # 周期统计与下次经期预测
│   │   ├── cycle_phase_predictor.dart # 阶段关键日推算
│   │   └── insight_aggregator.dart    # 周期对比与症状×阶段聚合
│   └── widgets/
│       ├── bottom_nav.dart            # 自定义底部导航
│       └── cycle_ring.dart            # 周期环形绘制
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml        # 权限、Activity、小组件 receiver
│       ├── kotlin/com/px/zhixu/
│       │   ├── MainActivity.kt
│       │   └── HomeScreenWidgetProvider.kt
│       └── res/
│           ├── layout/widget_layout.xml
│           ├── xml/widget_info.xml
│           └── drawable/widget_*.xml
├── assets/
│   ├── fonts/NotoSansSC-Regular.ttf   # PDF 中文字体（唯一注册的 asset）
│   └── icon/app_icon_1024.png
├── test/widget_test.dart              # 首次启动冒烟测试
├── tool/generate_icon.py              # 图标生成脚本（Pillow）
├── screenshots/                       # README 截图
├── pubspec.yaml
├── analysis_options.yaml
├── README.md
└── overview.md                        # 历史交付说明（非当前架构文档）
```

---

## 5. 关键设计决策

| 决策 | 实现 | 影响 |
|---|---|---|
| 离线优先 | 无网络依赖；通知 / PDF / 导出 / 小组件本地完成 | 隐私强、可靠性高；无多端同步 |
| 单例 + ChangeNotifier | `CycleService.instance` | 简单直接；但全局可变状态、测试需注意单例污染 |
| 派生数据不落库 | 每次 `refresh()` 重算 | 无缓存不一致；日志量大时全量重算成本上升 |
| 加密 JSON-in-Hive | 两个 AES 字符串 Box，模型自行序列化 | 静态加密；迁移灵活；失去 Hive 类型适配器与索引能力 |
| 阶段预测基于固定黄体期 | `CyclePhasePredictor` 固定 14 天 | 简单、可解释；对不规则周期误差较大 |
| 首次记录即给阶段 | 预测不足时回退设置默认值 | 日历体验完整；首页仍诚实提示数据不足 |
| 通知时区固定 | `Asia/Shanghai` | 中文用户排程稳定；跨时区用户有偏差 |
| 原生小组件由 App 驱动刷新 | `updatePeriodMillis = 0`，`CycleService.refresh()` 时推送 | 数据实时；App 未运行时不自动更新 |
| PIN 安全存储 | `PinCredentialStore` + `flutter_secure_storage`；Hive 仅 `pinConfigured` 与失败计数 | PBKDF2-HMAC-SHA256 + 随机盐；凭据在系统安全存储；旧数据自动迁移；失败退避 + 后台重锁 |
| 多语言 | 中文原文即词典 key；`tr('中文')` 查 en / tw，缺词回落；`CycleSettings.language` 切换后重建 `MaterialApp` | 支持简中 / 繁中 / English；迁移成本低、不会出现空文案；枚举 `label` 仍作为历史数据存储 key |

---

## 6. 状态与生命周期

- `CycleService` 在 `main()` 中初始化，早于 `runApp`，因此所有页面 build 时数据已就绪。
- `_isLoading` 初始为 `true`，首次 `refresh()` 结束后置为 `false`；当前 UI 未显式使用该标志做骨架屏。
- 页面不主动调用 `refresh()`，除保存 / 删除 / 导入等写操作外，派生数据只在启动和写操作后更新。
- `MainShell` 使用 `_screens[_index]` 重建当前页，未使用 `IndexedStack`，切换 Tab 会重建页面（但业务状态在单例中，不会丢失）。
- 通知与小组件更新是 `refresh()` 的副作用，任何写操作都会顺带重排通知。
- `MaterialApp.builder` 中的 `AppLockGate` 监听 `paused` / `resumed`：离开超过 30 秒且已设置 PIN 时，在顶层叠加 `LockScreen`；解锁后移除遮罩并保留原导航栈。
- 启动时 `AuthService.reconcile()` 对齐安全存储与 Hive：迁移旧 Hive hash、清理重装残留凭据、同步 `pinConfigured`。
