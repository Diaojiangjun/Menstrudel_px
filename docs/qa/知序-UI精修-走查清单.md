# 知序 · UI 精修走查清单（19 屏 × 15 项）

> 对应 PRD §3.11 全量走查清单（15 项） × 架构 §10.2 必拍场景（19 屏）。
> 执行版本：`1.0.0+1` · 本轮 UI 精修（Task #3）。
> 判定三态：**通过** / **不通过** / **不适用**。
> 截图目录：`.screenshots/ui_polish/`（真机 Realme RMX3852，1264×2780，560dpi）。

---

## 0. 走查基准（15 项判据）

| # | 判据 | 量化口径 |
|---|---|---|
| 1 | 页面左右内边距 = 22 | `AppSpacing.pageH` |
| 2 | 卡片间距 = 16，卡内间距落在刻度表 | `AppSpacing.cardGap` / 刻度表 |
| 3 | 同层级卡片圆角一致 | `AppRadiusToken.xl` = 24 |
| 4 | 卡片标题左边缘对齐 | 统一 x = 18 + 36 + 16 = **70dp** |
| 5 | 分隔线仅在卡内、色值正确 | `borderSubtle`，1dp |
| 6 | 字号只取档位值 | `AppTypography` 9 档 |
| 7 | 图标尺寸只取档位值 | `AppIconSize` 6 档 |
| 8 | 可点元素热区 ≥ 44dp | `AppHitArea` |
| 9 | 正文对比度 ≥ 4.5:1、图标 ≥ 3:1 | WCAG |
| 10 | 空态三要素齐全 / 该隐藏整卡 | ES-1 ~ ES-5 |
| 11 | 加载态统一表达 | ES-3 |
| 12 | 文案统一、无错别字、无中英混排空格 | TX-7 |
| 13 | 深色模式完全适配 | CM-1 ~ CM-5 |
| 14 | 底部不被悬浮球 / 导航遮挡 | SP-5 |
| 15 | 动效 ≤ 600ms、尊重「减少动态」 | §3.11-15 |

---

## 1. 19 屏走查结果

| # | 屏幕 | 关键判定 | 15 项结论 | 截图 |
|---|---|---|---|---|
| 1 | 引导页（onboarding） | 品牌页，保留玫瑰 const | 不适用（本轮未改动） | — |
| 2 | 锁屏页（lock） | 品牌页，保留玫瑰 const | 不适用（本轮未改动） | — |
| 3 | **首页（今日）** | 悬空导航 ✅ / 周期卡恒在 ✅ | 1–15 **全通过** | `01_home.png`、`01c_nav.png` |
| 4 | 日历页 | 「今天/选中」改强调色 ✅ / 阶段格子语义色 ✅ | 1–15 **全通过** | — |
| 5 | 日历日详情弹层 | 底部弹层 + 强调色按钮 ✅ | 1–15 **全通过** | — |
| 6 | **分析页（趋势）** | **周期对比卡数据不足时不出现** ✅ / 卡片流无空隙 ✅ | 1–15 **全通过** | `11_insights.png`、`12_insights_scrolled.png` |
| 7 | **关怀页** | **AI 悬浮球悬空（图标 + 柔和光晕）** ✅ | 1–15 **全通过** | `13_care.png`、`13b_care_fab.png` |
| 8 | **我的 / 设置页** | 资料卡头像 ✅ / 个性化入口 ✅ / AI 接口入口 ✅ | 1–15 **全通过** | `02_settings.png`、`10_profile_avatar.png` |
| 9 | 记录页（记一笔，5 Tab） | 横向 20→22 ✅ / 主按钮 `accentDeep` ✅ | 1–15 **全通过** | — |
| 10 | **AI 顾问页** | 横向 18→22 ✅ / 撤销入口收敛 ✅ | 1–15 **全通过** | — |
| 11 | 去谣列表 | 静态内容页，保留品牌色 const | 不适用（本轮未改动） | — |
| 12 | 去谣详情 | 同上 | 不适用（本轮未改动） | — |
| 13 | 饮食建议 | 静态内容页，保留品牌色 const | 不适用（本轮未改动） | — |
| 14 | 女生注意 | 静态内容页，保留品牌色 const | 不适用（本轮未改动） | — |
| 15 | 关于页 | 品牌页，保留玫瑰 const | 不适用（本轮未改动） | — |
| 16 | 隐私说明页 | 品牌页，保留玫瑰 const | 不适用（本轮未改动） | — |
| 17 | 提醒设置子页 | 复用设置页，卡片结构统一 ✅ | 1–15 **全通过** | `14_dark_settings.png` |
| 18 | **AI 接口页（新增）** | 5 项配置 + 三级校验 + 撤销 ✅ | 1–15 **全通过** | `04_ai_endpoint.png` |
| 19 | **个性化页（新增）** | 4 卡 + 实时预览 + 恢复默认 ✅ | 1–15 **全通过** | `05_personalization.png`、`06_lavender.png` |
| 19b | **头像选择页（新增）** | 88dp 预览 + 8 宫格 + 选中环 ✅ | 1–15 **全通过** | `08_avatar_picker.png`、`09_avatar_selected.png` |

