# 09 · UI 升级与 AI 接入 · 架构设计与任务分解

> 增量架构文档，承接 `docs/知序-UI升级与AI接入-增量PRD.md`，未提及处沿用 `docs/wiki/` 既有架构。
> 本文只做设计，**不修改任何业务代码**。
> 图源文件：[类图](09-UI升级与AI接入-类图.mermaid) · [时序图](09-UI升级与AI接入-时序图.mermaid)

---

## 0. 本轮裁决落地总览

主理人对 PRD §5 十个待确认问题的裁决，逐条落到架构约束（下游实现必须遵守）：

| # | 裁决 | 架构落点 |
|---|---|---|
| 1 | OpenAI 兼容 Chat Completions + 可配置 BaseURL（默认 DeepSeek），用 `http` 不用 `dio` | `llm_client.dart` 定义 `LlmClient` 抽象 + `OpenAiCompatClient`，仅依赖 `http` |
| 2 | BYOK，Key 存 `flutter_secure_storage`，绝不写 Hive/备份/导出 | `ai_credential_store.dart`（仿 `PinCredentialStore`）；`CycleSettings` 只存非敏感开关/端点 |
| 3 | 授权开关持久化可撤销；每次发送前脱敏预览 + 二次确认；未授权只能本地版 | `CycleSettings.aiCloudEnabled`（默认 false）+ `AiConsentSheet` + 本地/云端双路径 |
| 4 | 默认 `ThemeMode.system`，可切 light/dark/system 并持久化；PDF 恒浅色 | `CycleSettings.themeMode`（默认 'system'）+ `AppTheme.dark` + PDF 不读主题 |
| 5 | 报告分享复用 `printing.sharePdf`，不加 `share_plus` | `ReportService.sharePdf()`，保留 `saveReportToFile()` 兜底 |
| 6 | 保守预测增强（近期加权 + 中位数/异常过滤），无 ML、无新依赖 | `period_predictor.dart` 纯 Dart 新方法 |
| 7 | 症状趋势只给「历史高发阶段提示」+ 免责声明，不诊断 | `symptom_trend.dart` 纯函数，输出预置措辞模板 |
| 8 | 每日关怀复用 09:00 通知通道，不新增推送时点 | `notification_service.scheduleDailyTip()` 文案源接入关怀内容 |
| 9 | AI 对话仅内存会话，退出清空，不落盘 | `AiSession` 仅存在于 `AIService` 单例内存，`clearSession()` 退出调用 |
| 10 | 锁屏遮罩系统返回键瑕疵本轮不纳入 | 不在文件清单与任务列表中 |

**原始用户决策**：四项新功能全做 + 深色模式与动效；云端 LLM；**严格离线优先——默认本地、用户主动授权后才联网**。这是本设计的第一约束：网络层可插拔、默认关闭，任何网络异常都优雅降级回本地版。

---

## 1. 实现方案与框架选型

### 1.1 核心挑战

| 挑战 | 应对 |
|---|---|
| **隐私边界可验证** | 脱敏做成独立纯函数模块 `ai_payload_builder.dart`（无 Flutter/Hive 依赖），白名单显式 schema，禁止整包 `toJson()`；提供单测断言黑名单字段不出现。 |
| **离线优先 + 可插拔网络** | `AIService` 默认 `aiCloudEnabled=false`；联网能力经 `LlmClient` 抽象注入，本地路径不持有 client；无网络/无 Key/失败全部回落 `local_insight.dart`。 |
| **Key 绝对不泄漏** | 独立 `AiCredentialStore` 用 `flutter_secure_storage`（key 前缀 `zhixu.ai.*`）；网络层禁用请求/响应体日志；备份/CSV/PDF 不序列化 Key，测试检索验证。 |
| **每次发送二次确认** | 授权只解锁能力，不等于放行本次请求；`AiService.buildPreview()` 产出可读预览，UI 强制 `AiConsentSheet` 确认后才调用 `send`。 |
| **深色模式不引入回归** | 优先用 `ThemeData` + `Theme.of(context)`；模型层语义色不动；提供 `AppColors.of(context)` 渐进迁移 helper，分阶段改背景/文字引用，不全量重写。 |
| **预测增强不误导** | 保留旧 `prediction` 字段与 ≥2 轮约束；增强版为并行新字段，失败静默回退；中位数 + 近期加权 + IQR 异常过滤，可解释、无黑盒。 |
| **任务规模可控** | 全部复用现有 `CycleService` / `insight_aggregator` / `phase_care_data` / `myth_data`，只做增强与新增薄层，5 个任务分组交付。 |

### 1.2 框架与库选型

