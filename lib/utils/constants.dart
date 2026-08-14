/// 预测算法用到的常量（对齐 Menstrudel）。
library;

/// 有效周期长度下限（天）。短于此视为数据异常，不计入统计。
const int minValidCycleLength = 10;

/// 有效周期长度上限（天）。长于此视为漏记，不计入统计。
const int maxValidCycleLength = 130;

/// 无法计算时的默认周期长度（天）。
const int defaultCycleLength = 28;