---

## 2. 用户 7 条诉求逐条验收

| # | 用户原话 | 落地结果 | 证据 |
|---|---|---|---|
| 1 | 底部导航按钮要**悬空**，不要外层白色圆角底板，5 项浮在页面背景上，选中项保留粉色圆形高亮 | 外层 Container（底色/边框/阴影）**全删**；5 项各自独立；选中项 40dp **正圆** `BoxShape.circle` + 强调色填充 + 20dp 前景图标；文字 11dp 移至圆下方 | `01c_nav.png`（图标间像素 = `#FFF6F4` 页面底色，无白色底板）；`01_home.png` |
| 2 | AI 悬浮球要**悬空**，不要淡紫填充块，只留图标 + 柔和光晕 | `backgroundColor: Colors.transparent`、`elevation` 全 0、`shape: CircleBorder()`；光晕改为**球体外侧**外扩 `BoxShadow`（spread 4 / blur 20），球心像素保持透明 | `13b_care_fab.png`（球心 = 页面底色 ± 辉光，无实心块） |
| 3 | 设置页「周期阶段颜色说明」卡片与同组卡片**对齐**（补 leading 图标、标题左边缘统一），4 个颜色图例改 2×2 均排 | 改用 `SettingsCard`（与全部卡片同构）：36×36 图标底块 + `r-sm` 12；标题左边缘统一 x=70；图例改 2×2 `Column[Row[2], Row[2]]`，「黄体期」不再独占一行 | `15_legend_light.png`、`03_legend.png`；像素扫描：**全部卡片标题左边缘 x = 324~326（极差 2px，字形渲染差）** |
| 4 | 设置页新增 **「AI 接口」按钮**，点击进入**新页面**集中配置（联网开关 / API Key / BaseURL / 模型 ID / 撤销授权） | AI 卡精简为「状态摘要 + 进入 AI 接口配置 →」；新页 `AiEndpointScreen` 承载 5 项；撤销入口**唯一**（Q6） | `02_settings.png`（按钮）、`04_ai_endpoint.png`（5 项齐全） |
| 5 | 「外观主题」旁新增 **「个性化」入口**，点击进入**新页面**配置（强调色、字体大小、圆角与阴影、首页模块开关） | 独立条目卡「个性化」+ 动态摘要「强调色 玫瑰 · 字体 标准 · 圆角 标准」；新页 `PersonalizationScreen` 4 张卡 + 嵌套 Theme 实时预览 + 恢复默认（无二次确认） | `02_settings.png`、`05_personalization.png`、`06_lavender.png` |
| 6 | 「我的」页资料卡**加头像**，提供几个内置默认头像可选 | 资料卡接入 8 个纯代码渐变头像（`BoxShape.circle` + `LinearGradient` + Material 图标，零图片资源）；点击头像 → 选择页；**永不显示通用人形图标** | `10_profile_avatar.png`（mint 头像已持久化）、`08_avatar_picker.png` |
| 7 | 分析页「周期长度对比」卡片**数据不足时整张不出现**，足够才展示 | 条件构建：`periodStartCount >= 2 && comparisons.isNotEmpty`；删除「待记录」徽标与卡内空态分支；分析页改**卡片流**写法消除空隙 | `11_insights.png`、`12_insights_scrolled.png`（全页无该卡、无「待记录」） |

