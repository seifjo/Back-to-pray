import 'package:back_to_prayer/features/hifz/domain/hifz_statistics_calculator.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_practice.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:flutter_test/flutter_test.dart';

const _surah112 = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 4),
);

HifzDailyTask _task({
  required String id,
  required DateTime date,
  HifzTaskType type = HifzTaskType.recentRevision,
  HifzTaskStatus status = HifzTaskStatus.pending,
  QuranRange range = _surah112,
  DateTime? completedAt,
}) => HifzDailyTask(
  id: id,
  planId: 'plan',
  date: date,
  type: type,
  range: range,
  estimatedSeconds: 60,
  status: status,
  completedAt: completedAt,
);

void main() {
  final now = DateTime(2026, 11, 29, 12);

  test(
    'overlapping memorized ranges and mastery do not double-count ayahs',
    () {
      final state = HifzState(
        selections: const MemorizationSelections(
          memorized: [
            _surah112,
            QuranRange(
              start: QuranRef(surah: 112, ayah: 1),
              end: QuranRef(surah: 112, ayah: 4),
            ),
          ],
        ),
        mastery: [
          for (var i = 1; i <= 4; i++)
            VerseMastery(
              ref: QuranRef(surah: 112, ayah: i),
              level: HifzMasteryLevel.memorized,
            ),
        ],
      );

      final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

      expect(stats.memorizedAyahs, 4);
      expect(stats.totalMemorizedSurahs, 1);
      expect(stats.memorizedAyahsBySurah[112], 4);
    },
  );

  test('partial surah is not counted as fully memorized', () {
    final state = HifzState(
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 2, ayah: 1),
          level: HifzMasteryLevel.memorized,
        ),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.memorizedAyahs, 1);
    expect(stats.totalMemorizedSurahs, 0);
    expect(stats.partiallyMemorizedSurahs, 1);
  });

  test('fully memorized Juz requires every canonical ayah in its boundary', () {
    final juz = QuranRange.juz(30);
    final state = HifzState(
      selections: MemorizationSelections(memorized: [juz]),
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.memorizedAyahs, juz.ayahCount);
    expect(stats.totalMemorizedJuz, 1);
  });

  test('goal progress uses distinct goal ayahs and zero goals stay zero', () {
    final goalState = HifzState(
      goal: const HifzGoal(id: 'goal', targetRanges: [_surah112]),
      selections: const MemorizationSelections(memorized: [_surah112]),
    );
    final emptyState = HifzState(
      goal: const HifzGoal(id: 'goal', type: HifzGoalType.maintain),
    );

    final progress = HifzStatisticsCalculator.calculate(
      state: goalState,
      now: now,
    );
    final empty = HifzStatisticsCalculator.calculate(
      state: emptyState,
      now: now,
    );

    expect(progress.goalAyahsCompleted, 4);
    expect(progress.goalAyahsTotal, 4);
    expect(empty.goalAyahsCompleted, 0);
    expect(empty.goalAyahsTotal, 0);
    expect(empty.goalFraction, 0);
  });

  test(
    'streak uses distinct local completion days and preserves best streak',
    () {
      final state = HifzState(
        tasks: [
          _task(
            id: '25',
            date: DateTime(2026, 11, 25),
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 25, 23),
          ),
          _task(
            id: '26-a',
            date: DateTime(2026, 11, 26),
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 26, 8),
          ),
          _task(
            id: '26-b',
            date: DateTime(2026, 11, 26),
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 26, 20),
          ),
          _task(
            id: '28',
            date: DateTime(2026, 11, 28),
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 28, 8),
          ),
          _task(
            id: '29',
            date: DateTime(2026, 11, 29),
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 29, 9),
          ),
        ],
      );

      final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

      expect(stats.currentStreak, 2);
      expect(stats.bestStreak, 2);
      expect(stats.completedTasksLast7Days, 5);
    },
  );

  test('a day not yet completed does not erase yesterday streak', () {
    final state = HifzState(
      tasks: [
        _task(
          id: 'yesterday',
          date: DateTime(2026, 11, 28),
          status: HifzTaskStatus.completed,
        ),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.currentStreak, 1);
    expect(stats.bestStreak, 1);
  });

  test(
    'revision completion uses period due dates and reports older overdue',
    () {
      final state = HifzState(
        tasks: [
          _task(
            id: 'old-overdue',
            date: DateTime(2026, 11, 1),
            type: HifzTaskType.olderRevision,
          ),
          _task(
            id: 'in-period-done',
            date: DateTime(2026, 11, 24),
            status: HifzTaskStatus.completed,
          ),
          _task(id: 'in-period-pending', date: DateTime(2026, 11, 28)),
          _task(id: 'not-due', date: DateTime(2026, 11, 30)),
          _task(
            id: 'new-memorization',
            date: DateTime(2026, 11, 27),
            type: HifzTaskType.newMemorization,
          ),
        ],
      );

      final stats = HifzStatisticsCalculator.calculate(
        state: state,
        now: now,
        periodDays: 7,
      );

      expect(stats.revisionTasksDue, 2);
      expect(stats.revisionTasksCompleted, 1);
      expect(stats.revisionCompletionFraction, 0.5);
      expect(stats.overdueRevisionTasks, 1);
    },
  );

  test('mastery distribution separates assessed states without inference', () {
    final state = HifzState(
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.practiced,
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          level: HifzMasteryLevel.needsRevision,
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 3),
          level: HifzMasteryLevel.mastered,
        ),
        VerseMastery(ref: const QuranRef(surah: 112, ayah: 4)),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.masteryDistribution[HifzMasteryLevel.practiced], 1);
    expect(stats.masteryDistribution[HifzMasteryLevel.needsRevision], 1);
    expect(stats.masteryDistribution[HifzMasteryLevel.mastered], 1);
    expect(stats.masteryDistribution[HifzMasteryLevel.notAssessed], 1);
    expect(stats.memorizedAyahs, 1);
  });

  test(
    'practice time excludes recording duration and activity is aggregated',
    () {
      final state = HifzState(
        practiceSessions: [
          HifzPracticeSession(
            id: 'practice-1',
            startedAt: DateTime(2026, 11, 29, 9),
            endedAt: DateTime(2026, 11, 29, 9, 10),
            activeSeconds: 120,
          ),
          HifzPracticeSession(
            id: 'practice-2',
            startedAt: DateTime(2026, 11, 20, 9),
            endedAt: DateTime(2026, 11, 20, 9, 10),
            activeSeconds: 600,
          ),
        ],
        recordings: [
          RecitationRecording(
            id: 'recording-1',
            surah: 112,
            startAyah: 1,
            endAyah: 4,
            durationMs: 999000,
            createdAt: DateTime(2026, 11, 29),
            relativePath: 'recording-1.m4a',
            evaluationStatus: HifzRecognitionStatus.unavailable,
          ),
        ],
      );

      final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

      expect(stats.totalPracticeSeconds, 720);
      expect(stats.practiceSecondsLast7Days, 120);
      expect(stats.recordingCount, 1);
      expect(stats.activityDays.last.completedTasks, 0);
      expect(stats.activityDays.last.practiceSeconds, 120);
    },
  );

  test('not-assessed records do not erase declared memorization', () {
    final state = HifzState(
      selections: const MemorizationSelections(memorized: [_surah112]),
      mastery: [
        for (var i = 1; i <= 4; i++)
          VerseMastery(
            ref: QuranRef(surah: 112, ayah: i),
            lastEvaluation: HifzEvaluation.notTested,
          ),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.memorizedAyahs, 4);
    expect(stats.totalMemorizedSurahs, 1);
    expect(stats.masteryDistribution[HifzMasteryLevel.notAssessed], 0);
    expect(stats.masteryDistribution[HifzMasteryLevel.memorized], 4);
  });

  test('later completion time, not scheduled date, clears overdue work', () {
    final overdue = _task(
      id: 'overdue',
      date: DateTime(2026, 11, 20),
      type: HifzTaskType.olderRevision,
    );
    final earlyCompleted = _task(
      id: 'early-completed',
      date: DateTime(2026, 11, 30),
      type: HifzTaskType.recentRevision,
      status: HifzTaskStatus.completed,
      completedAt: DateTime(2026, 11, 19),
    );
    final lateCompleted = _task(
      id: 'late-completed',
      date: DateTime(2026, 11, 30),
      type: HifzTaskType.recentRevision,
      status: HifzTaskStatus.completed,
      completedAt: DateTime(2026, 11, 29),
    );

    expect(
      HifzStatisticsCalculator.calculate(
        state: HifzState(tasks: [overdue, earlyCompleted]),
        now: now,
      ).overdueRevisionTasks,
      1,
    );
    expect(
      HifzStatisticsCalculator.calculate(
        state: HifzState(tasks: [overdue, lateCompleted]),
        now: now,
      ).overdueRevisionTasks,
      0,
    );
  });

  test('weak and overdue verse counts deduplicate canonical references', () {
    final state = HifzState(
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.needsRevision,
          nextRevisionDate: DateTime(2026, 11, 20),
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.needsRevision,
          nextRevisionDate: DateTime(2026, 11, 20),
        ),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.weakVerseCount, 1);
    expect(stats.overdueVerseCount, 1);
  });

  test('weak and overdue verse counts use shared revision rules', () {
    final state = HifzState(
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.needsRevision,
          nextRevisionDate: DateTime(2026, 11, 20),
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          nextRevisionDate: DateTime(2026, 11, 30),
        ),
      ],
    );

    final stats = HifzStatisticsCalculator.calculate(state: state, now: now);

    expect(stats.weakVerseCount, 1);
    expect(stats.overdueVerseCount, 1);
  });
}
