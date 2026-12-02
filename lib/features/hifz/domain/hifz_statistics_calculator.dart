import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/domain/revision_scheduler.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';

class HifzActivityDay {
  const HifzActivityDay({
    required this.date,
    required this.completedTasks,
    required this.practiceSeconds,
  });

  final DateTime date;
  final int completedTasks;
  final int practiceSeconds;
}

class HifzStatistics {
  const HifzStatistics({
    required this.memorizedAyahs,
    required this.memorizedAyahsBySurah,
    required this.totalMemorizedSurahs,
    required this.partiallyMemorizedSurahs,
    required this.totalMemorizedJuz,
    required this.goalAyahsCompleted,
    required this.goalAyahsTotal,
    required this.masteryDistribution,
    required this.weakVerseCount,
    required this.overdueVerseCount,
    required this.revisionTasksDue,
    required this.revisionTasksCompleted,
    required this.overdueRevisionTasks,
    required this.totalPracticeSeconds,
    required this.practiceSecondsLast7Days,
    required this.recordingCount,
    required this.completedTasksLast7Days,
    required this.completedTasksLast30Days,
    required this.currentStreak,
    required this.bestStreak,
    required this.activityDays,
  });

  final int memorizedAyahs;
  final Map<int, int> memorizedAyahsBySurah;
  final int totalMemorizedSurahs;
  final int partiallyMemorizedSurahs;
  final int totalMemorizedJuz;
  final int goalAyahsCompleted;
  final int goalAyahsTotal;
  final Map<HifzMasteryLevel, int> masteryDistribution;
  final int weakVerseCount;
  final int overdueVerseCount;
  final int revisionTasksDue;
  final int revisionTasksCompleted;
  final int overdueRevisionTasks;
  final int totalPracticeSeconds;
  final int practiceSecondsLast7Days;
  final int recordingCount;
  final int completedTasksLast7Days;
  final int completedTasksLast30Days;
  final int currentStreak;
  final int bestStreak;
  final List<HifzActivityDay> activityDays;

  double get goalFraction =>
      goalAyahsTotal == 0 ? 0 : goalAyahsCompleted / goalAyahsTotal;

  double get revisionCompletionFraction =>
      revisionTasksDue == 0 ? 0 : revisionTasksCompleted / revisionTasksDue;
}

class HifzStatisticsCalculator {
  const HifzStatisticsCalculator._();

  static HifzStatistics calculate({
    required HifzState state,
    required DateTime now,
    int periodDays = 7,
  }) {
    final period = periodDays < 1 ? 1 : (periodDays > 365 ? 365 : periodDays);
    final today = _day(now);
    final periodStart = DateTime.utc(
      today.year,
      today.month,
      today.day - period + 1,
    );
    final weekStart = DateTime.utc(today.year, today.month, today.day - 6);
    final monthStart = DateTime.utc(today.year, today.month, today.day - 29);
    final levels = <QuranRef, HifzMasteryLevel>{};

    void addRange(QuranRange range, HifzMasteryLevel level) {
      if (!range.isValid) return;
      for (final ref in range.refs) {
        levels[ref] = level;
      }
    }

    for (final range in state.selections.memorized) {
      addRange(range, HifzMasteryLevel.memorized);
    }
    for (final segment in state.segments) {
      if (segment.range.isValid) addRange(segment.range, segment.status);
    }
    for (final entry in state.mastery) {
      if (!entry.ref.isValid) continue;
      final existing = levels[entry.ref];
      if (entry.level == HifzMasteryLevel.notAssessed &&
          _isMemorized(existing)) {
        continue;
      }
      levels[entry.ref] = entry.level;
    }

    final distribution = <HifzMasteryLevel, int>{
      for (final level in HifzMasteryLevel.values) level: 0,
    };
    final memorizedBySurah = <int, int>{};
    var memorizedAyahs = 0;
    for (final entry in levels.entries) {
      distribution[entry.value] = (distribution[entry.value] ?? 0) + 1;
      if (_isMemorized(entry.value)) {
        memorizedAyahs++;
        memorizedBySurah[entry.key.surah] =
            (memorizedBySurah[entry.key.surah] ?? 0) + 1;
      }
    }

    var completeSurahs = 0;
    var partialSurahs = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final range = QuranRange.surah(surah);
      final count = memorizedBySurah[surah] ?? 0;
      if (count == range.ayahCount) {
        completeSurahs++;
      } else if (count > 0) {
        partialSurahs++;
      }
    }
    final completeJuz =
        [for (var juz = 1; juz <= 30; juz++) QuranRange.juz(juz)]
            .where(
              (range) => range.refs.every((ref) => _isMemorized(levels[ref])),
            )
            .length;