| 选型 | 决策 | 理由 |
|---|---|---|
| `http` | ✅ 新增 | 只需少量 OpenAI 兼容 POST；`http` 轻量、纯 Dart、`post()` 一把梭，避免 `dio` 的拦截器/管理器体积与额外认知成本。团队裁决明确选 `http`。 |
| `dio` | ❌ 不引入 | 无多请求编排、无上传下载、无拦截器需求，属于过度选型。 |
| `share_plus` | ❌ 不引入 | `printing.sharePdf()` 已能满足系统分享，裁决 5 明确复用，避免重复依赖。 |
| `flutter_secure_storage` | ✅ 复用（已存在） | PIN 凭据已用安全存储；API Key 完全沿用 `PinCredentialStore` 的抽象 + 安全实现模式，零新依赖。 |
| 状态管理 | 沿用 `ChangeNotifier` 单例 | 不引入 Riverpod/BLoC（PRD §0.3）；`AIService` 复用相同单例风格，UI 用 `ListenableBuilder` 或直接 `setState` 订阅。 |
| 预测算法 | 纯 Dart 静态方法 | 近期加权 + 中位数 + IQR 异常过滤，无 ML、无新依赖（裁决 6）。 |
| PDF | 复用 `pdf`/`printing`，恒浅色 | 就医摘要只是新增结构化区块 + 时间范围参数，主题不介入（裁决 4/5）。 |

### 1.3 架构分层（增量）

```
表现层  screens/ai_advisor_screen · widgets/ai_consent_sheet · widgets/animations
        （新增 AI 顾问页、授权预览弹窗、统一动效；改 settings/care/main_shell/main）
   │
编排层  services/ai_service  ← 单例：授权状态 + 内存会话 + 本地/云端路由 + 降级
        services/cycle_service（增强：enhancedPrediction / symptomTrend）
   │
服务层  services/llm_client（可插拔网络，默认禁用） · services/ai_credential_store（Key）
        services/report_service（就医摘要 + sharePdf） · theme/app_theme（dark）
   │
纯函数  utils/ai_payload_builder（脱敏白名单） · utils/local_insight（离线解读）
        utils/symptom_trend（趋势提示） · utils/period_predictor（保守增强）
   │
模型层  models/cycle_models（新增结果类型 + CycleSettings 新字段，带默认值）
   │
系统层  flutter_secure_storage · http · Hive(AES) · printing · 本地通知
```

---

## 2. 完整文件列表（相对路径）

### 2.1 新增文件

| 路径 | 职责 | 关键点 |
|---|---|---|
| `lib/services/ai_service.dart` | AI 编排单例 | 授权状态、内存 `AiSession`、本地/云端路由、降级、撤销 |
| `lib/services/llm_client.dart` | LLM 网络抽象 | `LlmClient` 接口 + `OpenAiCompatClient`（http）；可注入 BaseURL/model/Key |
| `lib/services/ai_credential_store.dart` | API Key 安全存储 | 仿 `PinCredentialStore`；`read/write/delete`，key=`zhixu.ai.apiKey` |
| `lib/utils/ai_payload_builder.dart` | **脱敏纯函数** | 白名单 schema + 内置标签过滤 + 可读预览渲染；无 Flutter/Hive 依赖 |
| `lib/utils/local_insight.dart` | 本地规则解读纯函数 | 周期规律 / 症状关联 / 趋势摘要 / 科普关键词匹配 |
| `lib/utils/symptom_trend.dart` | 症状趋势提示纯函数 | 基于 `symptomPhaseStats` 输出「历史高发阶段」文案 + 免责声明 |
| `lib/screens/ai_advisor_screen.dart` | AI 顾问页 | 本地版默认、云端增强入口、问答列表、免责声明、撤销授权 |
| `lib/widgets/ai_consent_sheet.dart` | 授权 + 发送预览弹窗 | 展示 `AiPayload` 预览、二次确认、取消回本地 |
| `lib/widgets/animations.dart` | 统一动效组件 | `AppAnimations.entrance/wrapTab`，尊重 `disableAnimations` |
| `test/ai_payload_builder_test.dart` | 脱敏白名单单测 | 断言黑名单字段零命中、内置标签过滤、预览一致性 |
| `test/period_predictor_enhanced_test.dart` | 增强预测单测 | 异常值不拉偏、≥2 轮约束、旧单测不回归 |
| `test/local_insight_test.dart` | 本地解读单测 | 无网络、数据不足空态、文案无疗效承诺 |
| `test/theme_mode_test.dart` | 主题切换 widget 测试 | system/light/dark + 默认值兼容 + PDF 恒浅色 |

### 2.2 修改文件

