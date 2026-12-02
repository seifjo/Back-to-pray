import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';

/// The mastery and spaced-revision state produced by one manual evaluation.
class MasteryUpdate {
  const MasteryUpdate({required this.mastery, required this.schedule});

  final VerseMastery mastery;
  final RevisionSchedule schedule;
}

/// Pure manual-evaluation rules. One success never implies permanent mastery.
class MasteryService {
  const MasteryService._();

  static const List<int> _successIntervals = [1, 3, 7, 14, 30];

  static MasteryUpdate applyEvaluation({
    required VerseMastery previous,
    required HifzEvaluation evaluation,
    required DateTime now,
    RevisionSchedule? previousSchedule,
    String? notes,
  }) {
    final updatedNotes = notes ?? previous.notes;

    if (evaluation == HifzEvaluation.notTested) {
      return MasteryUpdate(
        mastery: previous.copyWith(
          lastEvaluation: evaluation,
          notes: updatedNotes,
        ),
        schedule: _schedule(
          previous: previous,
          previousSchedule: previousSchedule,
          now: now,
          reviewCompleted: false,
        ),
      );
    }

    if (evaluation == HifzEvaluation.mastered) {
      final successfulAttempts = previous.successfulAttempts + 1;
      final hasTwoPreviousSuccesses =
          previous.lastEvaluation == HifzEvaluation.mastered;
      final level = successfulAttempts >= 3 && hasTwoPreviousSuccesses
          ? HifzMasteryLevel.mastered
          : HifzMasteryLevel.memorized;
      final intervalDays = _intervalForSuccessfulStreak(successfulAttempts);
      final schedule = _schedule(
        previous: previous,
        previousSchedule: previousSchedule,
        now: now,
        intervalDays: intervalDays,
        reviewCompleted: true,
      );

      return MasteryUpdate(
        mastery: previous.copyWith(
          level: level,
          successfulAttempts: successfulAttempts,
          lastPracticeDate: now,
          lastEvaluation: evaluation,
          nextRevisionDate: schedule.nextDueDate,
          notes: updatedNotes,
        ),
        schedule: schedule,
      );
    }

    final intervalDays =
        evaluation == HifzEvaluation.notMastered ||
            previousSchedule?.intervalDays == 0
        ? 0
        : 1;
    final schedule = _schedule(
      previous: previous,
      previousSchedule: previousSchedule,
      now: now,
      intervalDays: intervalDays,
      reviewCompleted: true,
    );

    return MasteryUpdate(
      mastery: previous.copyWith(
        level: HifzMasteryLevel.needsRevision,
        successfulAttempts: 0,
        revisionAttempts: previous.revisionAttempts + 1,
        lastPracticeDate: now,
        lastEvaluation: evaluation,
        nextRevisionDate: schedule.nextDueDate,
        notes: updatedNotes,
      ),
      schedule: schedule,
    );
  }

  static int _intervalForSuccessfulStreak(int successfulAttempts) {
    final index = successfulAttempts - 1;
    if (index < 0) return _successIntervals.first;
    if (index >= _successIntervals.length) return _successIntervals.last;
    return _successIntervals[index];
  }

  static RevisionSchedule _schedule({
    required VerseMastery previous,
    required RevisionSchedule? previousSchedule,
    required DateTime now,
    required bool reviewCompleted,
    int intervalDays = 0,
  }) {
    final base =
        previousSchedule ??
        RevisionSchedule(
          id: 'revision-${previous.ref.surah}-${previous.ref.ayah}',
          range: QuranRange(start: previous.ref, end: previous.ref),
          intervalDays: 0,
          nextDueDate: previous.nextRevisionDate ?? now,
        );
    if (!reviewCompleted) return base;

    return base.copyWith(
      intervalDays: intervalDays,
      nextDueDate: now.add(Duration(days: intervalDays)),
      lastReviewedAt: now,
    );
  }
}
