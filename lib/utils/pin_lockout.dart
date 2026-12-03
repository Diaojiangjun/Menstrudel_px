/// PIN 连续失败后的分级退避策略。
///
/// 规则：
/// - 少于 5 次：不锁定；
/// - 5–9 次：30 秒；
/// - 10–14 次：2 分钟；
/// - 15–19 次：5 分钟；
/// - 20 次及以上：15 分钟。
const int pinMaxAttemptsBeforeLock = 5;

Duration pinLockoutDuration(int failedAttempts) {
  if (failedAttempts < pinMaxAttemptsBeforeLock) return Duration.zero;
  if (failedAttempts >= 20) return const Duration(minutes: 15);
  if (failedAttempts >= 15) return const Duration(minutes: 5);
  if (failedAttempts >= 10) return const Duration(minutes: 2);
  return const Duration(seconds: 30);
}

/// 计算距离解锁还剩多久；未锁定或已过期返回 [Duration.zero]。
Duration remainingPinLockout(int? lockedUntilEpochMs, DateTime now) {
  if (lockedUntilEpochMs == null) return Duration.zero;
  final target = DateTime.fromMillisecondsSinceEpoch(lockedUntilEpochMs);
  final diff = target.difference(now);
  return diff.isNegative ? Duration.zero : diff;
}
