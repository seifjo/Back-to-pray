import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile and preferences roundtrip through JSON', () {
    const profile = HifzProfile(
      displayName: 'Saif',
      level: HifzMemorizationLevel.surahs,
      onboardingCompleted: true,
    );
    final restored = HifzProfile.fromJson(profile.toJson());
    expect(restored, profile);

    const preferences = HifzPreferences(
      dailyMinutes: 20,
      studyDays: [1, 2, 3, 4, 5],
      studyTimeMinutes: 120,
      separateSessions: true,
      portionMode: HifzPortionMode.group,
      groupSize: 3,
      reciterId: 'mishary-alafasy',
      repetitions: 3,
    );
    expect(HifzPreferences.fromJson(preferences.toJson()), preferences);
  });

  test('unknown enum values fall back to safe defaults', () {
    final profile = HifzProfile.fromJson({
      'displayName': null,
      'level': 'future-level',
      'onboardingCompleted': false,
    });
    expect(profile.level, HifzMemorizationLevel.beginner);
  });

  test('invalid study days and durations are clamped', () {
    const preferences = HifzPreferences(
      dailyMinutes: 0,
      studyDays: [0, 8, 2],
      studyTimeMinutes: 2000,
      separateSessions: false,
      portionMode: HifzPortionMode.ayah,
      groupSize: 0,
      reciterId: '',
      repetitions: 0,
    );
    expect(preferences.dailyMinutes, 10);
    expect(preferences.studyDays, [2]);
    expect(preferences.studyTimeMinutes, 1439);
    expect(preferences.groupSize, 1);
    expect(preferences.repetitions, 1);
  });

  test('goal roundtrips ordered ranges and date through JSON', () {
    const firstRange = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 7),
    );
    const secondRange = QuranRange(
      start: QuranRef(surah: 2, ayah: 1),
      end: QuranRef(surah: 2, ayah: 5),
    );
    final goal = HifzGoal(
      id: 'goal-1',
      type: HifzGoalType.multipleJuz,
      targetRanges: [firstRange, secondRange],
      targetDate: DateTime.utc(2027, 1, 31),
    );

    expect(goal.toJson(), {
      'id': 'goal-1',
      'type': 'multipleJuz',
      'targetRanges': [
        {
          'start': {'surah': 1, 'ayah': 1},
          'end': {'surah': 1, 'ayah': 7},
        },
        {
          'start': {'surah': 2, 'ayah': 1},
          'end': {'surah': 2, 'ayah': 5},
        },
      ],
      'targetDate': '2027-01-31T00:00:00.000Z',
    });
    expect(HifzGoal.fromJson(goal.toJson()), goal);
  });

  test('memorization selections roundtrip ordered ranges through JSON', () {
    const firstRange = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 3),
    );
    const secondRange = QuranRange(
      start: QuranRef(surah: 2, ayah: 1),
      end: QuranRef(surah: 2, ayah: 3),
    );
    const selections = MemorizationSelections(
      memorized: [firstRange, secondRange],
      reviseFirst: [secondRange, firstRange],
    );

    expect(selections.toJson(), {
      'memorized': [
        {
          'start': {'surah': 1, 'ayah': 1},
          'end': {'surah': 1, 'ayah': 3},
        },
        {
          'start': {'surah': 2, 'ayah': 1},
          'end': {'surah': 2, 'ayah': 3},
        },
      ],
      'reviseFirst': [
        {
          'start': {'surah': 2, 'ayah': 1},
          'end': {'surah': 2, 'ayah': 3},
        },
        {
          'start': {'surah': 1, 'ayah': 1},
          'end': {'surah': 1, 'ayah': 3},
        },
      ],
    });
    expect(MemorizationSelections.fromJson(selections.toJson()), selections);
  });

  test('malformed ranges are skipped without losing valid siblings', () {
    const firstRange = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 3),
    );
    const secondRange = QuranRange(
      start: QuranRef(surah: 2, ayah: 1),
      end: QuranRef(surah: 2, ayah: 3),
    );
    final rawRanges = <Object?>[
      {
        'start': {'surah': 1, 'ayah': 1},
        'end': {'surah': 1, 'ayah': 3},
      },
      null,
      'not-a-range',
      {
        'start': {'surah': 1, 'ayah': 1},
      },
      {
        'start': {'surah': '1', 'ayah': 1},
        'end': {'surah': 1, 'ayah': 2},
      },
      {
        'start': {'surah': 0, 'ayah': 0},
        'end': {'surah': 1, 'ayah': 2},
      },
      {
        'start': {'surah': 1, 'ayah': 5},
        'end': {'surah': 1, 'ayah': 4},
      },
      {
        'start': {'surah': 2, 'ayah': 1},
        'end': {'surah': 2, 'ayah': 3},
      },
    ];

    final goal = HifzGoal.fromJson({
      'id': 'legacy-goal',
      'targetRanges': rawRanges,
    });
    final selections = MemorizationSelections.fromJson({
      'memorized': rawRanges,
      'reviseFirst': rawRanges,
    });

    expect(goal.targetRanges, [firstRange, secondRange]);
    expect(selections.memorized, [firstRange, secondRange]);
    expect(selections.reviseFirst, [firstRange, secondRange]);
  });

  test('goal and selection equality and hashes respect range order', () {
    const firstRange = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 3),
    );
    const secondRange = QuranRange(
      start: QuranRef(surah: 2, ayah: 1),
      end: QuranRef(surah: 2, ayah: 3),
    );
    final targetDate = DateTime.utc(2027, 1, 31);
    final goal = HifzGoal(
      id: 'ordered-goal',
      targetRanges: [firstRange, secondRange],
      targetDate: targetDate,
    );
    final equalGoal = HifzGoal(
      id: 'ordered-goal',
      targetRanges: [firstRange, secondRange],
      targetDate: targetDate,
    );
    final reorderedGoal = goal.copyWith(
      targetRanges: [secondRange, firstRange],
    );

    expect(equalGoal, goal);
    expect(equalGoal.hashCode, goal.hashCode);
    expect(reorderedGoal, isNot(goal));
    expect(reorderedGoal.hashCode, isNot(goal.hashCode));

    const selections = MemorizationSelections(
      memorized: [firstRange, secondRange],
      reviseFirst: [secondRange, firstRange],
    );
    const equalSelections = MemorizationSelections(
      memorized: [firstRange, secondRange],
      reviseFirst: [secondRange, firstRange],
    );
    final reorderedMemorized = selections.copyWith(
      memorized: [secondRange, firstRange],
    );
    final reorderedReviseFirst = selections.copyWith(
      reviseFirst: [firstRange, secondRange],
    );

    expect(equalSelections, selections);
    expect(equalSelections.hashCode, selections.hashCode);
    expect(reorderedMemorized, isNot(selections));
    expect(reorderedMemorized.hashCode, isNot(selections.hashCode));
    expect(reorderedReviseFirst, isNot(selections));
    expect(reorderedReviseFirst.hashCode, isNot(selections.hashCode));
  });

  test('copyWith can explicitly clear nullable fields', () {
    const profile = HifzProfile(displayName: 'Saif');
    expect(profile.copyWith().displayName, 'Saif');
    expect(profile.copyWith(displayName: null).displayName, isNull);

    final goal = HifzGoal(
      id: 'dated-goal',
      targetDate: DateTime.utc(2027, 1, 31),
    );
    expect(goal.copyWith().targetDate, goal.targetDate);
    expect(goal.copyWith(targetDate: null).targetDate, isNull);
  });
}
