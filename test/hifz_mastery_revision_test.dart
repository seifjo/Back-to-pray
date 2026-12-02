import 'package:back_to_prayer/features/hifz/domain/mastery_service.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 11, 29);
  final initial = VerseMastery(
    ref: const QuranRef(surah: 112, ayah: 1),
    level: HifzMasteryLevel.notAssessed,
    notes: 'previous note',
  );

  test('one success becomes memorized, not permanently mastered', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.mastered,
      now: now,
    );

    expect(update.mastery.level, HifzMasteryLevel.memorized);
    expect(update.mastery.successfulAttempts, 1);
    expect(update.mastery.revisionAttempts, 0);
    expect(update.mastery.lastEvaluation, HifzEvaluation.mastered);
    expect(update.mastery.lastPracticeDate, now);
    expect(update.mastery.nextRevisionDate, now.add(const Duration(days: 1)));
    expect(update.mastery.notes, 'previous note');
    expect(update.schedule.intervalDays, 1);
    expect(update.schedule.nextDueDate, now.add(const Duration(days: 1)));
    expect(update.schedule.lastReviewedAt, now);
    expect(
      update.schedule.range,
      const QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 1),
      ),
    );
  });

  test('repeated spaced successes can reach mastered', () {
    var mastery = initial;
    RevisionSchedule? schedule;
    final levels = <HifzMasteryLevel>[];
    final intervals = <int>[];

    for (final days in [0, 1, 4]) {
      final update = MasteryService.applyEvaluation(
        previous: mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(Duration(days: days)),
        previousSchedule: schedule,
      );
      mastery = update.mastery;
      schedule = update.schedule;
      levels.add(mastery.level);
      intervals.add(schedule.intervalDays);
    }

    expect(levels, [
      HifzMasteryLevel.memorized,
      HifzMasteryLevel.memorized,
      HifzMasteryLevel.mastered,
    ]);
    expect(intervals, [1, 3, 7]);
    expect(mastery.successfulAttempts, 3);
    expect(mastery.nextRevisionDate, DateTime.utc(2026, 12, 10));
  });

  test('struggle shortens revision and records weak performance', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.notMastered,
      now: now,
      notes: 'needs practice',
    );

    expect(update.mastery.level, HifzMasteryLevel.needsRevision);
    expect(update.mastery.successfulAttempts, 0);
    expect(update.mastery.revisionAttempts, 1);
    expect(update.mastery.lastEvaluation, HifzEvaluation.notMastered);
    expect(update.mastery.notes, 'needs practice');
    expect(update.schedule.intervalDays, 0);
    expect(update.schedule.nextDueDate, now);
  });

  test('needs-revision evaluation schedules next-day review', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.needsRevision,
      now: now,
    );

    expect(update.mastery.level, HifzMasteryLevel.needsRevision);
    expect(update.mastery.revisionAttempts, 1);
    expect(update.schedule.intervalDays, 1);
    expect(update.schedule.nextDueDate, now.add(const Duration(days: 1)));
  });

  test('struggle resets the successful streak', () {
    final success = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.mastered,
      now: now,
    );
    final struggle = MasteryService.applyEvaluation(
      previous: success.mastery,
      evaluation: HifzEvaluation.notMastered,
      now: now.add(const Duration(days: 1)),
      previousSchedule: success.schedule,
    );
    final nextSuccess = MasteryService.applyEvaluation(
      previous: struggle.mastery,
      evaluation: HifzEvaluation.mastered,
      now: now.add(const Duration(days: 2)),
      previousSchedule: struggle.schedule,
    );

    expect(struggle.mastery.successfulAttempts, 0);
    expect(nextSuccess.mastery.successfulAttempts, 1);
    expect(nextSuccess.mastery.level, HifzMasteryLevel.memorized);
  });

  test('not tested does not invent mastery counters or a review interval', () {
    final previous = VerseMastery(
      ref: const QuranRef(surah: 112, ayah: 1),
      level: HifzMasteryLevel.mastered,
      successfulAttempts: 4,
      revisionAttempts: 2,
      lastPracticeDate: DateTime.utc(2026, 11, 20),
      lastEvaluation: HifzEvaluation.mastered,
      nextRevisionDate: DateTime.utc(2026, 11, 30),
      notes: 'keep this note',
    );
    final schedule = RevisionSchedule(
      id: 'existing-schedule',
      range: const QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 2),
      ),
      intervalDays: 7,
      nextDueDate: DateTime.utc(2026, 11, 30),
      lastReviewedAt: DateTime.utc(2026, 11, 23),
    );

    final update = MasteryService.applyEvaluation(
      previous: previous,
      evaluation: HifzEvaluation.notTested,
      now: now,
      previousSchedule: schedule,
    );

    expect(update.mastery.level, previous.level);
    expect(update.mastery.successfulAttempts, previous.successfulAttempts);
    expect(update.mastery.revisionAttempts, previous.revisionAttempts);
    expect(update.mastery.lastPracticeDate, previous.lastPracticeDate);
    expect(update.mastery.nextRevisionDate, previous.nextRevisionDate);
    expect(update.mastery.notes, previous.notes);
    expect(update.mastery.lastEvaluation, HifzEvaluation.notTested);
    expect(update.schedule, schedule);
  });

  test('not tested without a schedule creates no success review', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.notTested,
      now: now,
    );

    expect(update.mastery.level, HifzMasteryLevel.notAssessed);
    expect(update.mastery.successfulAttempts, 0);
    expect(update.mastery.revisionAttempts, 0);
    expect(update.mastery.lastPracticeDate, isNull);
    expect(update.schedule.intervalDays, 0);
    expect(update.schedule.lastReviewedAt, isNull);
    expect(update.schedule.nextDueDate, now);
  });

  test('successful intervals progress through one month', () {
    var mastery = initial;
    RevisionSchedule? schedule;
    final intervals = <int>[];

    for (var index = 0; index < 5; index++) {
      final update = MasteryService.applyEvaluation(
        previous: mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(Duration(days: index * 2)),
        previousSchedule: schedule,
      );
      mastery = update.mastery;
      schedule = update.schedule;
      intervals.add(schedule.intervalDays);
    }

    expect(intervals, [1, 3, 7, 14, 30]);
    expect(mastery.level, HifzMasteryLevel.mastered);
  });

  test(
    'mastery requires two successful evaluations after a not-tested gap',
    () {
      final first = MasteryService.applyEvaluation(
        previous: initial,
        evaluation: HifzEvaluation.mastered,
        now: now,
      );
      final second = MasteryService.applyEvaluation(
        previous: first.mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(const Duration(days: 1)),
        previousSchedule: first.schedule,
      );
      final notTested = MasteryService.applyEvaluation(
        previous: second.mastery,
        evaluation: HifzEvaluation.notTested,
        now: now.add(const Duration(days: 2)),
        previousSchedule: second.schedule,
      );
      final thirdSuccess = MasteryService.applyEvaluation(
        previous: notTested.mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(const Duration(days: 3)),
        previousSchedule: notTested.schedule,
      );
      final fourthSuccess = MasteryService.applyEvaluation(
        previous: thirdSuccess.mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(const Duration(days: 4)),
        previousSchedule: thirdSuccess.schedule,
      );

      expect(thirdSuccess.mastery.successfulAttempts, 3);
      expect(thirdSuccess.mastery.level, HifzMasteryLevel.memorized);
      expect(fourthSuccess.mastery.level, HifzMasteryLevel.mastered);
    },
  );

  test('existing schedule identity and range are preserved', () {
    final schedule = RevisionSchedule(
      id: 'custom-id',
      range: const QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 4),
      ),
      intervalDays: 14,
      nextDueDate: now,
    );

    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.mastered,
      now: now,
      previousSchedule: schedule,
      notes: '',
    );

    expect(update.schedule.id, 'custom-id');
    expect(update.schedule.range, schedule.range);
    expect(update.mastery.notes, isEmpty);
  });
}