| 路径 | 变更 |
|---|---|
| `pubspec.yaml` | `dependencies` 新增 `http: ^1.2.0`；不新增其他包 |
| `lib/models/cycle_models.dart` | 新增 `EnhancedPredictionResult`、`SymptomTrendHint`、`AiSession`/`ChatMessage`/`AiResult`；`CycleSettings` 新增 `themeMode`、`aiCloudEnabled`、`aiBaseUrl`、`aiModel`（均带默认值 + `toJson/fromJson`） |
| `lib/services/cycle_service.dart` | `_computePredictions()` 并行计算 `enhancedPrediction`，新增 `symptomTrend()` getter 与 `setThemeMode`/AI 授权转发；失败静默回退 |
| `lib/utils/period_predictor.dart` | 新增 `estimateNextPeriodEnhanced()`、`_robustAverage()` 等；保留旧方法不动 |
| `lib/services/report_service.dart` | `buildPdfBytes({range})` 增加「就医摘要」区块；新增 `sharePdf()`；PDF 恒浅色 |
| `lib/theme/app_theme.dart` | 新增深色常量、`AppTheme.dark`、`AppColors.of(context)` |
| `lib/main.dart` | 三处 `MaterialApp` 增加 `darkTheme: AppTheme.dark` + `themeMode`（经 `AppTheme.themeModeOf()` 读取） |
| `lib/screens/settings_screen.dart` | 新增主题三选、AI 授权开关 / BYOK Key 输入 / BaseURL / 撤销、报告范围选择 + 分享入口 |
| `lib/screens/care_screen.dart` | 重组每日关怀卡片流（科普/饮食/情绪调节），按阶段筛选 + 反馈 |
| `lib/screens/main_shell.dart` | Tab 切换 `AnimatedSwitcher` + AI 顾问入口 |
| `lib/services/notification_service.dart` | `scheduleDailyTip()` 文案源接入 `careFor`/`todaysMythIndex`，不新增通知 ID/时点 |
| `lib/screens/privacy_screen.dart` | 补充「AI 联网为可撤销授权、Key 自持、发送前预览」说明 |
| `test/widget_test.dart` | 冒烟测试兼容新增首页入口（按需微调，无则跳过） |

---

## 3. 数据结构与接口

### 3.1 类图（Mermaid）

```mermaid
classDiagram
    %% ===== 模型层 =====
    class CycleSettings {
        +String themeMode
        +bool aiCloudEnabled
        +String aiBaseUrl
        +String aiModel
        +Map~String,int~ mythFeedback
        +Map~String,dynamic~ toJson()
        +CycleSettings fromJson(Map json)
    }
    note for CycleSettings "新增字段均带默认值：themeMode='system', aiCloudEnabled=false,\naiBaseUrl=DeepSeek默认, aiModel='deepseek-chat'；\nKey 绝不进入本类/备份/CSV/PDF"

    class EnhancedPredictionResult {
        +DateTime estimatedStartDate
        +DateTime estimatedEndDate
        +int daysUntilDue
        +int averageCycleLength
        +int rangeStartOffset
        +int rangeEndOffset
        +String confidence
        +int basisCount
        +String explanation
    }
    class SymptomTrendHint {
        +CyclePhase phase
        +String symptomLabel
        +int days
        +int totalSymptomDays
        +String disclaimer
    }
    class AiSession {
        +List~ChatMessage~ messages
        +void add(ChatMessage msg)
        +void clear()
    }
    class ChatMessage {
        +String role
        +String content
        +DateTime at
    }
    class AiResult {
        +AiSource source
        +String text
        +String disclaimer
        +String degradedReason
        +bool isDegraded
    }
    class AiPayload {
        +int schema
        +Map cycle
        +String phase
        +List~TagCount~ symptoms
        +List~TagCount~ moods
        +List~TagCount~ pain
        +String bmiBand
        +String question
        +Map toJson()
        +String toPreviewText()
    }
    class TagCount {
        +String label
        +int days
    }

    %% ===== 服务层 =====
    class AIService {
        -AiCredentialStore _store
        -LlmClient? _client
        -AiSession _session
        -bool _cloudEnabled
        +Future~void~ init()
        +bool get cloudEnabled
        +bool get sessionActive
        +Future~bool~ isCloudReady()
        +AiPayload buildPreview(String question)
        +Future~AiResult~ ask(String question, bool confirmed)
        +Future~AiResult~ answerLocally(String question)
        +Future~void~ revokeAuthorization()
        +void clearSession()
    }
    class LlmClient {
        <<interface>>
        +Future~String~ chat(AiPayload payload, String apiKey)
    }
    class OpenAiCompatClient {
        -String baseUrl
        -String model
        -Client httpClient
        +Future~String~ chat(AiPayload payload, String apiKey)
        -Map~String,dynamic~ buildBody(AiPayload payload)
    }
    class AiCredentialStore {
        <<interface>>
        +Future~String?~ readKey()
        +Future~void~ writeKey(String key)
        +Future~void~ deleteKey()
    }
    class SecureAiCredentialStore {
        -FlutterSecureStorage _storage
        +Future~String?~ readKey()
        +Future~void~ writeKey(String key)
        +Future~void~ deleteKey()
    }
    class CycleService {
        +EnhancedPredictionResult? enhancedPrediction
        +PeriodPredictionResult? prediction
        +List~SymptomTrendHint~ symptomTrend()
        +void _computePredictions()
        +Future~void~ updateSettings(CycleSettings s)
    }
    class ReportService {
        +Future~Uint8List~ buildPdfBytes(ReportRange range)
        +Future~String~ saveReportToFile(ReportRange range)
        +Future~void~ sharePdf(ReportRange range)
        -pw_Widget buildMedicalSummary()
    }
    class AppTheme {
        +ThemeData light
        +ThemeData dark
        +ThemeMode themeModeOf(CycleSettings s)
        +ColorPalette of(BuildContext context)
    }

    %% ===== 纯函数工具 =====
    class AiPayloadBuilder {
        <<pure>>
        +AiPayload build(CycleSnapshot s, String question)
        +String preview(AiPayload p)
        -bool isBuiltinLabel(String label)
    }
    class LocalInsight {
        <<pure>>
        +String answer(CycleSnapshot s, String question)
        -String cycleNarrative(CycleSnapshot s)
        -String symptomAssociation(CycleSnapshot s)
        -String mythLookup(String question)
    }
    class SymptomTrendBuilder {
        <<pure>>
        +List~SymptomTrendHint~ build(List~PhaseSymptomStat~ stats)
    }
    class PeriodPredictor {
        <<pure>>
        +PeriodPredictionResult? estimateNextPeriod(List periods, DateTime now)
        +EnhancedPredictionResult? estimateNextPeriodEnhanced(List periods, DateTime now)
        -List~int~ _robustFilter(List~int~ lengths)
        -int _weightedMedian(List~int~ lengths)
    }

    %% ===== 关系 =====
    AIService --> AiSession : 持有(仅内存)
    AIService --> AiCredentialStore : 读写Key
    AIService --> LlmClient : 可选注入(默认null)
    AIService ..> AiPayloadBuilder : buildPreview
    AIService ..> LocalInsight : 离线降级
    AIService ..> AiResult : 产出
    LlmClient <|.. OpenAiCompatClient : 实现
    AiCredentialStore <|.. SecureAiCredentialStore : 实现
    OpenAiCompatClient ..> AiPayload : POST body
    AiService ..> CycleService : 读取快照
    CycleService --> EnhancedPredictionResult : 产出
    CycleService ..> PeriodPredictor : 调用增强
    CycleService ..> SymptomTrendBuilder : symptomTrend
    SymptomTrendBuilder ..> SymptomTrendHint : 产出
    AiPayloadBuilder ..> AiPayload : 产出
    AiPayload o-- TagCount
    AiSession o-- ChatMessage
    ReportService ..> CycleService : 只读派生数据
    AppTheme ..> CycleSettings : themeModeOf
```

