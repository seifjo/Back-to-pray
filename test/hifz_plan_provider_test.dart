import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('initial plan is persisted only after onboarding data exists', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await expectLater(provider.generateInitialPlan(), throwsStateError);
  });

  test(
    'approval completes onboarding and saves a real seven-day plan',
    () async {
      SharedPreferences.setMockInitialValues({});
      final provider = HifzProvider();
      final plan = await provider.approveOnboarding(
        profile: const HifzProfile(
          displayName: null,
          level: HifzMemorizationLevel.beginner,
          onboardingCompleted: true,
        ),
        goal: HifzGoal(
          id: 'goal-1',
          type: HifzGoalType.surah,
          targetRanges: [QuranRange.surah(112)],
        ),
        preferences: const HifzPreferences(
          dailyMinutes: 10,
          studyDays: [1, 2, 3, 4, 5, 6, 7],
        ),
        selections: const MemorizationSelections(),
        now: DateTime(2026, 11, 29),
      );
      expect(provider.state.profile?.onboardingCompleted, isTrue);
      expect(provider.state.plans.single.id, plan.id);
      expect(plan.tasks.map((task) => task.date).toSet(), hasLength(7));
    },
  );

  test('completed tasks survive future regeneration', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    var state = await repository.load();
    state = state.copyWith(
      profile: const HifzProfile(
        displayName: null,
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      tasks: [
        HifzDailyTask(
          id: 'completed-history',
          planId: 'old-plan',
          date: DateTime(2026, 11, 28),
          type: HifzTaskType.newMemorization,
          range: QuranRange.surah(112),
          estimatedSeconds: 60,
          status: HifzTaskStatus.completed,
          completedAt: DateTime(2026, 11, 28),
        ),
      ],
    );
    await repository.save(state);
    final provider = HifzProvider(repository: repository);
    await provider.regenerateFuturePlan(reason: 'Availability changed');
    expect(
      provider.state.tasks.where((task) => task.id == 'completed-history'),
      hasLength(1),
    );
    expect(provider.state.plans.last.version, greaterThan(1));
  });

  // --- Appended verification tests (the three tests above stay verbatim) ---

  test(
    'preview returns seven dated days without persisting anything',
    () async {
      SharedPreferences.setMockInitialValues({});
      final provider = HifzProvider(quranSource: HifzQuranSource());
      final preview = await provider.previewInitialPlan(
        profile: const HifzProfile(
          displayName: 'Draft',
          level: HifzMemorizationLevel.beginner,
        ),
        goal: HifzGoal(
          id: 'goal-1',
          type: HifzGoalType.surah,
          targetRanges: [QuranRange.surah(112)],
        ),
        preferences: const HifzPreferences(
          dailyMinutes: 10,
          studyDays: [1, 2, 3, 4, 5, 6, 7],
        ),
        selections: const MemorizationSelections(),
        now: DateTime(2026, 12, 6),
      );

      expect(preview, hasLength(7));
      expect(preview.first.plan.tasks, isNotEmpty);
      expect(
        preview.map((result) => _localDay(result.plan.startDate)).toSet(),
        hasLength(7),
      );
      expect(provider.state.plans, isEmpty);
      expect(provider.state.tasks, isEmpty);
      expect(provider.state.profile, isNull);
      expect((await HifzRepository().load()).plans, isEmpty);
    },
  );

  test('completion and skipping update both task stores', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    final now = DateTime.now();
    await provider.approveOnboarding(
      profile: const HifzProfile(
        displayName: null,
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(
        dailyMinutes: 30,
        studyDays: [1, 2, 3, 4, 5, 6, 7],
      ),
      selections: const MemorizationSelections(),
      now: now,
    );

    final today = provider.todayTasks;
    expect(today.length, greaterThanOrEqualTo(2));
    for (final task in today) {
      expect(_localDay(task.date), _localDay(now));
    }

    final completedId = today.first.id;
    await provider.completeTask(completedId);
    final flatCompleted = provider.state.tasks.firstWhere(
      (task) => task.id == completedId,
    );
    expect(flatCompleted.status, HifzTaskStatus.completed);
    expect(flatCompleted.completedAt, isNotNull);
    final embeddedCompleted = provider.currentPlan!.tasks.firstWhere(
      (task) => task.id == completedId,
    );
    expect(embeddedCompleted.status, HifzTaskStatus.completed);
    expect(embeddedCompleted.completedAt, flatCompleted.completedAt);

    final skippedId = today[1].id;
    await provider.skipTask(skippedId, '  Travelling  ');
    final flatSkipped = provider.state.tasks.firstWhere(
      (task) => task.id == skippedId,
    );
    expect(flatSkipped.status, HifzTaskStatus.skipped);
    expect(flatSkipped.adjustmentReason, 'Travelling');
    expect(
      provider.state.tasks.where((task) => task.id == skippedId),
      hasLength(1),
    );
    expect(
      provider.currentPlan!.tasks
          .firstWhere((task) => task.id == skippedId)
          .status,
      HifzTaskStatus.skipped,
    );
    expect(
      provider.todayTasks.map((task) => task.id),
      isNot(contains(skippedId)),
    );

    await expectLater(provider.skipTask(skippedId, '   '), throwsArgumentError);
    await expectLater(provider.completeTask('missing-task'), throwsStateError);
  });

  test(
    'regeneration reschedules the future and carries three overdue revisions',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = HifzRepository();
      var state = await repository.load();
      state = state.copyWith(
        profile: const HifzProfile(
          displayName: null,
          level: HifzMemorizationLevel.beginner,
          onboardingCompleted: true,
        ),
        goal: HifzGoal(
          id: 'goal-1',
          type: HifzGoalType.surah,
          targetRanges: [QuranRange.surah(112)],
        ),
        preferences: const HifzPreferences(
          dailyMinutes: 10,
          studyDays: [1, 2, 3, 4, 5, 6, 7],
        ),
        tasks: [
          HifzDailyTask(
            id: 'completed-past',
            planId: 'old-plan',
            date: DateTime(2026, 11, 29),
            type: HifzTaskType.newMemorization,
            range: QuranRange.surah(112),
            estimatedSeconds: 60,
            status: HifzTaskStatus.completed,
            completedAt: DateTime(2026, 11, 29),
          ),
          HifzDailyTask(
            id: 'past-new',
            planId: 'old-plan',
            date: DateTime(2026, 11, 30),
            type: HifzTaskType.newMemorization,
            range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 1),
            estimatedSeconds: 60,
            status: HifzTaskStatus.pending,
          ),
          for (final ayah in [1, 2, 3, 4])
            HifzDailyTask(
              id: 'overdue-$ayah',
              planId: 'old-plan',
              date: DateTime(2026, 11, 30 + ayah),
              type: ayah.isEven
                  ? HifzTaskType.recentRevision
                  : HifzTaskType.olderRevision,
              range: QuranRange.between(
                surah: 1,
                startAyah: ayah,
                endAyah: ayah,
              ),
              estimatedSeconds: 30,
              status: HifzTaskStatus.pending,
            ),
          HifzDailyTask(
            id: 'future-task',
            planId: 'old-plan',
            date: DateTime(2026, 12, 8),
            type: HifzTaskType.newMemorization,
            range: QuranRange.between(surah: 112, startAyah: 2, endAyah: 2),
            estimatedSeconds: 60,
            status: HifzTaskStatus.pending,
          ),
        ],
      );
      await repository.save(state);

      final provider = HifzProvider(repository: repository);
      final plan = await provider.regenerateFuturePlan(
        reason: 'Availability changed',
        now: DateTime(2026, 12, 6),
      );

      final carried = plan.tasks
          .where((task) => task.type == HifzTaskType.olderRevision)
          .toList();
      expect(carried, hasLength(3));
      expect(carried.map((task) => task.id).toSet(), hasLength(3));
      for (final task in carried) {
        expect(task.planId, plan.id);
        expect(task.status, HifzTaskStatus.pending);
        expect(_localDay(task.date), DateTime(2026, 12, 6));
        expect(task.estimatedSeconds, greaterThanOrEqualTo(30));
      }

      expect(
        provider.state.tasks
            .firstWhere((task) => task.id == 'future-task')
            .status,
        HifzTaskStatus.rescheduled,
      );
      expect(
        provider.state.tasks.firstWhere((task) => task.id == 'past-new').status,
        HifzTaskStatus.pending,
      );
      expect(
        provider.state.tasks
            .firstWhere((task) => task.id == 'completed-past')
            .status,
        HifzTaskStatus.completed,
      );
      expect(
        provider.state.tasks.map((task) => task.id).toSet(),
        containsAll(<String>[
          'completed-past',
          'past-new',
          'overdue-1',
          'overdue-2',
          'overdue-3',
          'overdue-4',
          'future-task',
        ]),
      );
      expect(provider.currentPlan?.id, plan.id);
      expect(provider.state.plans.single.version, 2);
      expect(plan.adjustmentReason, startsWith('Availability changed'));
    },
  );

  test('revision completion and evaluation persist in one save', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = _FailingSaveRepository(failOnSave: 2);
    final provider = HifzProvider(repository: repository);
    await provider.ready;

    await provider.completeRevision(
      range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 1),
      completed: 1,
      total: 1,
      evaluation: HifzEvaluation.mastered,
    );

    expect(repository.saveCalls, 1);
    expect(provider.state.revisionSessions, hasLength(1));
    expect(provider.state.evaluations, hasLength(1));
    expect(provider.state.mastery, hasLength(1));
  });

  test('failed atomic revision save leaves no partial history', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = _FailingSaveRepository(failOnSave: 1);
    final provider = HifzProvider(repository: repository);
    await provider.ready;

    await expectLater(
      provider.completeRevision(
        range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 1),
        completed: 1,
        total: 1,
        evaluation: HifzEvaluation.mastered,
      ),
      throwsA(isA<HifzStorageException>()),
    );

    expect(repository.saveCalls, 1);
    expect(provider.state.revisionSessions, isEmpty);
    expect(provider.state.evaluations, isEmpty);
    expect(provider.state.mastery, isEmpty);
    expect(provider.state.revisionSchedules, isEmpty);
  });
}

class _FailingSaveRepository extends HifzRepository {
  _FailingSaveRepository({required this.failOnSave});

  final int failOnSave;
  int saveCalls = 0;

  @override
  Future<void> save(HifzState state) async {
    saveCalls++;
    if (saveCalls == failOnSave) {
      throw const HifzStorageException('Injected save failure.');
    }
    await super.save(state);
  }
}

DateTime _localDay(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
