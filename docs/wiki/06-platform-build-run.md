# 06 · 平台、构建与运行

本章说明环境要求、常用命令、Android 原生集成、依赖清单、权限与已知限制。

---

## 1. 环境要求

| 项 | 要求 |
|---|---|
| Flutter | 3.50.1（`pubspec.yaml` 要求 Dart SDK `^3.11.5`） |
| Dart | 3.14（随 Flutter 3.50.1） |
| Android | `compileSdk` / `targetSdk` 36、`minSdk` 24（Flutter 3.50 默认）；本机已验证 Android SDK 37 |
| JDK | **21**（推荐；Flutter `jdk-dir` 指向 `D:\JDK21`；字节码目标仍为 17） |
| Gradle | 9.5.0（`gradle-wrapper.properties`） |
| AGP | 9.3.1（`settings.gradle.kts`） |
| Kotlin | 2.4.20（KGP） |
| 其他平台 | iOS / Web / Windows / macOS / Linux 工程目录齐全，但原生小组件仅 Android 实现 |

> Flutter 3.50 要求 Gradle ≥ 9.3.1、AGP ≥ 9.1.1；本项目已对齐模板推荐值。Android Studio 自带 JBR 25 可能导致旧 Gradle 报 `Unsupported class file major version`，建议用 `flutter config --jdk-dir="D:\JDK21"` 固定 JDK 21。

---

## 2. 安装、运行、测试、构建

```bash
# 安装依赖
flutter pub get

# 运行（首次启动进入引导页）
flutter run

# 指定设备
flutter devices
flutter run -d <device-id>

# 静态分析
flutter analyze

# 测试
flutter test

# 构建 Android 发布包
flutter build apk --release
# 或 App Bundle
flutter build appbundle --release

# 清理构建产物
flutter clean
flutter pub get
```

```mermaid
flowchart TD
    A["flutter pub get"] --> B{"要做什么？"}
    B -->|"本地调试"| C["flutter run -d DEVICE_ID"]
    B -->|"检查质量"| D["flutter analyze / flutter test"]
    B -->|"发布 Android"| E["flutter build apk --release"]
    E --> F{"android/key.properties 存在？"}
    F -->|"是"| G["release 签名（v1 + v2）"]
    F -->|"否"| H["回退 debug 签名"]
    C --> I["安装到设备并启动"]
    G --> I
    H --> I
    I --> J["首次：引导页 → PIN → 主界面<br/>之后：PIN 解锁 → 主界面"]
```

### 2.1 运行注意事项

- 首次启动会依次经过：引导页 → 设置 PIN / 跳过 → 主界面；之后若已设置 PIN，启动时先显示 PIN 解锁页，解包 Hive 数据密钥后再进入主界面。
- 原生插件（`flutter_local_notifications`、`home_widget`、`flutter_secure_storage`、`open_filex`、`path_provider`）改动后必须**冷启动**，热重载不会重新注册插件。
- 若 `flutter build` 报 Gradle/Java 版本不兼容，先执行 `flutter config --jdk-dir="D:\JDK21"`，再运行 `flutter doctor -v` 确认 `Java binary` 已切换到 JDK 21。
- Gradle wrapper 使用官方 `gradle-9.5.0-all.zip`；国内网络下载失败时可改用已缓存的发行版或镜像，但版本需保持 ≥ 9.5.0。
- 通知需要在系统中授予权限；Android 13+ 依赖 `POST_NOTIFICATIONS`。
- 桌面小组件需在「我的 → 桌面小组件」点击添加，或在桌面长按手动添加。
- 若使用模拟器，`open_filex` 可能找不到 PDF 阅读器，此时设置页会提示文件路径。