### 3.2 关键接口签名

```dart
// —— 模型新增（cycle_models.dart）——
class CycleSettings {
  String themeMode;        // 'system' | 'light' | 'dark'，默认 'system'
  bool aiCloudEnabled;     // 联网授权总开关，默认 false
  String aiBaseUrl;        // 默认 'https://api.deepseek.com/v1'
  String aiModel;          // 默认 'deepseek-chat'
  // 注意：API Key 不在此类，不进 toJson/fromJson
}

class EnhancedPredictionResult {
  final DateTime estimatedStartDate, estimatedEndDate;
  final int daysUntilDue, averageCycleLength;
  final int rangeStartOffset, rangeEndOffset;  // 相对预测首日的可信区间（天）
  final String confidence;                      // 'high' | 'medium' | 'low'
  final int basisCount;                         // 参与计算的周期数
  final String explanation;                     // "根据你最近 N 次周期"
}

class AiResult {
  final AiSource source;         // local | cloud
  final String text;
  final String disclaimer;       // "AI 生成，仅供参考" 等
  final String? degradedReason;  // 降级原因（无网络/Key失效/超时…）
  bool get isDegraded => degradedReason != null;
}

// —— 服务（ai_service.dart）——
class AIService {
  static final AIService instance = AIService._();
  Future<void> init() async;                 // 读取云开关 + Key，构造/释放 client
  bool get cloudEnabled;                     // 总开关 && Key 存在
  bool get sessionActive;                    // 是否有进行中的内存会话
  Future<bool> isCloudReady() async;         // 开关+Key+网络可达性（轻量）
  AiPayload buildPreview(String question);   // 仅构建脱敏 payload，不发送
  Future<AiResult> ask(String question, {required bool confirmed});
  Future<void> revokeAuthorization() async;  // 关开关 + 删 Key + clearSession + 释放 client
  void clearSession();                       // 退出 AI 页调用
}

// —— 网络（llm_client.dart）——
abstract class LlmClient {
  Future<String> chat(AiPayload payload, String apiKey);
}
class OpenAiCompatClient implements LlmClient {
  OpenAiCompatClient({required String baseUrl, required String model, Client? httpClient});
  // POST {baseUrl}/chat/completions
  // headers: Authorization: Bearer <key>, Content-Type: application/json
  // body: {model, messages:[{role:'system',content:SYSTEM_PROMPT},{role:'user',content:payload.toJson()}], temperature:0.7}
  // 超时：connect 8s / receive 20s；网络层禁止日志 payload / key
}

// —— 脱敏纯函数（ai_payload_builder.dart）——
class AiPayloadBuilder {
  static AiPayload build(CycleSnapshot snapshot, String question);
  static String preview(AiPayload payload);   // 中文可读预览，内容与 toJson 白名单一致
  static bool isBuiltinLabel(String label);   // 仅 Mood/Symptom/PainLevel 内置 label 放行
}

// —— 预测增强（period_predictor.dart）——
static EnhancedPredictionResult? estimateNextPeriodEnhanced(List<Period> periods, DateTime now);
// ≥2 轮约束；_robustFilter 用 IQR 剔除异常；_weightedMedian 近期加权中位数

// —— 报告（report_service.dart）——
enum ReportRange { last3Cycles, last6Months, all }
static Future<Uint8List> buildPdfBytes({ReportRange range = ReportRange.all});
static Future<void> sharePdf({ReportRange range = ReportRange.all});
```

