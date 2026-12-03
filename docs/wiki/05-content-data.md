# 05 · 内容数据

知序的内容型数据与代码分离，集中在 `lib/data/`，另有少量文案内嵌在服务与页面中。本章说明数据组织方式、现有内容规模与维护方式。

---

## 1. 去谣科普库 `myth_data.dart`

文件：[lib/data/myth_data.dart](../../lib/data/myth_data.dart)

### 1.1 数据结构

```dart
class Myth {
  final String id;        // 稳定标识，用于收藏/反馈
  final String category;  // 饮食 / 运动 / 生活 / 生理
  final String myth;      // 常见说法（误区）
  final String truth;     // 事实
  final String reason;    // 一句话原理
  final String source;    // 来源标注
}
```

- 全部条目存放在顶层 `const List<Myth> myths` 中，当前共 **22 条**。
- `id` 必须唯一且稳定：`favoriteMythIds` 与 `mythFeedback` 都以它为键持久化；修改 `id` 会导致已有收藏/反馈失联。

### 1.2 分类分布

`List<String> get mythCategories => myths.map((m) => m.category).toSet().toList();`

按首次出现顺序得到分类：

| 分类 | 数量 | 示例条目 |
|---|---|---|
| 生活 | 5 | 经期洗头、经期同房、游泳、泡澡、喝酒暖身 |
| 饮食 | 9 | 冰饮痛经、吃辣、咖啡、巧克力、红糖水、水果海鲜、大补、豆制品、浓茶 |
| 运动 | 1 | 经期必须卧床 |
| 生理 | 7 | 月经同步、排毒、28 天正常、PMS、经期怀孕、痛经忍忍、初潮停止长高 |

> `mythCategories` 当前未被页面直接使用；列表页按全量展示，详情页显示单条分类。

### 1.3 今日科普索引

```dart
int todaysMythIndex(DateTime day) {
  final seed = day.year * 1000 + day.month * 31 + day.day;
  return seed % myths.length;
}
```

- 同一天始终返回同一条，跨天轮换。
- 采用简单取模，不保证严格均匀分布，但足够稳定。
- 被 `CareScreen._todayMythCard` 使用。

```mermaid
flowchart TD
    A["today = CycleService.today"] --> B["seed = year*1000 + month*31 + day"]
    B --> C["index = seed % myths.length"]
    C --> D["myth = myths[index]"]
    D --> E["CareScreen 今日去谣卡片"]
    E --> F["点击「看真相」→ MythDetailScreen"]
```

### 1.4 内容定位

- 全部为通用健康科普，非医疗诊断。
- `source` 为概括性标注（如 ACOG、Mayo Clinic、教材、综合科普），不是逐条文献引用。
- 页面底部统一提示“科普内容仅供了解，不构成医疗建议”。

### 1.5 新增条目步骤

1. 在 `myths` 列表末尾追加 `Myth(...)`；
2. 确保 `id` 唯一、`category` 使用既有四类之一（或新增分类并在 UI 中确认展示空间）；
3. 同步检查 `MythListScreen` 的数量文案（使用 `myths.length`，自动更新）；
4. 若新增分类，确认列表/详情页的分类标签样式仍可容纳。

---

## 2. 阶段关怀 `phase_care_data.dart`

文件：[lib/data/phase_care_data.dart](../../lib/data/phase_care_data.dart)

### 2.1 数据结构

```dart
class PhaseCare {
  final String diet;       // 饮食
  final String exercise;   // 运动
  final String mood;       // 情绪
  final String sleep;      // 睡眠
  final String highlight;  // 一句话关怀（首页/小组件/关怀页顶部）
}
```

### 2.2 阶段映射

`const Map<CyclePhase, PhaseCare> phaseCareMap` 覆盖四个阶段：

| 阶段 | 主题 | highlight |
|---|---|---|
| `menstruation` 经期 | 补铁蛋白、舒缓运动、允许低落、保暖睡眠 | 身体在“大扫除”，好好休息比什么都重要。 |
| `follicular` 卵泡期 | 均衡营养、有氧力量、情绪平稳、规律作息 | 元气恢复期的好时候，动起来更有劲。 |
| `ovulation` 排卵日 | 锌/维 E、强度训练、自信精力、规律睡眠 | 一个月里状态最“顶”的几天，好好利用。 |
| `luteal` 黄体期 | 控糖控盐补镁、中等有氧、接纳 PMS、少咖啡因 | PMS 高发期，对自己温柔一点不是矫情。 |

### 2.3 回退

```dart
const PhaseCare fallbackCare = PhaseCare( ... 通用建议 ... );
PhaseCare careFor(CyclePhase phase) => phaseCareMap[phase] ?? fallbackCare;
```

- `fertileWindow`、`late`、`unknown` 共用 `fallbackCare`。
- `CareScreen`、`DietScreen`、`CycleService._updateWidget()` 都通过 `careFor()` 取文案。

```mermaid
flowchart TD
    A["currentPhase"] --> B{"phaseCareMap 是否包含该阶段？"}
    B -->|"经期 / 卵泡期 / 排卵日 / 黄体期"| C["返回对应 PhaseCare"]
    B -->|"易孕期 / 延迟 / 未知"| D["返回 fallbackCare"]
    C --> E["关怀页四维建议 + highlight"]
    D --> E
    E --> F["桌面小组件 tip 取 highlight"]
```

### 2.4 展示顺序与配色

```dart
const List<(String, IconData, Color)> careDimensions = [
  ('饮食', Icons.restaurant_outlined, Color(0xFFE15F86)),
  ('运动', Icons.directions_run_outlined, Color(0xFF7FB79A)),
  ('情绪', Icons.psychology_outlined, Color(0xFFB896DE)),
  ('睡眠', Icons.nightlight_outlined, Color(0xFF9DB4E8)),
];
```

