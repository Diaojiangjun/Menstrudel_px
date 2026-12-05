import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../data/myth_data.dart';
import '../data/phase_care_data.dart';

/// 关怀文案源（纯函数）：合并当日科普 + 阶段关怀一句话，供每日提示复用。
/// 不新增通知 ID / 时点，只替换文案内容。
String dailyCareTip(DateTime day, CyclePhase phase) {
  final myth = myths[todaysMythIndex(day)];
  final care = careFor(phase);
  // 非诊断措辞，禁用疗效承诺；一句话拼接，长度适合通知栏。
  return '${tr(myth.truth)} ${tr(care.highlight)}';
}

/// 本地通知服务（完全离线，不依赖任何服务器）。
///
/// 负责在“预计经期前 N 天”与“易孕期开始”两个时点推送本地通知，
/// 让用户在无网络环境下也能收到周期提醒。
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// 通知渠道 / 请求标识。
  static const String _channelId = 'luna_cycle';
  static const int _periodNotificationId = 1;
  static const int _fertilityNotificationId = 2;
  static const int _periodDayNotificationId = 3;
  static const int _ovulationNotificationId = 4;
  static const int _pmsNotificationId = 5;
  static const int _dailyTipNotificationId = 6;
  static const int _dailyTipCount = 7;
  static const int _logReminderNotificationId = 20;
  static const int _medicationNotificationIdBase = 100;
  static const int _medicationNotificationLimit = 10;

  /// 每日健康一句（按日期轮换，避免天天同一句）。
  /// 含饮食 / 运动 / 睡眠 / 情绪多维度，饮食向文案占比更高。
  static const List<String> _dailyTips = [
    // —— 饮食向 ——
    '经期多吃富含铁的食物：瘦肉、菠菜、红枣，帮身体补回流失。',
    '适量补钙：深绿蔬菜、豆制品、芝麻都是好来源。',
    '经前想吃甜食很正常，选黑巧或坚果，比奶茶更稳血糖。',
    '温热的汤羹比冰饮更舒服，给自己一点温柔照顾。',
    '维C 帮铁吸收，餐后吃点橙子、猕猴桃刚刚好。',
    '少盐少重口，能减轻经前水肿和乳房胀痛。',
    '每天喝够温水，代谢更顺、身体更轻盈。',
    // —— 运动 / 睡眠 / 情绪 ——
    '规律睡眠是稳定内分泌的基础。',
    '适度拉伸，放松紧绷的腰腹。',
    '给自己五分钟深呼吸，情绪会稳一点。',
    '散步二十分钟，气血更通畅。',
    '记录今天的状态，是了解自己的开始。',
    '经前容易疲惫，别硬撑，早点休息。',
  ];

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    // 优先使用设备时区；无法识别时回退到 Asia/Shanghai。
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
      } catch (_) {
        // 最后退回 UTC；相对日期计算仍按本地日期推导。
      }
    }
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  /// 请求通知授权。
  ///
  /// Android 13+ 需要运行时权限；已授权时不重复弹窗。
  /// iOS 使用系统授权弹窗。
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final enabled = await android.areNotificationsEnabled() ?? false;
      if (enabled) return true;
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    DateTimeComponents? match,
  }) async {
    if (!_initialized) return;
    final scheduled = tz.TZDateTime.from(at, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    if (!scheduled.isAfter(now)) return; // 过期不再排程
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      tr('周期提醒'),
      channelDescription: tr('经期与易孕期提醒'),
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: match,
    );
  }

  /// 取消全部已排程的通知。
  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }

  /// 经期提醒：在预计经期前 [daysBefore] 天通知一次。
  Future<void> schedulePeriodReminder(
    DateTime nextPeriodStart, {
    required int daysBefore,
    required bool enabled,
  }) async {
    await _plugin.cancel(_periodNotificationId);
    if (!enabled) return;
    final at = nextPeriodStart.subtract(Duration(days: daysBefore));
    await _schedule(
      id: _periodNotificationId,
      title: tr('经期提醒'),
      body: tr('还有 {days} 天可能来月经，记得备好卫生用品～', {'days': daysBefore}),
      at: at,
    );
  }

  /// 易孕期提醒：在易孕期首日通知一次。
  Future<void> scheduleFertilityReminder(
    DateTime fertileWindowStart, {
    required bool enabled,
  }) async {
    await _plugin.cancel(_fertilityNotificationId);
    if (!enabled) return;
    await _schedule(
      id: _fertilityNotificationId,
      title: tr('易孕期提醒'),
      body: tr('易孕期即将开始，留意身体变化'),
      at: fertileWindowStart,
    );
  }

  /// 在某天的本地时刻（时:分）构造一个时区感知时间。
  tz.TZDateTime _at(DateTime day, int hour, int minute) =>
      tz.TZDateTime.local(day.year, day.month, day.day, hour, minute);

  /// 经期当天提醒：预计经期首日早上 8 点。
  Future<void> schedulePeriodDayReminder(
    DateTime periodStart, {
    required bool enabled,
  }) async {
    await _plugin.cancel(_periodDayNotificationId);
    if (!enabled) return;
    await _schedule(
      id: _periodDayNotificationId,
      title: tr('经期开始'),
      body: tr('今天可能是经期第一天，备好卫生用品，对自己温柔点～'),
      at: _at(periodStart, 8, 0),
    );
  }

  /// 排卵日提醒：排卵当天早上 8 点。
  Future<void> scheduleOvulationReminder(
    DateTime ovulationDay, {
    required bool enabled,
  }) async {
    await _plugin.cancel(_ovulationNotificationId);
    if (!enabled) return;
    await _schedule(
      id: _ovulationNotificationId,
      title: tr('排卵日'),
      body: tr('今天是排卵日，留意身体变化并做好规划'),
      at: _at(ovulationDay, 8, 0),
    );
  }

  /// PMS 提前关怀：黄体期开始前 2 天晚上 8 点。
  Future<void> schedulePmsReminder(
    DateTime lutealStart, {
    required bool enabled,
  }) async {
    await _plugin.cancel(_pmsNotificationId);
    if (!enabled) return;
    await _schedule(
      id: _pmsNotificationId,
      title: tr('PMS 关怀'),
      body: tr('黄体期将至，情绪与胃口可能波动，提前照顾好自己'),
      at: _at(lutealStart.subtract(const Duration(days: 2)), 20, 0),
    );
  }

  /// 每日健康一句：按星期排 7 条每周重复的通知，文案随星期轮换。
  ///
  /// 文案源接入 [dailyCareTip]（科普 truth + 阶段关怀 highlight），
  /// 通知 ID / 时点（09:00，ID 6..12）保持不变。
  Future<void> scheduleDailyTip({
    required bool enabled,
    CyclePhase phase = CyclePhase.unknown,
  }) async {
    for (var i = 0; i < _dailyTipCount; i++) {
      await _plugin.cancel(_dailyTipNotificationId + i);
    }
    if (!enabled) return;

    final now = tz.TZDateTime.now(tz.local);
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      tr('周期提醒'),
      channelDescription: tr('经期与易孕期提醒'),
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    for (var weekday = 1; weekday <= 7; weekday++) {
      var next = _at(now, 9, 0);
      while (next.weekday != weekday || !next.isAfter(now)) {
        next = _at(next.add(const Duration(days: 1)), 9, 0);
      }
      // 文案源接入关怀内容；保留原 _dailyTips 作为兜底（如关怀库为空）。
      final careTip = dailyCareTip(next, phase);
      final tip = careTip.isNotEmpty
          ? careTip
          : tr(_dailyTips[(weekday - 1) % _dailyTips.length]);
      await _plugin.zonedSchedule(
        _dailyTipNotificationId + weekday - 1,
        tr('每日健康一句'),
        tip,
        next,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// 服药提醒：每条启用中的计划每天在设定时间重复提醒。
  ///
  /// 最多排 10 条（通知 ID 100–109）；所有时刻同样遵循静默时段。
  Future<void> scheduleMedicationReminders({
    required List<Medication> medications,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
  }) async {
    for (var i = 0; i < _medicationNotificationLimit; i++) {
      await _plugin.cancel(_medicationNotificationIdBase + i);
    }
    final now = tz.TZDateTime.now(tz.local);
    var index = 0;
    for (final med in medications) {
      if (!med.enabled) continue;
      if (index >= _medicationNotificationLimit) break;
      final (hour, minute) = effectiveReminderTime(
        hour: med.hour,
        minute: med.minute,
        quietHoursEnabled: quietHoursEnabled,
        quietStartHour: quietStartHour,
        quietEndHour: quietEndHour,
      );
      var at = _at(DateTime.now(), hour, minute);
      if (!at.isAfter(now)) {
        at = at.add(const Duration(days: 1));
      }
      final dose = med.dose.isEmpty ? '' : tr('（{dose}）', {'dose': med.dose});
      await _schedule(
        id: _medicationNotificationIdBase + index,
        title: tr('服药提醒'),
        body: tr('该服用「{name}」{dose}了', {'name': med.name, 'dose': dose}),
        at: at,
        match: DateTimeComponents.time,
      );
      index++;
    }
  }

  /// 静默时段校正（纯函数，便于单测）。
  ///
  /// 提醒时刻落在静默时段内时顺延到结束时刻（整点），否则原样返回。
  /// 静默时段支持跨零点（如 22:00–08:00）。
  static (int hour, int minute) effectiveReminderTime({
    required int hour,
    required int minute,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    if (!quietHoursEnabled || quietStartHour == quietEndHour) {
      return (hour, minute);
    }
    final inQuiet = quietStartHour < quietEndHour
        ? (hour >= quietStartHour && hour < quietEndHour)
        : (hour >= quietStartHour || hour < quietEndHour);
    return inQuiet ? (quietEndHour, 0) : (hour, minute);
  }

  /// 每日记录提醒：当天还没有记录时，在设定时间提醒一次。
  ///
  /// 每次 App 启动 / 保存记录都会重排：当天已记录则直接取消，
  /// 设定时间已过则顺延到明天同一时刻。
  Future<void> scheduleLogReminder({
    required bool enabled,
    required bool hasLogToday,
    required int hour,
    required int minute,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
  }) async {
    await _plugin.cancel(_logReminderNotificationId);
    if (!enabled || hasLogToday) return;
    final (effectiveHour, effectiveMinute) = effectiveReminderTime(
      hour: hour,
      minute: minute,
      quietHoursEnabled: quietHoursEnabled,
      quietStartHour: quietStartHour,
      quietEndHour: quietEndHour,
    );
    var at = _at(DateTime.now(), effectiveHour, effectiveMinute);
    if (!at.isAfter(tz.TZDateTime.now(tz.local))) {
      at = at.add(const Duration(days: 1));
    }
    await _schedule(
      id: _logReminderNotificationId,
      title: tr('记录提醒'),
      body: tr('今天还没有记录，花一分钟记下今天的身体状态吧～'),
      at: at,
    );
  }
}