---

## 4. 程序调用流程

### 4.1 App 启动与主题初始化

```mermaid
sequenceDiagram
    autonumber
    participant OS as 系统
    participant M as main()
    participant KS as HiveKeyStore
    participant CS as CycleService
    participant SS as StorageService
    participant AT as AppTheme
    participant App as ZhixuApp

    OS->>M: 启动
    M->>M: WidgetsFlutterBinding.ensureInitialized()
    M->>KS: resolveUnlockMode()
    alt 已配置 PIN (mode=pin)
        M->>App: runApp(ZhixuStartupApp)
        App->>SS: getSettings() → themeMode (Hive 未开时返回默认 system)
        App->>AT: themeModeOf(settings)
        App->>App: MaterialApp(theme:light, darkTheme:dark, themeMode)
        Note over App,KS: 输入 PIN → unlockWithPin → DEK
        App->>CS: init()
        CS->>SS: init(dataKey) → Hive.openBox
        CS->>CS: refresh() → _computePredictions(含增强)
        App->>M: runApp(ZhixuApp(startupUnlocked:true))
    else 无 PIN (mode=device)
        M->>KS: unlockWithDevice() → DEK
        M->>CS: init()
        CS->>SS: init(dataKey) → Hive.openBox
        CS->>CS: refresh() → 派生数据(含增强预测/症状趋势)
        M->>App: runApp(ZhixuApp())
    end
    App->>AT: themeModeOf(StorageService.getSettings())
    App->>App: MaterialApp(darkTheme:AppTheme.dark, themeMode)
    App->>App: 按 onboardingDone/hasPin 选首页
    Note over App: ZhixuApp 包 ListenableBuilder(CycleService)，主题切换即时生效
```

### 4.2 AI 问答：授权 → 脱敏 → 预览 → 请求 → 降级

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant AI as AiAdvisorScreen
    participant SV as AIService
    participant PB as AiPayloadBuilder
    participant CS as CycleService
    participant CSheet as AiConsentSheet
    participant Store as AiCredentialStore
    participant LLM as OpenAiCompatClient
    participant LI as LocalInsight

    U->>AI: 输入问题并发送
    AI->>SV: ask(question, confirmed:false)
    SV->>SV: 读取 cloudEnabled (开关 && Key)
    alt 未授权 / 无 Key (默认路径)
        SV->>CS: 读取派生快照
        SV->>LI: answer(snapshot, question)
        LI-->>SV: 本地解读文本
        SV-->>AI: AiResult(source:local, disclaimer)
        AI-->>U: 显示本地答案 (零网络请求)
    else 已授权
        SV->>CS: 读取派生快照
        SV->>PB: build(snapshot, question) → 脱敏 payload
        SV-->>AI: 返回 preview(payload)
        AI->>CSheet: 展示「本次将发送的数据」+ 授权说明
        U->>CSheet: 二次确认 或 取消
        alt 取消
            CSheet-->>AI: cancelled
            SV->>LI: answer(...) 本地回退
            SV-->>AI: AiResult(local)
        else 确认
            CSheet-->>AI: confirmed
            AI->>SV: ask(question, confirmed:true)
            SV->>Store: readKey()
            SV->>LLM: chat(payload, key)
            alt 调用成功
                LLM-->>SV: 回答文本
                SV->>SV: 写入内存会话(不落盘)
                SV-->>AI: AiResult(source:cloud, disclaimer)
            else 无网络/401/超时/解析失败
                LLM-->>SV: 抛 LlmException
                SV->>SV: catch → degradedReason
                SV->>LI: answer(...) 优雅降级
                LI-->>SV: 本地解读
                SV-->>AI: AiResult(local, degradedReason)
            end
        end
    end
    AI-->>U: 显示答案 + 免责声明
    U->>AI: 退出页面
    AI->>SV: clearSession() → 内存会话清空
```

### 4.3 预测增强数据流

```mermaid
sequenceDiagram
    autonumber
    participant U as 用户
    participant LS as LogScreen
    participant CS as CycleService
    participant SS as StorageService
    participant PP as PeriodPredictor
    participant ST as SymptomTrendBuilder
    participant UI as Home/Insights

    U->>LS: 保存记录
    LS->>CS: saveLog(DailyLog)
    CS->>SS: saveLog() → Hive
    CS->>CS: refresh()
    CS->>CS: _derivePeriods() → Period 列表
    CS->>CS: _computePredictions()
    CS->>PP: estimateNextPeriod(recent, now) (旧字段, 保留)
    CS->>PP: estimateNextPeriodEnhanced(recent, now)
    PP->>PP: IQR 过滤异常 → 近期加权中位数 → 区间/置信度
    PP-->>CS: EnhancedPredictionResult (失败则 null, 静默)
    CS->>ST: build(symptomPhaseStats())
    ST-->>CS: List~SymptomTrendHint~ (历史高发阶段 + 免责声明)
    CS-->>UI: notifyListeners()
    UI->>CS: 读取 enhancedPrediction / symptomTrend()
    UI-->>U: 展示"预计 X 日(区间 ±N 天, 依据最近 K 次)"+趋势提示
    Note over CS: enhancedPrediction 为 null 时 UI 回退旧 prediction / 空态
