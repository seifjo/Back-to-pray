import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/domain/revision_scheduler.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 29);

  test('weak verses include repeated struggle and user revision state', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.memorized,
        revisionAttempts: 2,
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.mastered,
        successfulAttempts: 5,
      ),
    ];

    expect(weakVerses(mastery, now: now).map((item) => item.ref.ayah), [1]);
  });

  test(
    'weak verses include latest needs-revision and not-mastered evaluations',
    () {
      final mastery = [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.mastered,
          lastEvaluation: HifzEvaluation.needsRevision,
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          level: HifzMasteryLevel.memorized,
          lastEvaluation: HifzEvaluation.notMastered,
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 3),
          level: HifzMasteryLevel.needsRevision,
        ),
      ];

      expect(weakVerses(mastery, now: now).map((item) => item.ref.ayah), [
        1,
        2,
        3,
      ]);
    },
  );

  test('weak verses include passages more than seven days overdue only', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.mastered,
        nextRevisionDate: DateTime(2026, 11, 21),
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.mastered,
        nextRevisionDate: DateTime(2026, 11, 22),
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 3),
        level: HifzMasteryLevel.mastered,
        nextRevisionDate: DateTime(2026, 11, 28),
      ),
    ];

    expect(weakVerses(mastery, now: now).map((item) => item.ref.ayah), [1]);
  });

  test('overdue verses remain visible after their date passes', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.memorized,
        nextRevisionDate: DateTime(2026, 11, 20),
      ),
    ];

    expect(overdueVerses(mastery, now: now), hasLength(1));
  });

  test(
    'overdue uses calendar days and excludes today, future, and missing dates',
    () {
      final mastery = [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          nextRevisionDate: DateTime(2026, 11, 28, 23, 59),
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          nextRevisionDate: DateTime(2026, 11, 29),
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 3),
          nextRevisionDate: DateTime(2026, 11, 30),
        ),
        VerseMastery(ref: const QuranRef(surah: 112, ayah: 4)),
        VerseMastery(
          ref: const QuranRef(surah: 0, ayah: 0),
          nextRevisionDate: DateTime(2026, 11, 1),
        ),
      ];

      expect(overdueVerses(mastery, now: now).map((item) => item.ref.ayah), [
        1,
      ]);
    },
  );

  test('revision selectors preserve input order and never mutate history', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 3),
        level: HifzMasteryLevel.needsRevision,
        nextRevisionDate: DateTime(2026, 11, 1),
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.needsRevision,
        nextRevisionDate: DateTime(2026, 11, 2),
      ),
    ];
    final snapshot = List<VerseMastery>.of(mastery);

    expect(weakVerses(mastery, now: now).map((item) => item.ref.ayah), [3, 1]);
    expect(overdueVerses(mastery, now: now).map((item) => item.ref.ayah), [
      3,
      1,
    ]);
    expect(mastery, snapshot);
  });

  test('empty and invalid revision inputs return no invented work', () {
    expect(weakVerses(const [], now: now), isEmpty);
    expect(overdueVerses(const [], now: now), isEmpty);
    expect(
      weakVerses([
        VerseMastery(
          ref: const QuranRef(surah: 0, ayah: 0),
          revisionAttempts: 3,
        ),
      ], now: now),
      isEmpty,
    );
  });
}