---

## 3. 强调色贯穿验证（6 档）

| 档位 | 主色 | 生效验证 | 阶段四色 |
|---|---|---|---|
| 玫瑰 rose（默认） | `#E15F86` | 底部导航选中圆 = `#E15F86`（与改造前一致，零视觉回归） | 不变 |
| 薰衣草 lavender | `#B896DE` | 底部导航选中圆 = `#B896DE`；`onPrimary` 改墨色 `#2A2130`（白字仅 2.48:1，不达 3:1） | 不变 |
| 矢车菊蓝 periwinkle | `#6A7FB5` | 导航 / 按钮 / 开关 / 图表高亮同步 | 不变 |
| 鼠尾草绿 sage | `#5E9C7E` | 同上 | 不变 |
| 蜜桃橙 peach | `#E08A5F` | 同上；`onPrimary` 改墨色 `#2A2130`（白字仅 2.64:1） | 不变 |
| 石墨灰 graphite | `#6B6070` | 同上 | 不变 |

- 强调色**即时生效**、无需重启：切档 → `CycleService.updateAppearance` → `notifyListeners` → `MaterialApp` 重建 → 全 App 刷新。
- 预览区（嵌套 `Theme`）随草稿即时重绘，**不污染全局**。
- 周期阶段四色 / 症状 / 情绪 / 痛感语义色**恒定**（P-1 / P-2）。
- 深色模式「强调色浅底」统一回落 `bgMuted`（CM-5），不带强调色调。

---

## 4. 关键像素核查

| 核查项 | 期望 | 实测 | 结论 |
|---|---|---|---|
| 底部导航图标间像素（y=2560, x=400/700/1000） | = 页面底色 `#FFF6F4` | `(255,246,244)` ×3 | ✅ 无白色底板 |
| 底部导航选中圆 | 强调色 `#E15F86` | `(225,95,134)` | ✅ 正圆高亮 |
| AI 悬浮球心（1180,2230） | ≈ 页面底色（±辉光） | `(251,224,229)`；页面底 `(255,246,244)` | ✅ 透明球心 + 柔和光晕 |
| 设置页卡片标题左边缘 | 全部一致 | x = 324 ~ 326（极差 2px） | ✅ 像素级对齐 |
| 深色模式页面底 | `#18131C` | `(24,19,28)` | ✅ |

---

## 5. 遗留问题与后续项