    final goal = state.goal;
    final goalRanges = goal == null
        ? const <QuranRange>[]
        : goal.type == HifzGoalType.completeQuran
        ? const [
            QuranRange(
              start: QuranRef(surah: 1, ayah: 1),
              end: QuranRef(surah: 114, ayah: 6),
            ),
          ]
        : goal.targetRanges;
    final goalRefs = <QuranRef>{
      for (final range in goalRanges)
        if (range.isValid) ...range.refs,
    };
    final goalCompleted = goalRefs
        .where((ref) => _isMemorized(levels[ref]))
        .length;

    final revisionTasks = state.tasks.where(
      (task) =>
          task.type == HifzTaskType.recentRevision ||
          task.type == HifzTaskType.olderRevision,
    );
    final dueTasks = revisionTasks
        .where((task) {
          final day = _day(task.date);
          return !day.isBefore(periodStart) && !day.isAfter(today);
        })
        .toList(growable: false);
    final completedRevisionTasks = dueTasks
        .where((task) => task.status == HifzTaskStatus.completed)
        .length;
    final overdueRevisionTasks = revisionTasks.where((task) {
      if (task.status != HifzTaskStatus.pending ||
          !_day(task.date).isBefore(today)) {
        return false;
      }
      return task.range.refs.any(
        (ref) => !state.tasks.any(
          (done) =>
              done.status == HifzTaskStatus.completed &&
              (done.type == HifzTaskType.recentRevision ||
                  done.type == HifzTaskType.olderRevision) &&
              !_day(done.completedAt ?? done.date).isBefore(_day(task.date)) &&
              done.range.contains(ref),
        ),
      );
    }).length;

    final completionDays = <DateTime>{};
    final taskCounts = <DateTime, int>{};
    var completedLast7 = 0;
    var completedLast30 = 0;
    for (final task in state.tasks) {
      if (task.status != HifzTaskStatus.completed) continue;
      final day = _day(task.completedAt ?? task.date);
      if (day.isAfter(today)) continue;
      completionDays.add(day);
      taskCounts[day] = (taskCounts[day] ?? 0) + 1;
      if (!day.isBefore(weekStart)) completedLast7++;
      if (!day.isBefore(monthStart)) completedLast30++;
    }

    var totalPracticeSeconds = 0;
    var practiceLast7 = 0;
    final practiceByDay = <DateTime, int>{};
    for (final session in state.practiceSessions) {
      totalPracticeSeconds += session.activeSeconds;
      final day = _day(session.endedAt);
      practiceByDay[day] = (practiceByDay[day] ?? 0) + session.activeSeconds;
      if (!day.isBefore(weekStart) && !day.isAfter(today)) {
        practiceLast7 += session.activeSeconds;
      }
    }

    final activityDays = List<HifzActivityDay>.unmodifiable([
      for (var offset = 29; offset >= 0; offset--)
        HifzActivityDay(
          date: DateTime.utc(today.year, today.month, today.day - offset),
          completedTasks:
              taskCounts[DateTime.utc(
                today.year,
                today.month,
                today.day - offset,
              )] ??
              0,
          practiceSeconds:
              practiceByDay[DateTime.utc(
                today.year,
                today.month,
                today.day - offset,
              )] ??
              0,
        ),
    ]);

    return HifzStatistics(
      memorizedAyahs: memorizedAyahs,
      memorizedAyahsBySurah: Map.unmodifiable(memorizedBySurah),
      totalMemorizedSurahs: completeSurahs,
      partiallyMemorizedSurahs: partialSurahs,
      totalMemorizedJuz: completeJuz,
      goalAyahsCompleted: goalCompleted,
      goalAyahsTotal: goalRefs.length,
      masteryDistribution: Map.unmodifiable(distribution),
      weakVerseCount: weakVerses(
        state.mastery,
        now: now,
      ).map((entry) => entry.ref).toSet().length,
      overdueVerseCount: overdueVerses(
        state.mastery,
        now: now,
      ).map((entry) => entry.ref).toSet().length,
      revisionTasksDue: dueTasks.length,
      revisionTasksCompleted: completedRevisionTasks,
      overdueRevisionTasks: overdueRevisionTasks,
      totalPracticeSeconds: totalPracticeSeconds,
      practiceSecondsLast7Days: practiceLast7,
      recordingCount: state.recordings.length,
      completedTasksLast7Days: completedLast7,
      completedTasksLast30Days: completedLast30,
      currentStreak: _currentStreak(completionDays, today),
      bestStreak: _bestStreak(completionDays),
      activityDays: activityDays,
    );
  }

  static bool _isMemorized(HifzMasteryLevel? level) =>
      level == HifzMasteryLevel.memorized || level == HifzMasteryLevel.mastered;

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  static int _currentStreak(Set<DateTime> days, DateTime today) {
    var cursor = days.contains(today)
        ? today
        : DateTime.utc(today.year, today.month, today.day - 1);
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = DateTime.utc(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  static int _bestStreak(Set<DateTime> days) {
    final sorted = days.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in sorted) {
      if (previous != null &&
          DateTime.utc(day.year, day.month, day.day - 1) == previous) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      previous = day;
    }
    return best;
  }
}