`CareScreen._phaseCareCard` 按此顺序渲染四个维度，保证不同阶段布局一致。

### 2.5 维护建议

- 每个阶段四个字段都应非空；空字符串会导致卡片出现空白行。
- `highlight` 会出现在桌面小组件上，建议控制在 20–30 字以内。
- 新增阶段（如未来支持“经前焦虑”）需同时更新 `CyclePhase` 枚举、`phaseCareMap`、`careFor` 的回退逻辑。

---

## 3. 每日健康一句

位置：[lib/services/notification_service.dart](../../lib/services/notification_service.dart) 的 `_dailyTips`。

共 13 条，按日期 `next.day % _dailyTips.length` 轮换：

| 类型 | 文案 |
|---|---|
| 饮食 | 经期多吃富含铁的食物：瘦肉、菠菜、红枣，帮身体补回流失。 |
| 饮食 | 适量补钙：深绿蔬菜、豆制品、芝麻都是好来源。 |
| 饮食 | 经前想吃甜食很正常，选黑巧或坚果，比奶茶更稳血糖。 |
| 饮食 | 温热的汤羹比冰饮更舒服，给自己一点温柔照顾。 |
| 饮食 | 维C 帮铁吸收，餐后吃点橙子、猕猴桃刚刚好。 |
| 饮食 | 少盐少重口，能减轻经前水肿和乳房胀痛。 |
| 饮食 | 每天喝够温水，代谢更顺、身体更轻盈。 |
| 运动/睡眠/情绪 | 规律睡眠是稳定内分泌的基础。 |
| 运动/睡眠/情绪 | 适度拉伸，放松紧绷的腰腹。 |
| 运动/睡眠/情绪 | 给自己五分钟深呼吸，情绪会稳一点。 |
| 运动/睡眠/情绪 | 散步二十分钟，气血更通畅。 |
| 运动/睡眠/情绪 | 记录今天的状态，是了解自己的开始。 |
| 运动/睡眠/情绪 | 经前容易疲惫，别硬撑，早点休息。 |

- 每日提醒默认关闭，需在设置页开启。
- 使用 `matchDateTimeComponents: DateTimeComponents.time` 实现每天重复。
- 文案轮换依赖“下一次触发日”的日期，跨月时可能重复或跳过某条，但不会越界。

```mermaid
sequenceDiagram
    autonumber
    participant CS as CycleService
    participant NS as NotificationService
    participant OS as 系统

    CS->>NS: scheduleDailyTip(enabled)
    NS->>NS: cancel(6)
    alt enabled = false
        NS-->>CS: 已取消，不再排程
    else enabled = true
        NS->>NS: next = tomorrow 09:00 (Asia/Shanghai)
        NS->>NS: tip = _dailyTips[next.day % 13]
        NS->>OS: zonedSchedule(每天 09:00, matchDateTimeComponents.time)
        OS-->>NS: 每天重复触发
    end
```

---

## 4. 页面内静态内容

以下内容直接写在页面文件中，不需要持久化，也不参与计算：

### 4.1 饮食建议页

位置：`lib/screens/diet_screen.dart` 的 `generalTips`。

| 标题 | 内容摘要 |
|---|---|
| 补铁 | 瘦肉、动物肝脏、菠菜、红枣、黑芝麻 |
| 补钙与镁 | 深绿叶菜、豆制品、牛奶、坚果 |
| 温润为主 | 红糖姜茶、桂圆红枣汤、温水 |
| 少盐少糖 | 减轻水肿和情绪波动 |
| 咖啡因适量 | 敏感时减少咖啡、浓茶 |

顶部另展示当前阶段的 `care.diet`。

### 4.2 女生注意页

位置：`lib/screens/health_tips_screen.dart` 的 `tips`。

6 条：经期卫生、保暖、适度运动、睡眠与休息、记录观察、这些情况建议就医（经期 > 7 天、周期 < 21 或 > 35 天、疼痛影响生活、非经期出血等）。

### 4.3 其他文案

| 位置 | 内容 |
|---|---|
| `PrivacyScreen` | 数据本地、无收集、PIN、本地通知、备份由用户掌控、彻底删除方式 |
| `AboutScreen` | 产品定位、设计理念、核心功能、离线优先、免责声明 |
| `SettingsScreen` | 各设置项标题/副标题、确认弹窗文案 |
| `HomeScreen` | 问候语、快捷记录标签、空态文案 |
| `CycleRing` | 排卵/下次经期预测文案 |

---

## 5. 内容与代码的边界

| 类型 | 推荐位置 | 原因 |
|---|---|---|
| 可枚举的科普条目 | `lib/data/*.dart` | 便于增删、统一文案风格、被多页面复用 |
| 阶段建议 | `phase_care_data.dart` | 与 `CyclePhase` 强绑定 |
| 一次性页面说明 | 页面文件内 | 避免为单页内容引入额外抽象 |
| 通知文案 | `notification_service.dart` | 与排程逻辑紧密相关 |
| 医疗免责声明 | 各相关页面底部 | 满足不同场景的合规提示 |

---

## 6. 内容质量注意事项

1. **不承诺疗效**：文案应使用“可能缓解”“因人而异”等措辞，避免“治好”“一定”。
2. **来源可追溯**：`Myth.source` 至少标注机构或资料类型；新增条目应避免无来源断言。
3. **避免制造焦虑**：产品定位是“温柔陪伴”，文案不使用恐吓式表达。
4. **隐私一致**：所有内容均为本地静态数据，不引入远程配置或埋点。
