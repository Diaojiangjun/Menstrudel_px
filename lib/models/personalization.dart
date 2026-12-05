/// 首页模块开关（个性化页可配置）。
///
/// 规则：
/// - [cycleCard] **不可关闭**：它是首页的身份标识与核心信息（当前处于周期第几天
///   的唯一入口），关闭后首页会失去该信息，不可接受。
/// - 其余模块可关闭；全部可关模块都关闭时，首页在周期卡下方显示一张引导卡，
///   避免首页只剩一张卡显得残缺。
enum HomeModule {
  /// 周期概览卡（环形图 + 阶段 + 预测）。恒为开启。
  cycleCard('cycleCard', '周期卡片', closable: false),

  /// 快捷记录（记经期 / 流量 / 痛感 / 情绪）。
  quickLog('quickLog', '快捷记录'),

  /// 今日状态（当日流量 / 痛感 / 症状 / 情绪摘要）。
  todayStatus('todayStatus', '今日状态'),

  /// 周期环图（周期卡内的环形图与图例）。
  chart('chart', '周期环图'),

  /// 提醒提示（首页顶部的周期异常提醒横幅）。
  reminder('reminder', '提醒提示');

  /// 存储键（写入 `CycleSettings.homeModules`）。
  final String key;

  /// 中文名。
  final String label;

  /// 是否允许用户关闭。
  final bool closable;

  const HomeModule(this.key, this.label, {this.closable = true});

  /// 全部模块默认开启。
  static Map<String, bool> defaultMap() => <String, bool>{
    for (final m in values) m.key: true,
  };

  /// 归一化任意来源的开关表。
  ///
  /// - 缺失键 → 补默认（全开）
  /// - 多余键 → 丢弃（白名单化）
  /// - [cycleCard] → **强制恒为 true**
  static Map<String, bool> normalized(Map<String, bool>? raw) {
    final out = defaultMap();
    if (raw != null) {
      for (final m in values) {
        if (raw.containsKey(m.key)) out[m.key] = raw[m.key]!;
      }
    }
    out[cycleCard.key] = true;
    return out;
  }

  /// 归一化后处于开启状态的模块键集合。
  static Set<String> enabledKeys(Map<String, bool>? raw) =>
      normalized(raw).entries.where((e) => e.value).map((e) => e.key).toSet();

  /// 某个模块是否处于开启状态。
  static bool isEnabled(Map<String, bool>? raw, String key) =>
      enabledKeys(raw).contains(key);
}