```

### 4.4 报告导出增强（就医摘要 + 分享）

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant RS as ReportService
    participant Bundle as rootBundle
    participant CS as CycleService
    participant FS as 文件系统
    participant PR as Printing

    U->>Set: 选择范围(近3周期/近6月/全部)并导出
    Set->>RS: buildPdfBytes(range) / sharePdf(range)
    RS->>Bundle: load(NotoSansSC-Regular.ttf)
    RS->>CS: 读取周期概览/症状情绪频率/异常/时间范围统计
    RS->>RS: buildMedicalSummary() 结构化区块
    RS->>RS: A4 白底 PDF(恒浅色, 不读 themeMode)
    RS->>RS: 断言: PDF 文本无 PIN/凭据/API Key/昵称原文
    alt sharePdf
        RS->>FS: saveReportToFile(range) 落盘(兜底)
        RS->>PR: sharePdf(path)
        PR-->>U: 系统分享目标
        Note over PR,FS: 无分享目标时回退 SnackBar 显示路径
    else 仅保存
        RS->>FS: 写入 Documents/luna/menstrudel/*.pdf
        FS-->>Set: 绝对路径
        Set-->>U: SnackBar(打开/路径)
    end
```

---

## 5. 有序任务列表（按依赖顺序）

> 5 个任务，粒度适合工程师批量实现；T02/T04/T05 仅依赖 T01，可并行推进。

### T01 · 基础设施与主题底座 · P0
- **源文件**：`pubspec.yaml`、`lib/main.dart`、`lib/theme/app_theme.dart`、`lib/models/cycle_models.dart`、`lib/widgets/animations.dart`
- **依赖**：无
- **内容**：
  1. `pubspec.yaml` 加 `http: ^1.2.0`（不加其他包）。
  2. `cycle_models.dart` 新增 `EnhancedPredictionResult`/`SymptomTrendHint`/`ChatMessage`/`AiSession`/`AiResult`/`AiSource`；`CycleSettings` 加 `themeMode`/`aiCloudEnabled`/`aiBaseUrl`/`aiModel` 四个字段，`toJson/fromJson` 全部带默认值（`themeMode='system'`、`aiCloudEnabled=false`）。
  3. `app_theme.dart` 新增深色常量、`AppTheme.dark`、`AppTheme.themeModeOf(settings)`、`AppColors.of(context)`。
  4. `main.dart` 三处 `MaterialApp` 接 `darkTheme`/`themeMode`，`ZhixuApp` 包 `ListenableBuilder(CycleService.instance)` 使主题即时生效。
  5. `widgets/animations.dart` 统一 `entrance`/`wrapTab`，尊重 `MediaQuery.disableAnimationsOf`。

### T02 · AI 核心服务层（可测试纯逻辑） · P0
- **源文件**：`lib/services/ai_credential_store.dart`、`lib/services/llm_client.dart`、`lib/utils/ai_payload_builder.dart`、`lib/utils/local_insight.dart`、`lib/services/ai_service.dart`
- **依赖**：T01
- **内容**：
  1. `AiCredentialStore` 抽象 + `SecureAiCredentialStore`（`flutter_secure_storage`，key `zhixu.ai.apiKey`）。
  2. `LlmClient` 抽象 + `OpenAiCompatClient`（`http` POST `/chat/completions`，Bearer Key、超时、无 payload/key 日志）。
  3. `ai_payload_builder.dart` 纯函数：白名单 schema、`isBuiltinLabel` 过滤自定义标签、`preview()` 渲染。
  4. `local_insight.dart` 纯函数：周期规律/症状关联/趋势摘要/科普关键词匹配，数据不足空态。
  5. `AIService` 单例：授权状态、内存会话、`buildPreview`/`ask`/`answerLocally`/`revokeAuthorization`/`clearSession`，全链路 catch 降级。

### T03 · AI 顾问 UI + 授权/Key/主题设置 · P0
- **源文件**：`lib/screens/ai_advisor_screen.dart`、`lib/widgets/ai_consent_sheet.dart`、`lib/screens/main_shell.dart`、`lib/screens/settings_screen.dart`、`lib/screens/privacy_screen.dart`
- **依赖**：T01、T02
- **内容**：
  1. `AiAdvisorScreen`：本地版默认、云端增强入口、问答列表、免责声明、退出 `clearSession()`。
  2. `AiConsentSheet`：授权说明 + `AiPayload` 预览 + 二次确认/取消；未确认绝不发送。
  3. `MainShell` Tab 切换 `AnimatedSwitcher` + AI 顾问入口。
  4. `SettingsScreen`：主题三选、AI 授权开关、BYOK Key 输入（不回显明文）、BaseURL/model、撤销授权、报告范围选择 + 分享入口。
  5. `PrivacyScreen` 补充联网授权说明。

