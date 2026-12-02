/// Pure scheduling logic for recovery journey reminders (testable without plugins).
class RecoveryReminderPlanner {
  RecoveryReminderPlanner._();

  static const int motivationIdBase = 4200;
  static const int motivationIdMax = 4299;
  static const int defaultMaxSlots = 8;

  /// Quiet hours when [quietStartHour] > [quietEndHour] span midnight (e.g. 22–7).
  static bool isInQuietHours(
    DateTime when, {
    required int quietStartHour,
    required int quietEndHour,
  }) {
    final h = when.hour;
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour < quietEndHour) {
      return h >= quietStartHour && h < quietEndHour;
    }
    return h >= quietStartHour || h < quietEndHour;
  }

  static bool isWithinActiveWindow(
    DateTime when, {
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
  }) {
    final start = _minutesOfDay(startHour, startMinute);
    final end = _minutesOfDay(endHour, endMinute);
    final current = _minutesOfDay(when.hour, when.minute);
    if (start <= end) {
      return current >= start && current <= end;
    }
    // Window crosses midnight (unusual for motivation; still supported).
    return current >= start || current <= end;
  }

  static int _minutesOfDay(int hour, int minute) => hour * 60 + minute;

  /// Next [maxSlots] motivation times at [intervalHours] from [now], respecting
  /// the daily active window and skipping quiet hours.
  static List<DateTime> planMotivationSlots({
    required DateTime now,
    required int intervalHours,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int quietStartHour,
    required int quietEndHour,
    int maxSlots = defaultMaxSlots,
  }) {
    if (intervalHours < 1 || maxSlots < 1) return const [];

    final slots = <DateTime>[];
    var cursor = now.add(const Duration(minutes: 1));
    final guardLimit = now.add(const Duration(days: 14));
    var guard = 0;

    while (slots.length < maxSlots && cursor.isBefore(guardLimit) && guard < 2000) {
      guard++;
      if (!isWithinActiveWindow(
        cursor,
        startHour: startHour,
        startMinute: startMinute,
        endHour: endHour,
        endMinute: endMinute,
      )) {
        cursor = _nextActiveWindowEntry(
          cursor,
          startHour: startHour,
          startMinute: startMinute,
          endHour: endHour,
          endMinute: endMinute,
        );
        continue;
      }
      if (isInQuietHours(
        cursor,
        quietStartHour: quietStartHour,
        quietEndHour: quietEndHour,
      )) {
        cursor = _advancePastQuiet(cursor, quietStartHour, quietEndHour);
        continue;
      }
      if (!cursor.isBefore(now)) {
        slots.add(DateTime(
          cursor.year,
          cursor.month,
          cursor.day,
          cursor.hour,
          cursor.minute,
        ));
        cursor = cursor.add(Duration(hours: intervalHours));
      } else {
        cursor = cursor.add(Duration(hours: intervalHours));
      }
    }
    return slots;
  }

  static DateTime _nextActiveWindowEntry(
    DateTime from, {
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
  }) {
    final startToday =
        DateTime(from.year, from.month, from.day, startHour, startMinute);
    if (from.isBefore(startToday)) return startToday;
    final tomorrow = from.add(const Duration(days: 1));
    return DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      startHour,
      startMinute,
    );
  }

  static DateTime _advancePastQuiet(
    DateTime from,
    int quietStartHour,
    int quietEndHour,
  ) {
    if (quietStartHour < quietEndHour) {
      return DateTime(from.year, from.month, from.day, quietEndHour);
    }
    // Spans midnight: if before quietEnd, jump to quietEnd same day; else next day.
    if (from.hour < quietEndHour) {
      return DateTime(from.year, from.month, from.day, quietEndHour);
    }
  final next = from.add(const Duration(days: 1));
    return DateTime(next.year, next.month, next.day, quietEndHour);
  }

  static int motivationNotificationId(int slotIndex) =>
      motivationIdBase + (slotIndex % (motivationIdMax - motivationIdBase + 1));
}