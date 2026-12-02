import '../models/hifz_enums.dart';
import '../models/hifz_reminders.dart';

class HifzReminderOccurrence {
  const HifzReminderOccurrence({
    required this.id,
    required this.kind,
    required this.when,
    required this.payload,
  });

  final int id;
  final HifzReminderKind kind;
  final DateTime when;
  final String payload;
}

class HifzReminderPlanner {
  HifzReminderPlanner._();

  static const _memorizationBaseId = 4700;
  static const _revisionBaseId = 4707;

  static List<HifzReminderOccurrence> plan({
    required HifzReminderPreferences preferences,
    required DateTime now,
  }) {
    final occurrences = <HifzReminderOccurrence>[];
    for (final weekday in preferences.activeDays) {
      if (preferences.memorizationEnabled) {
        occurrences.add(
          _planOne(
            kind: HifzReminderKind.memorization,
            weekday: weekday,
            preferredMinutes: preferences.memorizationTimeMinutes,
            quietStartMinutes: preferences.quietStartMinutes,
            quietEndMinutes: preferences.quietEndMinutes,
            now: now,
          ),
        );
      }
      if (preferences.revisionEnabled) {
        occurrences.add(
          _planOne(
            kind: HifzReminderKind.revision,
            weekday: weekday,
            preferredMinutes: preferences.revisionTimeMinutes,
            quietStartMinutes: preferences.quietStartMinutes,
            quietEndMinutes: preferences.quietEndMinutes,
            now: now,
          ),
        );
      }
    }
    occurrences.sort((left, right) {
      final byTime = left.when.compareTo(right.when);
      return byTime != 0 ? byTime : left.id.compareTo(right.id);
    });
    return occurrences;
  }

  static HifzReminderOccurrence _planOne({
    required HifzReminderKind kind,
    required int weekday,
    required int preferredMinutes,
    required int quietStartMinutes,
    required int quietEndMinutes,
    required DateTime now,
  }) {
    var daysAhead = (weekday - now.weekday) % DateTime.daysPerWeek;
    var when = _atMinute(now, daysAhead, preferredMinutes);
    when = _shiftOutOfQuietHours(
      when,
      quietStartMinutes: quietStartMinutes,
      quietEndMinutes: quietEndMinutes,
    );
    if (!when.isAfter(now)) {
      daysAhead += DateTime.daysPerWeek;
      when = _shiftOutOfQuietHours(
        _atMinute(now, daysAhead, preferredMinutes),
        quietStartMinutes: quietStartMinutes,
        quietEndMinutes: quietEndMinutes,
      );
    }
    final baseId = kind == HifzReminderKind.memorization
        ? _memorizationBaseId
        : _revisionBaseId;
    return HifzReminderOccurrence(
      id: baseId + weekday - 1,
      kind: kind,
      when: when,
      payload: kind == HifzReminderKind.memorization
          ? 'hifz_memorization'
          : 'hifz_revision',
    );
  }

  static DateTime _atMinute(DateTime now, int daysAhead, int minutes) {
    return DateTime(
      now.year,
      now.month,
      now.day + daysAhead,
      minutes ~/ Duration.minutesPerHour,
      minutes % Duration.minutesPerHour,
    );
  }

  static DateTime _shiftOutOfQuietHours(
    DateTime when, {
    required int quietStartMinutes,
    required int quietEndMinutes,
  }) {
    if (quietStartMinutes == quietEndMinutes) return when;
    final minuteOfDay = when.hour * Duration.minutesPerHour + when.minute;
    final inQuietHours = quietStartMinutes < quietEndMinutes
        ? minuteOfDay >= quietStartMinutes && minuteOfDay < quietEndMinutes
        : minuteOfDay >= quietStartMinutes || minuteOfDay < quietEndMinutes;
    if (!inQuietHours) return when;
    if (quietStartMinutes > quietEndMinutes &&
        minuteOfDay >= quietStartMinutes) {
      return DateTime(
        when.year,
        when.month,
        when.day,
        quietStartMinutes ~/ Duration.minutesPerHour,
        quietStartMinutes % Duration.minutesPerHour,
      ).subtract(const Duration(minutes: 1));
    }
    var end = DateTime(
      when.year,
      when.month,
      when.day,
      quietEndMinutes ~/ Duration.minutesPerHour,
      quietEndMinutes % Duration.minutesPerHour,
    );
    if (!end.isAfter(when)) {
      end = DateTime(end.year, end.month, end.day + 1, end.hour, end.minute);
    }
    return end;
  }
}