### T04 · 预测增强与症状趋势 · P0
- **源文件**：`lib/utils/period_predictor.dart`、`lib/utils/symptom_trend.dart`、`lib/services/cycle_service.dart`、`test/period_predictor_enhanced_test.dart`
- **依赖**：T01
- **内容**：
  1. `period_predictor.dart` 新增 `estimateNextPeriodEnhanced`（IQR 异常过滤 + 近期加权中位数 + 区间/置信度），旧方法保持不动。
  2. `symptom_trend.dart` 输出「历史高发阶段提示」+ 免责声明，数据不足空态。
  3. `CycleService._computePredictions()` 并行计算 `enhancedPrediction` 与 `symptomTrend()`，失败静默回退旧 `prediction`。
  4. 单测：异常值不拉偏、≥2 轮约束、旧测试不回归。

### T05 · 报告导出增强 + 每日关怀 + 颜色迁移 + 回归 · P1
- **源文件**：`lib/services/report_service.dart`、`lib/screens/care_screen.dart`、`lib/services/notification_service.dart`、`lib/screens/settings_screen.dart`、`test/ai_payload_builder_test.dart`、`test/local_insight_test.dart`、`test/theme_mode_test.dart`
- **依赖**：T01
- **内容**：
  1. `ReportService`：就医摘要区块、`ReportRange` 时间范围、`sharePdf()`（复用 `printing.sharePdf`，保留路径兜底），PDF 恒浅色且无敏感字段。
  2. `CareScreen` 关怀卡片流（科普/饮食/情绪调节），按阶段筛选 + 复用 `mythFeedback` 反馈。
  3. `notification_service.scheduleDailyTip()` 文案源接入 `careFor`/`todaysMythIndex`，不新增 ID/时点。
  4. 硬编码颜色渐进迁移（见 §7.2 策略），五个主 Tab 深色对比度达标。
  5. 单测：脱敏白名单零命中、本地解读无疗效承诺、主题切换与 PDF 恒浅色。

### 5.6 任务依赖图

```mermaid
graph LR
    T01[T01 基础设施与主题底座] --> T02[T02 AI 核心服务层]
    T01 --> T03[T03 AI 顾问 UI + 设置]
    T01 --> T04[T04 预测增强与症状趋势]
    T01 --> T05[T05 报告/关怀/颜色迁移/回归]
    T02 --> T03
```

---

## 6. 依赖包列表（pubspec 变更）

```yaml
dependencies:
  # ... 现有依赖保持不变 ...
  http: ^1.2.0        # 新增：OpenAI 兼容 Chat Completions 轻量请求（裁决 1）
```

- **新增**：`http: ^1.2.0`（唯一新增依赖）。
- **不新增**：`dio`（裁决 1 排除）、`share_plus`（裁决 5 排除）。
- **复用**：`flutter_secure_storage ^9.2.4`（Key）、`pdf ^3.11.0` + `printing ^5.13.0`（报告 + 分享）、`crypto`/`cryptography`（既有，本轮不动）。
- **dev_dependencies**：无新增，沿用 `flutter_test`、`flutter_lints`。

---

## 7. 共享知识（跨文件约定）

### 7.1 脱敏白名单 / 黑名单实现约定
- **唯一出口**：所有联网 payload 必须经 `AiPayloadBuilder.build()` 产出 `AiPayload`，禁止在任何 UI/服务里手工拼装发送体。
- **白名单字段**（仅这些可发送）：周期聚合值（平均/最长/最短周期、平均经期、周期数，**不含任何日期**）；症状/情绪/痛感频率（`label` + `days`，**label 必须是内置枚举 label**）；当前阶段枚举 key；BMI **区间分类**（非数值）；用户当次问题文本。
- **黑名单（绝不上传）**：PIN/salt/hash/DEK/KEK/任何凭据；API Key（仅作请求头发往用户指定服务商）；`DailyLog` 逐日记录（`note`、精确体重、具体日期）；昵称；**自定义情绪/症状标签原文**；备份/CSV/PDF 全文；设备标识/推送 token/埋点。
- **内置标签过滤**：`isBuiltinLabel()` 遍历 `Mood.values`/`Symptom.values`/`PainLevel.values` 的 `label`，仅命中放行；自定义标签一律丢弃。
- **预览一致性**：`preview()` 展示的内容必须与 `toJson()` 白名单完全一致，UI 预览即实际发送的 payload。
- **可测试性**：`ai_payload_builder.dart` 不 import `flutter/*`、不 import Hive，纯 Dart，便于单测断言黑名单字段零命中。

### 7.2 Theme 颜色获取约定（深色迁移策略，避免全量重写）
- **优先顺序**：① `Theme.of(context).colorScheme` / `.scaffoldBackgroundColor` / `.cardColor` / `.textTheme` → ② `AppColors.of(context)`（context 感知 helper）→ ③ 语义色 `AppColors.rosePrimary` 等 const 保留。
- **分阶段迁移**：
  - P0（必做）：显式写 `AppColors.bgPage` 作 Scaffold/Container 背景 → 改 `Theme.of(context).scaffoldBackgroundColor`；`AppColors.bgCard` → `Theme.of(context).cardColor`。正文/次要文字若已用 `textTheme`（未写死 color）自动适配。
  - P1：语义色作为**文字**出现在深底对比不足时，改用深色变体常量；作为图表/标签/图标色保留原值。
  - P2：`lock_screen`/`onboarding_screen` 渐变背景提供深色渐变常量。