```mermaid
sequenceDiagram
    autonumber
    actor Dev as 开发者
    participant CLI as flutter CLI
    participant Gradle as Gradle
    participant Device as Android 设备
    participant Act as MainActivity
    participant Engine as FlutterEngine
    participant Reg as GeneratedPluginRegistrant

    Dev->>CLI: flutter run
    CLI->>Gradle: 编译 Dart / 打包 APK
    Gradle-->>CLI: APK
    CLI->>Device: 安装并启动
    Device->>Act: 创建 Activity
    Act->>Engine: 启动 Flutter 引擎
    Engine->>Reg: 注册原生插件（通知 / 小组件 / 文件）
    Engine->>Engine: 执行 main()
    Engine->>Engine: CycleService.init() + runApp
```

### 2.2 测试

文件：[test/widget_test.dart](../../test/widget_test.dart)

```dart
testWidgets('App boots and shows onboarding on first launch', (tester) async {
  await tester.pumpWidget(const ZhixuApp());
  await tester.pumpAndSettle();
  expect(find.text('欢迎使用 知序'), findsOneWidget);
});
```

- 测试直接构建 `ZhixuApp`，**不调用** `main()` 与 `CycleService.init()`；`StorageService.getSettings()` 在 Box 未初始化时返回默认设置，因此进入引导页。
- 若要测试业务逻辑，建议直接对 `PeriodPredictor` / `CyclePhasePredictor` 写纯单元测试，避免单例与 Hive 依赖。

### 2.3 静态检查

- `analysis_options.yaml` 引入 `package:flutter_lints/flutter.yaml`，未额外关闭规则。
- 历史交付记录称 `dart analyze` 为 0 issue；提交前建议重新执行 `flutter analyze`。

---

## 3. Android 工程配置

### 3.1 基本信息

| 项 | 值 |
|---|---|
| applicationId / namespace | `com.px.zhixu` |
| `android:allowBackup` | `false`，避免加密凭据随系统备份恢复到新设备后无法解密 |
| Gradle / AGP / Kotlin | 9.5.0 / 9.3.1 / 2.4.20 |
| JDK | 21（Flutter `jdk-dir` 固定为 `D:\JDK21`） |
| Gradle 兼容开关 | `android.newDsl=false`、`android.builtInKotlin=false`；应用模块不再显式应用 `kotlin-android`，由 Flutter Gradle 插件处理 |
| Kotlin 增量编译 | `kotlin.incremental=false`，规避 Windows 下 `home_widget` 增量缓存无法关闭的问题 |
| `MainActivity` | `com.px.zhixu.MainActivity`，继承 `FlutterActivity`，`singleTop` |
| 启动主题 | `@style/LaunchTheme` → `NormalTheme` |
| Java / Kotlin | Java 17 |
| 脱糖 | `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")` |
| release 混淆 | `isMinifyEnabled = false`，`isShrinkResources = false` |
| 签名 | 读取 `android/key.properties`；不存在时回退 debug 签名 |

> 关闭 R8 的原因写在 `android/app/build.gradle.kts` 注释中：Flutter 引擎引用 play-core 动态功能类，工程未引入该依赖，开启 minify 会触发 R8 full mode 报错。Dart 代码由 Flutter 工具链单独编译，不受影响。

### 3.2 清单权限与组件

文件：[android/app/src/main/AndroidManifest.xml](../../android/app/src/main/AndroidManifest.xml)

| 项 | 说明 |
|---|---|
| `POST_NOTIFICATIONS` | Android 13+ 通知权限 |
| `USE_BIOMETRIC` | 生物识别解锁（系统指纹 / 面容） |
| `INTERNET` | WebDAV 云同步（仅用户手动上传 / 恢复时发起请求） |
| `MainActivity` intent-filter | `MAIN` / `LAUNCHER`，以及 `es.antonborri.home_widget.action.LAUNCH`（小组件点击回到 App） |
| `HomeScreenWidgetProvider` receiver | `exported=true`，监听 `APPWIDGET_UPDATE`，meta-data 指向 `@xml/widget_info` |
| `queries` | `PROCESS_TEXT`（Flutter 文本处理插件） |

