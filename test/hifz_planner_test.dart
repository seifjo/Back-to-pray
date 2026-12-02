import 'package:back_to_prayer/features/hifz/domain/adaptive_planner.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final profile = const HifzProfile(
    displayName: null,
    level: HifzMemorizationLevel.beginner,
    onboardingCompleted: true,
  );
  final goal = HifzGoal(
    id: 'goal-1',
    type: HifzGoalType.surah,
    targetRanges: [QuranRange.surah(112)],
  );
  final ayahs = [
    for (var i = 1; i <= 8; i++)
      PlannableAyah(
        ref: QuranRef(surah: 112, ayah: i),
        canonicalText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
        newSeconds: 60,
        revisionSeconds: 30,
      ),
  ];

  test('rest days generate no tasks', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: goal,
      preferences: const HifzPreferences(studyDays: [1, 2, 3]),
      selections: const MemorizationSelections(),
      mastery: const [],
      revisions: const [],
      history: const [],
      goalAyahs: ayahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'task-1',
    );
    expect(result.plan.tasks, isEmpty);
    expect(result.adjustmentReason, contains('rest'));
  });

  test('ten minute plan stays within budget', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: goal,
      preferences: const HifzPreferences(dailyMinutes: 10, studyDays: [7]),
      selections: const MemorizationSelections(),
      mastery: const [],
      revisions: const [],
      history: const [],
      goalAyahs: ayahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'task-1',
    );
    final seconds = result.plan.tasks.fold<int>(0, (sum, task) => sum + task.estimatedSeconds);
    expect(seconds, lessThanOrEqualTo(600));
    expect(result.newRanges, isNotEmpty);
  });

  test('weak verses reduce new memorization compared with the same clear workload', () {
    final preferences = const HifzPreferences(dailyMinutes: 30, studyDays: [7]);
    PlannerResult generate({List<VerseMastery> mastery = const []}) => AdaptivePlanner.generate(
      profile: profile,
      goal: goal,
      preferences: preferences,
      selections: const MemorizationSelections(),
      mastery: mastery,
      revisions: const [],
      history: const [],
      goalAyahs: ayahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'task-1',
    );

    final baseline = generate();
    final mastery = [
      for (var i = 1; i <= 3; i++)
        VerseMastery(
          ref: QuranRef(surah: 112, ayah: i),
          level: HifzMasteryLevel.needsRevision,
          revisionAttempts: 3,
          nextRevisionDate: DateTime(2026, 11, 28),
        ),
    ];
    final result = generate(mastery: mastery);
    int newSeconds(PlannerResult plan) => plan.plan.tasks
        .where((task) => task.type == HifzTaskType.newMemorization)
        .fold<int>(0, (sum, task) => sum + task.estimatedSeconds);
    expect(baseline.newRanges, isNotEmpty);
    expect(result.revisionRanges, isNotEmpty);
    expect(newSeconds(result), lessThan(newSeconds(baseline)));
    expect(result.adjustmentReason, contains('weak'));
  });

  test('maintain goal never schedules new memorization', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: HifzGoal(
        id: 'goal-maintain', type: HifzGoalType.maintain,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30, studyDays: [7]),
      selections: MemorizationSelections(memorized: [QuranRange.surah(112)]),
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.memorized,
          nextRevisionDate: DateTime(2026, 11, 29),
        ),
      ],
      revisions: const [], history: const [], goalAyahs: ayahs,
      date: DateTime(2026, 11, 29), idFactory: () => 'task-1',
    );
    expect(result.newRanges, isEmpty);
    expect(result.revisionRanges, isNotEmpty);
  });

  test('completion rate ignores skipped and future tasks', () {
    final now = DateTime(2026, 11, 29);
    final history = [
      HifzDailyTask(
        id: 'done', planId: 'p', date: DateTime(2026, 11, 28),
        type: HifzTaskType.newMemorization, range: QuranRange.surah(112),
        estimatedSeconds: 60, status: HifzTaskStatus.completed,
      ),
      HifzDailyTask(
        id: 'pending', planId: 'p', date: DateTime(2026, 11, 28),
        type: HifzTaskType.recentRevision, range: QuranRange.surah(112),
        estimatedSeconds: 30, status: HifzTaskStatus.pending,
      ),
    ];
    expect(recentCompletionRate(history, now), 0.5);
  });

  test('remaining study days is an estimate and null without history', () {
    expect(
      estimateRemainingStudyDays(remainingAyahs: 20, recentAyahsPerStudyDay: 0),
      isNull,
    );
    expect(
      estimateRemainingStudyDays(remainingAyahs: 21, recentAyahsPerStudyDay: 5),
      5,
    );
    expect(
      estimateRemainingStudyDays(remainingAyahs: 22, recentAyahsPerStudyDay: 5),
      5,
    );
  });

  test('group portions never cross a surah boundary', () {
    final goalAyahs = [
      for (var i = 1; i <= 4; i++)
        PlannableAyah(
          ref: QuranRef(surah: 112, ayah: i),
          canonicalText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          newSeconds: 60,
          revisionSeconds: 30,
        ),
      for (var i = 1; i <= 5; i++)
        PlannableAyah(
          ref: QuranRef(surah: 113, ayah: i),
          canonicalText: 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
          newSeconds: 60,
          revisionSeconds: 30,
        ),
    ];
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: HifzGoal(
        id: 'goal-two-surahs',
        targetRanges: [QuranRange.surah(112), QuranRange.surah(113)],
      ),
      preferences: const HifzPreferences(
        dailyMinutes: 10,
        studyDays: [7],
        portionMode: HifzPortionMode.group,
        groupSize: 3,
      ),
      selections: const MemorizationSelections(),
      mastery: const [],
      revisions: const [],
      history: const [],
      goalAyahs: goalAyahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    expect(result.newRanges, [
      QuranRange.between(surah: 112, startAyah: 1, endAyah: 3),
      QuranRange.between(surah: 112, startAyah: 4, endAyah: 4),
      QuranRange.between(surah: 113, startAyah: 1, endAyah: 3),
      QuranRange.between(surah: 113, startAyah: 4, endAyah: 5),
    ]);
  });

  test('recent completion below target reduces new work within the budget', () {
    final goalAyahs = [
      for (var i = 1; i <= 7; i++)
        PlannableAyah(
          ref: QuranRef(surah: 1, ayah: i),
          canonicalText: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          newSeconds: 400,
          revisionSeconds: 30,
        ),
    ];
    PlannerResult plan(List<HifzDailyTask> history) => AdaptivePlanner.generate(
      profile: profile,
      goal: HifzGoal(
        id: 'goal-fatiha',
        targetRanges: [QuranRange.surah(1)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30, studyDays: [7]),
      selections: const MemorizationSelections(),
      mastery: const [],
      revisions: const [],
      history: history,
      goalAyahs: goalAyahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    final history = [
      for (var i = 0; i < 7; i++)
        HifzDailyTask(
          id: 'completed-$i',
          planId: 'p',
          date: DateTime(2026, 11, 28),
          type: HifzTaskType.newMemorization,
          range: QuranRange.surah(112),
          estimatedSeconds: 60,
          status: HifzTaskStatus.completed,
        ),
      for (var i = 0; i < 3; i++)
        HifzDailyTask(
          id: 'pending-$i',
          planId: 'p',
          date: DateTime(2026, 11, 28),
          type: HifzTaskType.newMemorization,
          range: QuranRange.surah(112),
          estimatedSeconds: 60,
          status: HifzTaskStatus.pending,
        ),
    ];
    int newSeconds(PlannerResult result) => result.plan.tasks
        .where((task) => task.type == HifzTaskType.newMemorization)
        .fold<int>(0, (sum, task) => sum + task.estimatedSeconds);

    final baseline = plan(const []);
    final reduced = plan(history);
    expect(recentCompletionRate(history, DateTime(2026, 11, 29)), closeTo(0.7, 1e-9));
    expect(newSeconds(baseline), 1600);
    expect(newSeconds(reduced), 1200);
    expect(
      newSeconds(reduced),
      lessThanOrEqualTo(reduced.plan.dailyMinutes * 60 * 0.8),
    );
    expect(
      reduced.adjustmentReason,
      contains('recent completion below target'),
    );
  });

  test('optional tasks never exceed the daily budget', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: goal,
      preferences: const HifzPreferences(
        dailyMinutes: 10,
        studyDays: [7],
        separateSessions: true,
      ),
      selections: MemorizationSelections(memorized: [QuranRange.surah(113)]),
      mastery: const [],
      revisions: const [],
      history: const [],
      goalAyahs: ayahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    final types = result.plan.tasks.map((task) => task.type).toList();
    final total = result.plan.tasks.fold<int>(
      0,
      (sum, task) => sum + task.estimatedSeconds,
    );
    expect(types, contains(HifzTaskType.listening));
    expect(types, contains(HifzTaskType.recitationTest));
    expect(total, lessThanOrEqualTo(600));
  });

  test('plans are deterministic, versioned, and skip impossible ayahs', () {
    var counter = 0;
    PlannerResult generate() {
      counter = 0;
      return AdaptivePlanner.generate(
        profile: profile,
        goal: goal,
        preferences: const HifzPreferences(dailyMinutes: 10, studyDays: [7]),
        selections: const MemorizationSelections(),
        mastery: const [],
        revisions: const [],
        history: const [],
        goalAyahs: ayahs,
        date: DateTime(2026, 11, 29),
        idFactory: () => 'id-${counter++}',
        highestPlanVersion: 4,
      );
    }

    final first = generate();
    final second = generate();
    expect(first.plan.version, 5);
    expect(first.plan, second.plan);
    expect(first.plan.id, 'id-0');
    expect(first.plan.tasks.map((task) => task.id).toList(), [
      'id-1',
      'id-2',
      'id-3',
      'id-4',
    ]);
    expect(first.plan.tasks.every((task) => task.range.isValid), isTrue);
    expect(first.newRanges.every((range) => range.end.ayah <= 4), isTrue);
    expect(first.adjustmentReason, isNotNull);
  });

  test('the same due verse is revised once', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: goal,
      preferences: const HifzPreferences(dailyMinutes: 10, studyDays: [7]),
      selections: const MemorizationSelections(),
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          level: HifzMasteryLevel.practiced,
          nextRevisionDate: DateTime(2026, 11, 29),
        ),
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          level: HifzMasteryLevel.needsRevision,
          nextRevisionDate: DateTime(2026, 11, 28),
        ),
      ],
      revisions: const [],
      history: const [],
      goalAyahs: ayahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    expect(result.revisionRanges, [
      QuranRange.between(surah: 112, startAyah: 2, endAyah: 2),
    ]);
  });

  test('history window uses local calendar days', () {
    final history = [
      HifzDailyTask(
        id: 'oldest-completed',
        planId: 'p',
        date: DateTime(2026, 11, 2),
        type: HifzTaskType.newMemorization,
        range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 1),
        estimatedSeconds: 60,
        status: HifzTaskStatus.completed,
      ),
      HifzDailyTask(
        id: 'oldest-pending',
        planId: 'p',
        date: DateTime(2026, 11, 2),
        type: HifzTaskType.recentRevision,
        range: QuranRange.between(surah: 112, startAyah: 2, endAyah: 2),
        estimatedSeconds: 30,
        status: HifzTaskStatus.pending,
      ),
    ];
    expect(recentCompletionRate(history, DateTime(2026, 11, 29)), 0.5);
  });

  test('a revision due tomorrow is not scheduled today', () {
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: HifzGoal(
        id: 'goal-local-day',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(
        dailyMinutes: 30,
        studyDays: [1, 2, 3, 4, 5, 6, 7],
      ),
      selections: const MemorizationSelections(),
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.needsRevision,
          nextRevisionDate: DateTime(2026, 11, 30),
        ),
      ],
      revisions: const [],
      history: const [],
      goalAyahs: [
        const PlannableAyah(
          ref: QuranRef(surah: 112, ayah: 1),
          canonicalText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          newSeconds: 60,
          revisionSeconds: 30,
        ),
      ],
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    expect(result.revisionRanges, isEmpty);
    expect(
      result.plan.tasks.where(
        (task) => task.type == HifzTaskType.olderRevision,
      ),
      isEmpty,
    );
  });

  test('group chunks never bridge an excluded ayah', () {
    final goalAyahs = [
      for (var i = 1; i <= 4; i++)
        PlannableAyah(
          ref: QuranRef(surah: 112, ayah: i),
          canonicalText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          newSeconds: 60,
          revisionSeconds: 30,
        ),
    ];
    final result = AdaptivePlanner.generate(
      profile: profile,
      goal: HifzGoal(
        id: 'goal-gap',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(
        dailyMinutes: 30,
        studyDays: [1, 2, 3, 4, 5, 6, 7],
        portionMode: HifzPortionMode.group,
        groupSize: 3,
      ),
      selections: MemorizationSelections(
        memorized: [QuranRange.between(surah: 112, startAyah: 2, endAyah: 2)],
      ),
      mastery: const [],
      revisions: const [],
      history: const [],
      goalAyahs: goalAyahs,
      date: DateTime(2026, 11, 29),
      idFactory: () => 'id',
    );
    expect(result.newRanges, [
      QuranRange.between(surah: 112, startAyah: 1, endAyah: 1),
      QuranRange.between(surah: 112, startAyah: 3, endAyah: 4),
    ]);
    expect(
      result.newRanges.any(
        (range) => range.contains(const QuranRef(surah: 112, ayah: 2)),
      ),
      isFalse,
    );
  });
}

// The frozen brief uses `final x = const Y(...)` in the copied assertions;
// rewriting those declarations would break the byte-for-byte copy, so the
// style lint is suppressed for this file only.
// ignore_for_file: prefer_const_declarations