- **不动模型层**：`FlowRate/PainLevel/Mood/Symptom/CyclePhase/BmiResult.color` 与 `careDimensions` 作为语义色保留，避免为深色模式大规模重写模型层。
- **PDF 恒浅色**：`report_service.dart` 的 `PdfColor` 固定，不读 `themeMode`（裁决 4）。
- **主题即时生效**：主题状态存 `CycleSettings.themeMode`，`ZhixuApp` 订阅 `CycleService`，`updateSettings()` → `notifyListeners()` → rebuild → `themeMode` 更新。启动解锁页 Hive 未开时 `getSettings()` 返回默认值（`system`），安全不报错。

### 7.3 错误处理与降级约定
- **绝不因网络不可用让 App 崩溃/空白**：`AIService.ask()`、`OpenAiCompatClient.chat()` 全链路 `try/catch`，异常转 `AiResult(isDegraded:true, degradedReason, source:local)`。
- **降级统一回落本地版**：无网络、Key 缺失/失效、401/403、超时、JSON 解析失败 → 一律 `LocalInsight.answer()` + 明确原因提示。
- **Prompt 约束**：云端 system prompt 要求「仅基于给定脱敏数据、非医疗诊断、使用温和措辞、不臆造具体日期」，回答附「AI 生成，仅供参考」免责声明。
- **静默失败保留**：预测增强失败回退旧 `prediction`；存储解析失败返回默认值（沿用现有约定）。

### 7.4 API Key 与授权存储约定
- Key 仅存 `flutter_secure_storage`，key = `zhixu.ai.apiKey`；**绝不写入** Hive / 备份 JSON / CSV / PDF / 日志 / UI 回显（输入用 obscured 文本框）。
- `CycleSettings` 只存非敏感项：`aiCloudEnabled`（默认 false）、`aiBaseUrl`、`aiModel`、`themeMode`；这些可进备份（无 Key）。
- **有效联网条件**：`aiCloudEnabled == true && Key 非空`。撤销 = `aiCloudEnabled=false` + `deleteKey()` + `clearSession()` + 释放 client；撤销后立即回本地版。
- **每次发送都需二次确认**：授权只解锁能力，不代替单次发送确认；`confirmed:false` 时 `ask()` 只产出预览、绝不发请求。
- **测试守门**：`ai_payload_builder_test.dart` 与报告测试需断言备份/CSV/PDF 文本中检索不到 Key/PIN/凭据。

### 7.5 网络协议约定（OpenAI 兼容）
- `POST {aiBaseUrl}/chat/completions`，`Authorization: Bearer <apiKey>`，`Content-Type: application/json`。
- body：`{model, messages:[{role:'system', content:SYSTEM_PROMPT},{role:'user', content: payload.toJson()}], temperature:0.7}`。
- 默认 `aiBaseUrl='https://api.deepseek.com/v1'`、`aiModel='deepseek-chat'`；设置页可切换到任意兼容端点（如混元）。
- 超时：connect 8s / receive 20s；网络层**禁止** `debugPrint` 请求/响应 body 与 Key。

### 7.6 症状趋势与免责声明约定
- 趋势输出仅限「历史高发阶段提示」（如「过去记录中，黄体期头痛出现较多」），**不做诊断式断言**、不预测具体日期（裁决 7）。
- 所有 AI/趋势文案附免责声明：「基于历史记录的趋势，非医学预测；如有不适请咨询医生」。
- 内容文案库（科普/关怀）保持非诊断措辞，禁用「治好/一定/根治」等疗效承诺。

### 7.7 CycleSettings 新字段兼容约定
- 四个新字段在构造函数与 `fromJson` 均给默认值；旧备份恢复后 `themeMode` 回落 `system`、`aiCloudEnabled` 回落 `false`，不覆盖 PIN（沿用 `restoreBackup` 保留本机 PIN 的约定）。

---

## 8. 待明确事项（不阻塞开工，建议工程师按默认假设实现）

| # | 事项 | 默认假设 |
|---|---|---|
| 1 | 默认 LLM model id | `deepseek-chat`；设置页可改，混元等端点由用户自行填写兼容路径 |
| 2 | 是否需要「保存对话」开关 | 裁决 9 不落盘，本轮**不做**；若后续要加需重评隐私边界 |
| 3 | 状态栏/导航栏图标随主题变色 | 本轮只保证 MaterialApp 主题与页面对比度；系统栏适配按 Android 默认行为，如需精细控制另立 P2 |
| 4 | AI 联网功能的隐私政策文案更新 | 由 `PrivacyScreen` 补一段说明；是否需外部合规审阅由产品侧确认 |
| 5 | 关怀卡片反馈是否纳入统计 | 复用 `mythFeedback` 模式仅做「有用/没用」记录，不参与 AI payload（反馈属用户偏好，非白名单字段） |

> 以上均有可执行默认值，工程师无需等待即可按假设推进；如需调整仅改常量/文案，不影响架构骨架。

---

## 附：图源文件

- 类图：`docs/wiki/09-UI升级与AI接入-类图.mermaid`
- 时序图：`docs/wiki/09-UI升级与AI接入-时序图.mermaid`（含启动与主题、AI 问答降级、预测增强、报告导出四张图）
