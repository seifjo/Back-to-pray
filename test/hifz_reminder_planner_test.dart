import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('disabled reminders produce no occurrences', () {
    expect(
      HifzReminderPlanner.plan(
        preferences: const HifzReminderPreferences(
          memorizationEnabled: false,
          revisionEnabled: false,
          memorizationTimeMinutes: 120,
          revisionTimeMinutes: 180,
          activeDays: [1, 2, 3, 4, 5, 6, 7],
          quietStartMinutes: 1320,
          quietEndMinutes: 420,
        ),
        now: DateTime(2026, 11, 29),
      ),
      isEmpty,
    );
  });

  test('active days and cross-midnight quiet hours shift reminders safely', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: true,
        memorizationTimeMinutes: 120,
        revisionTimeMinutes: 180,
        activeDays: [7],
        quietStartMinutes: 1320,
        quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 29, 10),
    );

    expect(occurrences.map((item) => item.id), containsAll([4706, 4713]));
    expect(occurrences, hasLength(2));
    expect(occurrences.every((item) => item.when.hour >= 7), isTrue);
    expect(
      occurrences.map((item) => item.when),
      everyElement(DateTime(2026, 12, 6, 7)),
    );
    expect(
      occurrences.map((item) => item.kind),
      containsAll([HifzReminderKind.memorization, HifzReminderKind.revision]),
    );
    expect(
      occurrences.map((item) => item.payload),
      containsAll(['hifz_memorization', 'hifz_revision']),
    );
  });

  test('a preferred time already passed rolls to the next active weekday', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: false,
        memorizationTimeMinutes: 600,
        activeDays: [1],
        quietStartMinutes: 1320,
        quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 30, 10, 0, 1),
    );

    expect(occurrences, hasLength(1));
    expect(occurrences.single.id, 4700);
    expect(occurrences.single.when, DateTime(2026, 12, 7, 10));
  });

  test('a future preferred time on the current day is not rolled forward', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: false,
        memorizationTimeMinutes: 660,
        activeDays: [1],
        quietStartMinutes: 1320,
        quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 30, 10, 59, 59),
    );

    expect(occurrences.single.when, DateTime(2026, 11, 30, 11));
  });

  test('same-day quiet hours move a reminder to the quiet-hour end', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: false,
        memorizationTimeMinutes: 810,
        activeDays: [1],
        quietStartMinutes: 780,
        quietEndMinutes: 840,
      ),
      now: DateTime(2026, 11, 30, 9),
    );

    expect(occurrences.single.when, DateTime(2026, 11, 30, 14));
  });

  test(
    'late cross-midnight quiet hours keep the selected recurrence weekday',
    () {
      final occurrences = HifzReminderPlanner.plan(
        preferences: const HifzReminderPreferences(
          memorizationEnabled: true,
          revisionEnabled: false,
          memorizationTimeMinutes: 1380,
          activeDays: [1],
          quietStartMinutes: 1320,
          quietEndMinutes: 420,
        ),
        now: DateTime(2026, 11, 30, 20),
      );

      expect(occurrences.single.when, DateTime(2026, 11, 30, 21, 59));
      expect(occurrences.single.when.weekday, 1);
    },
  );

  test(
    'a quiet-hour adjustment already passed rolls forward on the same weekday',
    () {
      final occurrences = HifzReminderPlanner.plan(
        preferences: const HifzReminderPreferences(
          memorizationEnabled: true,
          revisionEnabled: false,
          memorizationTimeMinutes: 1380,
          activeDays: [1],
          quietStartMinutes: 1320,
          quietEndMinutes: 420,
        ),
        now: DateTime(2026, 11, 30, 22, 30),
      );

      expect(occurrences.single.when, DateTime(2026, 12, 7, 21, 59));
      expect(occurrences.single.when.weekday, 1);
    },
  );

  test(
    'an early-morning quiet-hour adjustment can remain on the current day',
    () {
      final occurrences = HifzReminderPlanner.plan(
        preferences: const HifzReminderPreferences(
          memorizationEnabled: true,
          revisionEnabled: false,
          memorizationTimeMinutes: 120,
          activeDays: [1],
          quietStartMinutes: 1320,
          quietEndMinutes: 420,
        ),
        now: DateTime(2026, 11, 30, 6),
      );

      expect(occurrences.single.when, DateTime(2026, 11, 30, 7));
      expect(occurrences.single.when.weekday, 1);
    },
  );

  test('equal quiet-hour boundaries mean no quiet period', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: false,
        memorizationTimeMinutes: 120,
        activeDays: [1],
        quietStartMinutes: 120,
        quietEndMinutes: 120,
      ),
      now: DateTime(2026, 11, 30),
    );

    expect(occurrences.single.when, DateTime(2026, 11, 30, 2));
  });

  test('memorization and revision use fourteen unique stable IDs', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: true,
        memorizationTimeMinutes: 120,
        revisionTimeMinutes: 180,
        activeDays: [7, 1, 2, 3, 4, 5, 6, 1],
        quietStartMinutes: 1320,
        quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 29),
    );

    expect(occurrences, hasLength(14));
    expect(occurrences.map((item) => item.id).toSet(), hasLength(14));
    expect(
      occurrences.map((item) => item.id),
      containsAll(List<int>.generate(14, (index) => 4700 + index)),
    );
    expect(
      occurrences.every((item) => item.when.isAfter(DateTime(2026, 11, 29))),
      isTrue,
    );
  });
}