主清单**声明**了 `INTERNET` 权限，仅用于两处用户主动触发的联网能力：AI 顾问（BYOK，默认关闭）与 WebDAV 云同步（手动上传 / 恢复）。不存在后台自动联网或数据上报。

### 3.3 签名配置

```kotlin
val keyPropsFile = rootProject.file("key.properties")
// 存在则加载 storeFile / storePassword / keyAlias / keyPassword
// release 时启用 v1 + v2 签名
```

- `key.properties` 已被 `.gitignore` 排除。
- 缺少文件时使用 debug 签名，便于 CI / 本地直接构建。

```mermaid
flowchart TD
    A["构建 release"] --> B{"android/key.properties 是否存在？"}
    B -->|"是"| C["读取 storeFile / storePassword / keyAlias / keyPassword"]
    C --> D["启用 v1 + v2 签名"]
    B -->|"否"| E["使用 debug 签名"]
    D --> F["关闭 R8 minify / shrinkResources"]
    E --> F
    F --> G["输出 APK / AAB"]
```

---

## 4. Android 桌面小组件

### 4.1 Dart 侧

`CycleService._updateWidget()` 计算数据 → `WidgetController.update()`：

| SharedPreferences key | 类型 | 含义 |
|---|---|---|
| `widget_current_value` | int | 当前值（经期第几天或倒计时天数） |
| `widget_max_value` | int | 环形最大值（经期长度或周期长度） |
| `widget_large_text` | String | 环内大字 |
| `widget_small_text` | String | 环内小字 |
| `prediction_date` | String | 环下方日期 / 状态文案 |
| `widget_tip` | String | 阶段关怀一句话 |

随后调用 `HomeWidget.updateWidget(androidName: 'HomeScreenWidgetProvider')`。

### 4.2 原生侧

文件：[HomeScreenWidgetProvider.kt](../../android/app/src/main/kotlin/com/px/zhixu/HomeScreenWidgetProvider.kt)

- 继承 `HomeWidgetProvider`，在 `onUpdate` 中读取上述 key。
- 写入 `RemoteViews`：大字、小字、进度条、日期、tip。
- **进度条方向**：`progress = (maxValue - currentValue).coerceIn(0, maxValue)`。因此倒计时场景下，随着天数减少，圆环逐步填满；经期场景下，随着经期天数增加，圆环逐步减少。
- `prediction_date` / `widget_tip` 为空时设为 `GONE`。
- 点击整个组件通过 `HomeWidgetLaunchIntent.getActivity(..., Uri.parse("menstrudel://widget/home"))` 回到 `MainActivity`。

### 4.3 布局与配置

| 文件 | 说明 |
|---|---|
| `res/layout/widget_layout.xml` | 横向布局：左侧 120dp 圆环（ProgressBar + 大字/小字），右侧 tip 与日期 |
| `res/xml/widget_info.xml` | `minWidth=320dp`、`minHeight=160dp`、目标 4×3 单元格、`updatePeriodMillis=0`、可横竖缩放 |
| `res/drawable/widget_circle_progress.xml` | 环形进度 drawable |
| `res/drawable/widget_ring_track.xml` | 环形轨道 |
| `res/drawable/widget_background.xml` | 组件背景 |
| `res/drawable/widget_text_scrim.xml` | 文本遮罩（备用） |

**`updatePeriodMillis = 0`** 表示系统不会周期性唤醒组件；组件只在 App 调用更新、系统重绘（如重启、主题变化）时刷新。这是“App 驱动”的设计，避免后台耗电。

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant Set as SettingsScreen
    participant HW as home_widget
    participant Launcher as 系统桌面
    participant P as HomeScreenWidgetProvider
    participant SP as SharedPreferences

    U->>Set: 点击「添加到主屏幕」
    Set->>HW: requestPinWidget(androidName)
    HW->>Launcher: 发送固定小组件请求
    Launcher-->>U: 弹出添加确认
    U->>Launcher: 确认添加
    Launcher->>P: 触发 APPWIDGET_UPDATE
    P->>SP: 读取 widget_current_value / max / text / tip
    P->>P: 渲染 widget_layout.xml
    P-->>Launcher: RemoteViews
    Launcher-->>U: 桌面显示周期环形组件
