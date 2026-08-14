<div align="center">
  <img src="assets/icon/app_icon_1024.png" width="128" alt="知序 App Icon" />
  <h1>知序 · ZhiXu</h1>
  <p>一款离线优先的经期记录与周期追踪应用</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter" alt="Flutter" />
    <img src="https://img.shields.io/badge/Material%203-E15F86?logo=material-design" alt="Material 3" />
    <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License" />
  </p>
</div>

---

**知序**（意为「知晓身体节律」）是一款面向女性用户的经期记录 App，强调 **隐私优先、数据本地、无账号无联网**。它用柔和的玫瑰粉配色与 Material 3 设计语言，把周期追踪、健康记录、阶段关怀和月经科普整合进一个清爽的移动应用中。

> **English Summary**: ZhiXu is an offline-first menstrual cycle tracking app built with Flutter. It keeps all data on-device, supports biometric/PIN lock, cycle insights, phase-based wellness tips, and myth-busting health content.

---

## 功能亮点

- **周期可视化**：首页环形进度条直观展示当前周期阶段（经期 / 卵泡期 / 易孕/排卵期 / 黄体期），并预测下次经期与排卵日。
- **快捷记录**：一键记录经期、流量、痛感、情绪、体重、BMI、症状；情绪和症状支持用户自定义标签。
- **日历视图**：月份视图用颜色区分经期、易孕期、预测经期，点击日期可查看或编辑当日记录。
- **数据洞察**：按 7 天 / 30 天 / 本周期 / 全部维度统计平均周期、平均经期、周期波动、BMI 趋势、常见症状、情绪色彩与痛感分布。
- **阶段关怀**：根据当前周期阶段提供饮食、运动、情绪、睡眠建议。
- **月经去谣**：收录 22+ 条常见月经误区，每条包含「真相」「为什么」与来源，可收藏反复查看。
- **隐私锁屏**：支持面容 / 指纹 + 数字密码双模式；首次打开为「设置解锁方式」，之后为「验证解锁」，避免新用户死锁。
- **本地提醒**：经期提醒、易孕期提醒、经期当天提醒、排卵日提醒、PMS 关怀，全程本地通知。
- **数据导出**：支持 CSV 导出、JSON 完整备份与恢复、中文字体子集化的 PDF 周期报告。
- **桌面小组件**：Android 主屏小组件显示环状周期进度与阶段关怀一句话。

---

## 应用截图

| 首页 · 当前周期 | 日历 · 周期预测 |
|:-:|:-:|
| <img src="screenshots/01-home.png" width="260" /> | <img src="screenshots/02-calendar.png" width="260" /> |

| 日历详情 | 趋势 · 周期分析 |
|:-:|:-:|
| <img src="screenshots/03-calendar-detail.png" width="260" /> | <img src="screenshots/04-insights-trends.png" width="260" /> |

| 常见症状 | 情绪色彩 · 痛感分布 |
|:-:|:-:|
| <img src="screenshots/05-insights-symptoms.png" width="260" /> | <img src="screenshots/06-insights-mood-pain.png" width="260" /> |

| 经期关怀 | 关怀与去谣入口 |
|:-:|:-:|
| <img src="screenshots/07-care-phase.png" width="260" /> | <img src="screenshots/08-care-menu.png" width="260" /> |

| 月经去谣列表 | 去谣详情 |
|:-:|:-:|
| <img src="screenshots/09-myth-list.png" width="260" /> | <img src="screenshots/10-myth-detail.png" width="260" /> |

| 提醒设置 | 我的 · 数据与隐私 |
|:-:|:-:|
| <img src="screenshots/11-settings-reminders.png" width="260" /> | <img src="screenshots/12-settings-about.png" width="260" /> |

---

## 技术栈

- **Flutter 3.x** + **Material 3** + Dart records
- **Hive**：本地 JSON 化存储 `DailyLog` / `CycleSettings`
- **fl_chart**：趋势堆叠柱状图与分布图
- **local_auth**：面容 / 指纹解锁
- **home_widget**：Android 桌面小组件
- **path_provider** + **open_filex**：导出文件到设备并打开
- **pdf (dart_pdf)**：PDF 周期报告，配合子集化中文字体
- **flutter_launcher_icons**：全平台启动图标生成

---

## 本地运行

```bash
# 1. 克隆仓库
git clone git@github.com:Diaojiangjun/Menstrudel_px.git
cd Menstrudel_px

# 2. 安装依赖
flutter pub get

# 3. 运行（建议冷启动以注册原生插件）
flutter run
```

> **提示**：涉及 `local_auth`、`home_widget`、`open_filex` 等原生插件的改动，热重载不会生效，请停止 App 后冷重启。

---

## 项目结构

```
lib/
├── data/               # 科普内容、阶段关怀数据、枚举定义
├── models/             # DailyLog、CycleSettings 等数据模型
├── screens/            # 页面（Home / Calendar / Insights / Care / Settings / Lock）
├── services/           # 周期计算、存储、导出、报告、认证、小组件控制
├── theme/              # AppTheme、配色与字体
├── widgets/            # 通用组件
├── main.dart           # 应用入口与锁屏/引导路由
android/                # Android 原生代码（含小组件 Provider）
assets/                 # 字体、图标、图片
screenshots/            # 应用截图
tool/                   # 图标生成脚本（Pillow）
```

---

## 隐私说明

- **数据仅存储在本地设备**，不上传到任何服务器。
- **无账号体系**，不需要注册或登录。
- **无联网权限**，不收集姓名、设备信息或使用行为。
- 生物识别仅返回「验证通过 / 失败」结果，生物特征模板不会离开设备。
- 导出文件保存在设备用户可见的 `Documents/luna/menstrudel` 目录下。

---

## 免责声明

知序提供的周期预测、健康建议与科普内容均基于你的本地记录和公开健康常识生成，**仅供个人健康参考，不构成医疗诊断或治疗建议**。如有身体不适或健康问题，请及时咨询专业医生。

---

## 贡献与许可

欢迎 Star、Fork 或提交 Issue。本项目采用 MIT License 开源。

---

<div align="center">
  <sub>Made with care by Diaojiangjun · 知序，懂你的节奏</sub>
</div>
