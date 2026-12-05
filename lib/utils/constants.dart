/// 预测算法用到的常量（对齐 Menstrudel）。
library;

/// 有效周期长度下限（天）。短于此视为数据异常，不计入统计。
const int minValidCycleLength = 10;

/// 有效周期长度上限（天）。长于此视为漏记，不计入统计。
const int maxValidCycleLength = 130;

/// 无法计算时的默认周期长度（天）。
const int defaultCycleLength = 28;

/// 主界面滚动内容末尾为 AI 悬浮球预留的留白（逻辑像素）。
///
/// 取值 = FAB(56) + 与底部导航间距(16) + 光晕外扩(24) = 96。
///
/// 留白只加在**滚动内容末尾**，不加在视口上：这样首屏内容可以一直铺到
/// 底部导航上方，不会出现一条空白带；滚到底时最后一张卡片也能完整
/// 避开悬浮球（球体与光晕都不会压住文字）。
const double kFabBottomClearance = 96.0;
