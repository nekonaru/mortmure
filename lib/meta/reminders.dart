// Reminder planning: pure scheduling rules, no platform calls.
// The notification service turns these plans into OS notifications.
import 'dart:math' as math;

const int kReminderDailyId = 1001;
const int kReminderWheelId = 1002;
const int kReminderComebackId = 1003;

const int kWheelFreeMs = 4 * 3600 * 1000;
const int kComebackAfterMs = 4 * 3600 * 1000;

class ReminderPlan {
  const ReminderPlan({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
    required this.payload,
  });
  final int id;
  final String title;
  final String body;
  final DateTime when;
  // Deep-link payload handed back when the notification is tapped.
  final String payload;
}

/// Maps a tapped notification payload to an in-app route name.
String reminderRouteForPayload(String? payload) => switch (payload) {
      'daily' => 'daily',
      'wheel' => 'wheel',
      _ => 'open',
    };

/// Plans the next reminders from [now]. Returns an empty list when disabled.
/// Every returned time is in the future relative to [now].
List<ReminderPlan> planReminders({
  required bool enabled,
  required bool dailyAvailable,
  required int wheelFreeAtMs,
  required int lastSeenMs,
  required DateTime now,
  int level = 1,
}) {
  if (!enabled) return const [];

  final plans = <ReminderPlan>[];

  // Daily reward: soon if it is already waiting, otherwise tomorrow at 09:00.
  final dailyWhen = dailyAvailable
      ? now.add(const Duration(minutes: 30))
      : DateTime(now.year, now.month, now.day + 1, 9);
  plans.add(ReminderPlan(
    id: kReminderDailyId,
    title: 'Daily reward ready',
    body: 'Claim your daily coins and gems, then hold the wall.',
    when: dailyWhen,
    payload: 'daily',
  ));

  // Free wheel spin: when the cooldown ends, or shortly if it already did.
  DateTime wheelWhen;
  if (wheelFreeAtMs <= 0) {
    wheelWhen = now.add(const Duration(minutes: 30));
  } else {
    final readyAt = DateTime.fromMillisecondsSinceEpoch(wheelFreeAtMs + kWheelFreeMs);
    wheelWhen = readyAt.isAfter(now.add(const Duration(minutes: 5)))
        ? readyAt
        : now.add(const Duration(minutes: 15));
  }
  plans.add(ReminderPlan(
    id: kReminderWheelId,
    title: 'Free wheel spin',
    body: 'Your free spin is ready. Coins, gems and a VIP day are on the wheel.',
    when: wheelWhen,
    payload: 'wheel',
  ));

  // Comeback: 4 hours after the last visit, at least 1 hour from now
  // (planning usually happens while the app is open, so lastSeen is recent).
  final lastSeen = lastSeenMs > 0 ? DateTime.fromMillisecondsSinceEpoch(lastSeenMs) : null;
  var comebackWhen = lastSeen == null
      ? now.add(const Duration(hours: 4))
      : lastSeen.add(const Duration(milliseconds: kComebackAfterMs));
  final earliest = now.add(const Duration(hours: 1));
  if (comebackWhen.isBefore(earliest)) comebackWhen = earliest;
  plans.add(ReminderPlan(
    id: kReminderComebackId,
    title: 'The horde is waiting',
    body: 'Level $level needs you. Come back and feed the wall.',
    when: comebackWhen,
    payload: 'open',
  ));

  plans.sort((a, b) => a.when.compareTo(b.when));
  // Defensive: never hand the OS a past time (platforms drop or fire them now).
  final future = plans.where((p) => p.when.isAfter(now)).toList();
  // Keep ids unique even if inputs overlap in time.
  final seen = <int>{};
  future.retainWhere((p) => seen.add(p.id));
  return future;
}

/// Next 09:00 local time strictly after [from] (used for the daily reward).
DateTime nextDailyNineAm(DateTime from) {
  var candidate = DateTime(from.year, from.month, from.day, 9);
  if (!candidate.isAfter(from)) {
    candidate = DateTime(from.year, from.month, from.day + 1, 9);
  }
  return candidate;
}

/// Whether the free wheel spin is ready at [nowMs].
bool wheelReadyAt(int wheelFreeAtMs, int nowMs) =>
    wheelFreeAtMs <= 0 || nowMs - wheelFreeAtMs >= kWheelFreeMs;

/// Hours until [when] from [now], rounded up, for user facing copy.
int hoursUntil(DateTime now, DateTime when) =>
    math.max(0, (when.difference(now).inMinutes / 60).ceil());