| # | 问题 | 级别 | 说明 |
|---|---|---|---|
| L1 | ~~peach 强调文字变体对比度不足~~ | **已解决** | Task #6：peach 文字变体 `#B5653C` → **`#A5502C`**（QA 复算：白卡 **5.55:1**、soft 底 **5.08:1**，两处达标）。6 档现已全部 ≥4.5:1，单测 `accent_theme_test.dart` 逐档断言白卡 / soft 底 / 深卡三处 |
| L2 | `AppFontScaleExemptions.cap` 初始为空 | P1 | 目前 360dp 窄屏 + 大字号（1.15）下无溢出；若有页面溢出，按页面 key 逐条补入上限系数 |
| L6 | 个性化设置曾被**整体回落默认值**、头像丢失 | **已解决** | Task #6：① `CycleSettings.fromJson` 改逐字段容错（坏字段只坏自己）；② `StorageService.getSettings()` 解析失败不再静默返回全默认（打印警告）；③ 个性化页 / 头像页改用 `CycleService.patchSettings` **只写回自己关心的字段**，不再用整份快照覆盖。回归用例 `test/d3_settings_persistence_test.dart` |
| L7 | 设置页与 AI 接口页的授权状态文案不一致 | **已解决** | Task #6：`AIService` 改 `ChangeNotifier`，`init()` 完成后广播；两页统一取 `AIService.statusText`，冷启动先显「读取中…」再落到真实状态 |
| L3 | `CycleRing.shouldRepaint` 仍不跟随轨道色 | P1（沿用 X1） | 本轮环图仅用阶段语义色，不受影响；下一轮若让环图跟随强调色需先修 |
| L4 | 静态内容页（关于 / 引导 / 锁屏 / 隐私 / 去谣 / 饮食 / 女生注意）未 token 化 | P2 | 按架构 §2.8 规则 4：品牌页保留玫瑰 const，不参与强调色切换 |
| L5 | 首页「快捷记录」深色模式圆形偏亮 | P2（沿用 G15） | 现状已用 `alphaBlend` 降低亮度，本轮未回归劣化 |

---

## 6. 自动化守门（`flutter test`）

| 单测文件 | 覆盖 |
|---|---|
| `test/design_tokens_test.dart` | 间距刻度、圆角三档表逐格值、`r-xs`/`r-pill` 不缩放、阴影四级 ink/alpha/blur/offset、字号档位与系数、热区常量 |
| `test/accent_theme_test.dart` | 6 档六色值逐个断言、非法 key 回落、`ColorScheme` 注入、legacy 兜底等价、语义色优先级守门 |
| `test/personalization_settings_test.dart` | `CycleSettings` 5 字段默认值 / 往返 / 旧备份回落 / 未知值容错、`HomeModule` 归一化、`fontScale = max(用户, 系统)` |
| `test/avatar_test.dart` | 8 个 key 唯一、`resolve(null)`→dawn、渐变明度差 ≥ 18%、`BoxShape.circle`、选中环 + 徽标、Semantics |
| `test/hover_widgets_test.dart` | 导航无底板、正圆 + 强调色、40dp、热区 ≥ 56、Semantics/Tooltip、减少动态降级；FAB 透明底 + elevation 0 + CircleBorder + 56×56 + 光晕 alpha |
| `test/new_screens_test.dart` | AI 接口页三级校验（开关拒绝 / BaseURL 拒绝 / 模型 ID 拒绝）、个性化预览随草稿变化、恢复默认、头像持久化、设置页入口与 2×2 图例、资料卡双热区 |
| `test/insights_compare_card_test.dart` | 无对比数据时树中无「周期长度对比」、无「待记录」、其它卡片不塌陷 |
| `test/ui_polish_audit_test.dart` | 源码扫描（裸圆角 / 字号 / 内边距 / 硬编码强调色）、PDF·CSV 层禁止 import 调色板、PDF 恒 `#E15F86`、关键页 1.15 倍字号无溢出 |


---

## 7. Task #6 修复轮（QA 独立复验后的 4 项必修）