```

---

## 5. 资源文件

| 路径 | 用途 | 是否注册 |
|---|---|---|
| `assets/fonts/NotoSansSC-Regular.ttf` | PDF 中文字体 | ✅ `pubspec.yaml` assets |
| `assets/fonts/NotoSansSC-Regular.otf` | 同字体的 OTF 版本 | ❌ 未注册，代码未引用 |
| `assets/icon/app_icon_1024.png` | 启动图标源图 | ✅ `flutter_launcher_icons` 配置 |
| `screenshots/*.png` | README 截图 | 文档用途 |
| `tool/generate_icon.py` | Pillow 图标生成脚本 | 开发工具 |

- 应用内正文使用系统字体，`AppTheme` 配置了 `Roboto / Noto Sans SC / PingFang SC / Microsoft YaHei` 回退链，避免 CJK 标点缺字形警告。
- PDF 必须使用嵌入字体，不能依赖系统字体。

---

## 6. 依赖清单

### 6.1 运行时依赖

| 包 | 版本约束 | 用途 | 主要使用位置 |
|---|---|---|---|
| `flutter` | SDK | UI 框架 | 全局 |
| `flutter_localizations` | SDK | 中 / 繁 / 英三语言 Material 组件本地化 | `main.dart` || `cupertino_icons` | `^1.0.8` | iOS 风格图标 | 未显式使用（模板保留） |
| `hive` / `hive_flutter` | `^2.2.3` / `^1.1.0` | 旧版数据迁移来源（一次性读取后删除 Box） | `StorageService._migrateHive` |
| `sqflite_sqlcipher` | `^3.4.1` | SQLCipher 加密 SQLite（日志 / 设置） | `lib/services/secure_store.dart` |
| `table_calendar` | `^3.0.9` | 月历视图 | `CalendarScreen` |
| `fl_chart` | `^0.68.0` | 折线图 / 柱状图 | `InsightsScreen` |
| `intl` | `^0.20.2` | 日期格式化、中文 locale | 全页面 |
| `crypto` | `^3.0.7` | PIN 的 PBKDF2-HMAC-SHA256 派生 | `lib/utils/pin_hasher.dart` |
| `cryptography` | `^2.7.0` | AES-GCM 包装 / 解包 Hive 数据密钥 | `lib/services/hive_key_store.dart` |
| `flutter_secure_storage` | `^9.2.4` | PIN 凭据、失败退避与 Hive 密钥安全存储 | `pin_credential_store.dart`、`hive_key_store.dart` |
| `local_auth` | `^3.0.2` | 系统指纹 / 面容验证（生物识别解锁） | `lib/services/biometric_service.dart` |
| `path_provider` | `^2.1.3` | 外部/文档目录 | `ExportService`、`ReportService` |
| `flutter_local_notifications` | `^17.2.0` | 本地通知 | `NotificationService` |
| `timezone` | `^0.9.2` | 时区排程 | `NotificationService` |
| `flutter_timezone` | `^5.1.0` | 读取设备时区，失败时回退 `Asia/Shanghai` | `NotificationService` |
| `home_widget` | `^0.9.3` | 桌面小组件桥接 | `WidgetController`、`SettingsScreen` |
| `pdf` | `^3.11.0` | PDF 生成 | `ReportService` |
| `printing` | `^5.13.0` | 声明但**当前未 import** | 无 |
| `open_filex` | `^4.7.0` | 打开生成的 PDF | `SettingsScreen` |
| `http` | `^1.2.0` | AI Chat Completions 与 WebDAV 请求 | `ai_service.dart`、`webdav_service.dart` |

### 6.2 开发依赖

| 包 | 版本约束 | 用途 |
|---|---|---|
| `flutter_test` | SDK | Widget / 单元测试 |
| `flutter_lints` | `^6.0.0` | lint 规则 |
| `flutter_launcher_icons` | `^0.14.3` | 多平台启动图标生成 |

### 6.3 依赖使用提示

- `printing` 与 `cupertino_icons` 当前没有实际代码引用，可在确认无需求后移除，减小体积与审计面。
- `open_filex` 依赖原生注册，首次安装后需冷启动才能调用。
- 多语言：`MaterialApp.supportedLocales` 为 `zh_CN` / `zh_TW` / `en`；语言值存于 `CycleSettings.language`，默认 `zh`；`system` 时按系统语言解析，设置页切换后即时重建并重排通知。
- `Intl.defaultLocale` 随语言切换（`zh_CN` / `zh_TW` / `en_US`），日期与数字格式同步变化。
- `home_widget` 的 Android 名称必须与 `AndroidManifest.xml` 中的 receiver 类名完全一致（`HomeScreenWidgetProvider`）。

---

## 7. 隐私与数据位置

| 数据 | 位置 |
|---|---|
| 每日记录 / 用户设置 / 收藏 / 反馈 / PIN 标记 | SQLCipher 加密 SQLite：`<文档目录>/zhixu_secure.db`（应用私有目录） |
| Hive 数据密钥（DEK） | 由 PIN 派生 KEK 或设备 KEK 通过 AES-GCM 包装后存于系统安全存储；同时作为 SQLCipher 密码 |
| Hive 设备 KEK / 包装配置 | 系统安全存储：`zhixu.hive.deviceKek`、`zhixu.hive.vault` |
| 生物识别 DEK 副本 | 系统安全存储：`zhixu.hive.biometric`（设备 KEK 包装，开启生物识别时写入） |
| WebDAV 密码 / 同步密码 | 系统安全存储：`zhixu.webdav.password` / `zhixu.webdav.syncPassword`，不进入设置与备份 |
| PIN salt / hash / version | 同上系统安全存储，与 Hive 密钥分开 |
| PIN 失败次数 / 锁定截止 | 同上系统安全存储（`zhixu.pin.failedAttempts` / `zhixu.pin.lockedUntil`） |
| CSV 导出 | `<外部存储或文档目录>/Documents/luna/menstrudel/zhixu_*.csv` |
| JSON 备份 | 同目录 `zhixu_backup_*.json`；恢复前自动生成 `pre_restore_*.json` |
| 加密备份 | 同目录 `zhixu_backup_enc_*.zhixu`；AES-256-GCM + PBKDF2 密码派生，文件内无明文 |
| WebDAV 云端文件 | 用户自建服务器上的 `zhixu_sync.zhixu`；内容为同一套 AES-256-GCM 加密备份，仅手动上传 / 恢复 |
| PDF 报告 | 同目录 `Zhixu_周期报告_*.pdf` |
| 小组件数据 | Android SharedPreferences（由 `home_widget` 管理） |

- 没有账号、没有服务端、不做后台网络请求；仅 AI 顾问（默认关闭、BYOK）与 WebDAV 云同步（手动触发）会在用户主动操作时联网。
- 生物识别（可选）：使用 `local_auth` 调起系统指纹 / 面容；开启时把 DEK 用设备 KEK 再包一份存入 `zhixu.hive.biometric`，验证成功后解包。PIN 始终兜底，关闭生物识别会删除该副本；生物特征不会离开设备。
- PIN 使用 PBKDF2-HMAC-SHA256 + 16 字节随机盐哈希，凭据保存在系统安全存储，不写入 Hive / 备份。
- 数据使用 SQLCipher（`sqflite_sqlcipher`）加密落盘：`zhixu_secure.db` 的密码由 Hive 数据密钥（DEK）派生；DEK 仍由 PIN 派生 KEK 或随机设备 KEK 通过 AES-GCM 包装后保存在系统安全存储，PIN / 生物识别的解锁体系不变。
- 首次启动自动迁移旧版 Hive：明文 `dailyLogs` / `settings` 先读、加密 `dailyLogsEnc` / `settingsEnc` 覆盖；成功后删除旧 Box 并写入 `meta.hive_migrated`，之后不再初始化 Hive。迁移失败会保留旧 Box 并进入启动错误页，避免静默丢数据。
- JSON / CSV 导出文件仍为明文，由用户自行管理；备份中不包含 PIN 凭据。
- 设置页「清空全部数据」会删除记录与设置、取消通知并重置小组件。
- 卸载应用会清除 Hive 数据与 SharedPreferences；导出文件若在外部存储可能保留，需用户自行删除。

---

## 8. 已知差异与限制

以下为**代码现状**与文档/历史说明不一致或值得注意的点，便于后续维护时决策。对应的修复建议、优先级与验收标准见 [08-optimization-plan.md](08-optimization-plan.md)。



### 8.1 `README.md` 与代码的差异

| README 描述 | 代码现状 |
|---|---|
| “支持面容 / 指纹 + 数字密码双模式” | 已实现：PIN 为主，生物识别可选（`local_auth`），PIN 始终兜底 |
| 技术栈列出 `local_auth` | 已加入 `local_auth ^3.0.2`，Android 使用 `FlutterFragmentActivity` + `USE_BIOMETRIC`，iOS 配置 `NSFaceIDUsageDescription` |
| “无联网权限” | 主清单已声明 `INTERNET`，但只服务于用户主动触发的 AI 顾问与 WebDAV 云同步；无后台联网 |

### 8.2 声明但未使用的依赖

- `printing`：未 import；PDF 通过写文件 + `open_filex` 打开。
- `cupertino_icons`：模板保留，代码未直接引用。

### 8.3 功能与实现细节

| 项 | 说明 |
|---|---|
| Android 13 通知权限 | 已实现：`requestPermission()` 在 Android 上检查 `areNotificationsEnabled()` 并调用 `requestNotificationsPermission()`；仍缺少“被拒绝后跳转系统设置”的引导。 |
| PIN 安全 | PBKDF2-HMAC-SHA256 + 随机盐；凭据与失败退避保存在系统安全存储，Hive 只保留 `pinConfigured`；Hive 数据密钥由 PIN 派生 KEK 包装，启动需先输入 PIN；修改 / 关闭 PIN 需验证当前 PIN。 |
| 生物识别解锁 | 仅已设置 PIN 时可开启；需设备支持并已录入；DEK 以设备 KEK 再包一份存安全存储，系统验证通过后解包；关闭 PIN / 清空数据会同步删除副本；`reconcileBiometric()` 在启动时清理失效副本。 |
| 后台锁定阈值 | 固定为离开 30 秒后锁定，暂不可配置；只监听 `paused` / `resumed`。 |
| PIN 迁移 | 旧安装中的 Hive `pinSalt/pinHash` 会在启动 `reconcile()` 时迁移到系统安全存储；更早的明文 `pinCode` 在首次验证成功后迁移，并清空 Hive 凭据。旧 `zhixu.hive.key` 会按是否存在 PIN 凭据迁移为 PIN / 设备包装；设备包装 + PIN 凭据会写入待迁移标记，下次启动要求 PIN 后完成迁移。 |
| 小组件刷新 | `updatePeriodMillis = 0`，App 不运行时不更新；跨天倒计时可能滞后到下次打开 App。 |
| 小组件进度方向 | 原生 `progress = max - current`，与 Dart 侧“当前值/最大值”的直觉相反，修改时需同时调整两端。 |
| 环形图阶段区间 | `CycleRing` 内部硬编码 5/13/16 天，与用户实际周期/经期长度无关。 |
| 未来日志 | 可记录、可查看，但不参与统计与预测。 |
| 数据清空 | 已实现：设置页「清空全部数据」会删除日志与设置、取消通知、重置小组件并回到引导页。 |
| 备份恢复 | JSON 备份带 `schemaVersion`；导入先全量校验，再 `putAll` 写入，恢复前自动生成 `pre_restore` 备份。 |
| 时间范围 | 分析页“全部”最多回溯 365 天；“本周期”最多 180 天。 |
| 单例测试 | `CycleService` / `StorageService` 为单例，单元测试需注意状态隔离。 |
| home_widget 与 Built-in Kotlin | `home_widget 0.9.3` 仍会应用 KGP，Flutter 3.50 构建会给出“未来将失败”的警告；升级到支持 Built-in Kotlin 的版本可消除。 |

### 8.4 历史文档

- `overview.md` 是过去的交付说明，包含已变更的实现（例如已删除的 `_seedIfEmpty` 自动播种）。以本 Wiki 与代码为准。

---

## 9. 常见问题排查

| 现象 | 可能原因 | 处理 |
|---|---|---|
| 首次启动仍是引导页 | `onboardingDone` 未写入 / 清除了数据 | 完成引导，或检查 Hive `settingsEnc` |
| 升级后看不到旧数据 | 旧 Hive Box 迁移失败或安全存储密钥异常 | 查看日志“旧 Hive 数据迁移失败”；旧 `dailyLogs` / `settings` 会保留，重启重试 |
| 锁屏无法进入 | PIN 输入错误、长度不足或连续失败锁定 | 至少 4 位；锁定后等待 30 秒–15 分钟；已设置 PIN 时数据密钥由 PIN 派生 KEK 包装，忘记 PIN 只能清除应用数据 |
| 启动卡在解锁页 | 已配置 PIN 但密钥包装 / 凭据不一致 | 先用正确 PIN 尝试解锁；无法解锁时只能清除应用数据（本地无 PIN 找回机制） |
| 收不到通知 | 系统权限未授予 / 时间已过 / 时区不符 | 检查通知权限、提醒开关、预测日期 |
| 桌面小组件不更新 | App 未执行刷新 / 系统限制后台 | 打开 App 触发 `refresh()`，或重新添加组件 |
| PDF 打不开 | 设备无阅读器 / 原生插件未注册 | 冷启动；按提示路径用文件管理器打开 |
| 导出失败 | 外部存储不可用 | 代码会回退应用文档目录；检查剩余空间 |
| 中文 PDF 乱码/崩溃 | 字体未注册或使用了非 CJK 字体 | 确认 `assets/fonts/NotoSansSC-Regular.ttf` 已打包，主题四个字重都指向该字体 |
| `dart analyze` 报 lint | 新增代码不符合 `flutter_lints` | 按提示修复，避免全局关闭规则 |
| Gradle 构建报 Java 版本不兼容 | Flutter 默认使用 Android Studio JBR 25，Gradle 版本过低 | `flutter config --jdk-dir="D:\JDK21"`，再用 `flutter doctor -v` 确认 |
| Gradle wrapper 下载 zip 损坏 | 代理/网络中断，`.part` 为空或 zip 不完整 | 清理对应 `~/.gradle/wrapper/dists` 目录，使用镜像或已有 `.ok` 缓存 |
| Kotlin 增量缓存无法关闭 | Windows 文件锁 / 旧缓存 | `kotlin.incremental=false`、`gradlew --stop`、`flutter clean` 后重建 |
| 设置页刷屏 ListTile 背景/水波纹不可见 | `ListTile` 外层是带背景色的 `DecoratedBox` | 用 `Material` 包裹设置分组，提供最近 Material 祖先 |