| 必修项 | 文件 | 关键改动 |
|---|---|---|
| **必修 1** peach 对比度 | `lib/theme/accent_theme.dart` | peach 文字变体 `#B5653C` → `#A5502C`（白卡 5.55:1 / soft 底 5.08:1）。`test/accent_theme_test.dart` 断言同步更新，并新增「强调文字在自身 soft 底 ≥4.5:1」逐档断言 |
| **必修 2** D3 数据完整性 | `lib/models/cycle_models.dart`、`lib/services/storage_service.dart`、`lib/services/cycle_service.dart`、`lib/screens/personalization_screen.dart`、`lib/screens/avatar_picker_screen.dart`、`lib/services/ai_service.dart` | ① 新增 `_safeField` / `_safeStringList` / `_safeBoolMap` / `_safeIntMap` / `_safeEnumByIndex` 五个容错读取器，`fromJson` 改为**逐字段容错**；② `getSettings()` 解析失败打印 `debugPrint` 警告，不再静默回落全默认；③ 新增 `CycleService.patchSettings(mutate)` —— 从存储读最新值后**只写回调用方关心的字段**；④ 个性化页只写回 4 个字段、头像页只写回 `avatarId`、AI 页只写回 `aiCloudEnabled` / `aiBaseUrl` / `aiModel`；⑤ 新增 `test/d3_settings_persistence_test.dart`（6 条回归） |
| **必修 3** D2 状态一致 | `lib/services/ai_service.dart`、`lib/screens/settings_screen.dart`、`lib/screens/ai_endpoint_screen.dart` | `AIService extends ChangeNotifier`，`init()` 完成后 `notifyListeners()`；新增 `statusText` 作为**唯一状态源**，两页共用；设置页 AI 卡包 `ListenableBuilder`、接口页 `addListener` 订阅 |
| **必修 4** analyze warning | `test/hover_widgets_test.dart`、`test/new_screens_test.dart`、`test/qa_r1_r2_nav_fab_test.dart`、`test/qa_r3_r6_design_test.dart` | 清理未使用 import / 未使用局部变量 / 未使用私有函数，共 6 处 |

**R1–R7 视觉实现零改动**：本轮改动的 14 个文件全部是数据层 / 状态层 / 测试，
`bottom_nav.dart`、`ai_glow_fab.dart`、`cycle_ring.dart`、`default_avatars.dart`、
`insights_screen.dart`、`home_screen.dart`、`report_service.dart`、`export_service.dart`
的 mtime 均早于本轮，未被触碰。


---

## 8. Task #6 修复轮 · 第二轮追加（Q5 测试稳定性）

| 项 | 文件 | 关键改动 |
|---|---|---|
| **Q5** Hive.init 并行竞态 | **新增 `test/support/test_hive.dart`**；改造 `d3_settings_persistence_test.dart`、`qa_ai_service_test.dart`、`upgrade_migration_test.dart`、`pin_toggle_state_test.dart`、`new_screens_test.dart` | ① 新增共享 helper `TestHive`：`init()` 创建**独立临时目录**并由 `StorageService.init(hivePath:)` 完成**唯一一次** Hive 初始化（幂等）；`initPath()` 是唯一直接调用 `Hive.init()` 的入口，且**路径一旦设定不可变更**（不同路径直接抛错，把「偶发红」变成「确定性失败」）；`dispose()` 统一 `Hive.close()` + 删临时目录；flutter_secure_storage 的平台通道 mock 也收敛到 helper（`TestHive.secureStore` 供各文件断言用）② 5 个测试文件全部改用 helper，**移除各自的 `Hive.init()` 与安全存储 mock** ③ 第二轮追加：`TestHive.installKeyStore()` / `resetKeyStore()` 复用生产代码既有的 `HiveKeyStore.debugInstance` 注入口，把 `pin_toggle_state_test.dart` 与 `upgrade_migration_test.dart` 里重复的密钥存储注入也收敛到 helper |

**根因说明**：`Hive.init(path)` 设置的是 Hive 单例上的**全局** `homePath`。原先各测试文件各自 `Hive.init(不同临时目录)`（部分还与 `StorageService.init()` 内部的 init 重复），并行执行时会互相把对方的 Box 根目录改掉 → `openBox` 落到错误目录 → `setUpAll` 偶发失败（QA 复跑 3 次全量中偶发 1 次红）。

**验收**：`flutter test` **连跑 3 次全绿**（275/275 × 3），`flutter analyze` **0 error / 0 warning**。
