import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/adaptive_planner.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _today = DateTime(2026, 11, 29);
const _profile = HifzProfile(onboardingCompleted: true);
const _preferences = HifzPreferences(
  dailyMinutes: 10,
  studyDays: [1, 2, 3, 4, 5, 6, 7],
);
QuranRange _range(int ayah, [int? end]) =>
    QuranRange.between(surah: 1, startAyah: ayah, endAyah: end ?? ayah);

PlannerResult _plan({
  MemorizationSelections selections = const MemorizationSelections(),
  List<VerseMastery> mastery = const [],
  List<RevisionSchedule> revisions = const [],
  HifzGoalType type = HifzGoalType.surah,
  List<PlannableAyah> revisionAyahs = const [],
}) => AdaptivePlanner.generate(
  profile: _profile,
  goal: HifzGoal(id: 'goal', type: type),
  preferences: _preferences,
  selections: selections,
  mastery: mastery,
  revisions: revisions,
  history: const [],
  goalAyahs: [
    for (var i = 1; i <= 7; i++)
      PlannableAyah(
        ref: QuranRef(surah: 1, ayah: i),
        canonicalText: 'fixture',
        newSeconds: 60,
        revisionSeconds: 30,
      ),
  ],
  revisionAyahs: revisionAyahs,
  date: _today,
  idFactory: () => 'fixture',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'revise-first selection takes priority and is excluded from new work',
    () {
      final result = _plan(
        selections: MemorizationSelections(reviseFirst: [_range(2, 3)]),
      );
      expect(
        result.revisionRanges.expand((r) => r.refs),
        containsAll(_range(2, 3).refs),
      );
      expect(
        result.newRanges.any(
          (r) => r.contains(const QuranRef(surah: 1, ayah: 2)),
        ),
        isFalse,
      );
    },
  );

  test(
    'maintain goal schedules selected memorized passages without mastery records',
    () {
      final result = _plan(
        type: HifzGoalType.maintain,
        selections: MemorizationSelections(memorized: [_range(1, 7)]),
      );
      expect(result.newRanges, isEmpty);
      expect(result.revisionRanges, isNotEmpty);
    },
  );

  test(
    'weak verses without due dates and due mastered verses get revision',
    () {
      final result = _plan(
        mastery: [
          VerseMastery(
            ref: const QuranRef(surah: 1, ayah: 2),
            level: HifzMasteryLevel.needsRevision,
          ),
          VerseMastery(
            ref: const QuranRef(surah: 1, ayah: 3),
            level: HifzMasteryLevel.mastered,
            nextRevisionDate: _today,
          ),
        ],
      );
      expect(
        result.revisionRanges.expand((r) => r.refs),
        containsAll(_range(2, 3).refs),
      );
      expect(
        result.newRanges.expand((r) => r.refs),
        isNot(contains(const QuranRef(surah: 1, ayah: 2))),
      );
    },
  );

  test('long overdue passage is split to fit canonical revision costs', () {
    final result = _plan(
      revisions: [
        RevisionSchedule(
          id: 'revision',
          range: _range(1, 7),
          intervalDays: 1,
          nextDueDate: _today,
        ),
      ],
      revisionAyahs: [
        for (var i = 1; i <= 7; i++)
          PlannableAyah(
            ref: QuranRef(surah: 1, ayah: i),
            canonicalText: 'fixture',
            newSeconds: 90,
            revisionSeconds: 120,
          ),
      ],
    );
    final revision = result.plan.tasks.where(
      (t) => t.type == HifzTaskType.olderRevision,
    );
    expect(revision.single.range.ayahCount, 2);
    expect(revision.single.estimatedSeconds, 240);
    expect(
      result.plan.tasks.fold<int>(
        0,
        (sum, task) => sum + task.estimatedSeconds,
      ),
      lessThanOrEqualTo(600),
    );
  });

  test(
    'self-recitation uses a memorized scope rather than unrelated new work',
    () {
      final memorized = QuranRange.surah(112);
      final result = _plan(
        selections: MemorizationSelections(memorized: [memorized]),
        mastery: [
          VerseMastery(
            ref: const QuranRef(surah: 1, ayah: 1),
            level: HifzMasteryLevel.needsRevision,
          ),
          VerseMastery(
            ref: const QuranRef(surah: 1, ayah: 2),
            level: HifzMasteryLevel.needsRevision,
          ),
          VerseMastery(
            ref: const QuranRef(surah: 1, ayah: 3),
            level: HifzMasteryLevel.needsRevision,
          ),
        ],
      );
      expect(
        result.plan.tasks
            .where((t) => t.type == HifzTaskType.recitationTest)
            .single
            .range,
        memorized,
      );
    },
  );

  test(
    'completion is idempotent and terminal states cannot overwrite history',
    () async {
      final provider = HifzProvider();
      addTearDown(provider.dispose);
      await provider.approveOnboarding(
        profile: _profile,
        goal: HifzGoal(id: 'g', targetRanges: [QuranRange.surah(112)]),
        preferences: _preferences,
        selections: const MemorizationSelections(),
        now: _today,
      );
      final tasks = provider.currentPlan!.tasks;
      await provider.completeTask(tasks.first.id);
      final completedAt = provider.state.tasks.first.completedAt;
      await provider.completeTask(tasks.first.id);
      expect(provider.state.tasks.first.completedAt, completedAt);
      await expectLater(
        provider.skipTask(tasks.first.id, 'changed'),
        throwsStateError,
      );
      await provider.skipTask(tasks[1].id, 'busy');
      await expectLater(provider.completeTask(tasks[1].id), throwsStateError);
      expect(provider.state.mastery, isEmpty);
    },
  );

  test(
    'regeneration keeps both task stores in sync and avoids repeated new work',
    () async {
      final provider = HifzProvider();
      addTearDown(provider.dispose);
      await provider.approveOnboarding(
        profile: _profile,
        goal: HifzGoal(id: 'g', targetRanges: [QuranRange.surah(112)]),
        preferences: _preferences,
        selections: const MemorizationSelections(),
        now: _today,
      );
      final completed = provider.currentPlan!.tasks.first;
      await provider.completeTask(completed.id);
      await provider.regenerateFuturePlan(reason: 'test', now: _today);
      for (final plan in provider.state.plans) {
        for (final task in plan.tasks) {
          expect(provider.state.tasks.firstWhere((t) => t.id == task.id), task);
        }
      }
      final newRefs = provider.currentPlan!.tasks
          .where((t) => t.type == HifzTaskType.newMemorization)
          .expand((t) => t.range.refs)
          .toSet();
      expect(newRefs.intersection(completed.range.refs.toSet()), isEmpty);
      expect(provider.state.mastery, isEmpty);
    },
  );

  test(
    'overdue revisions are allocated before new work within each daily budget',
    () async {
      final repository = HifzRepository();
      await repository.save(
        (await repository.load()).copyWith(
          profile: _profile,
          goal: HifzGoal(id: 'g', targetRanges: [QuranRange.surah(2)]),
          preferences: _preferences,
          tasks: [
            for (var i = 1; i <= 3; i++)
              HifzDailyTask(
                id: 'overdue-$i',
                planId: 'old',
                date: DateTime(2026, 11, 28),
                type: HifzTaskType.olderRevision,
                range: _range(i),
                estimatedSeconds: 30,
                status: HifzTaskStatus.pending,
              ),
          ],
        ),
      );
      final provider = HifzProvider(repository: repository);
      addTearDown(provider.dispose);
      final plan = await provider.regenerateFuturePlan(
        reason: 'test',
        now: _today,
      );
      expect(
        plan.tasks.where((t) => t.type == HifzTaskType.olderRevision),
        isNotEmpty,
      );
      for (final date in plan.tasks.map((t) => t.date).toSet()) {
        final seconds = plan.tasks
            .where((t) => t.date == date)
            .fold<int>(0, (sum, t) => sum + t.estimatedSeconds);
        expect(seconds, lessThanOrEqualTo(600));
      }
      expect(
        provider.state.tasks.where((t) => t.id.startsWith('overdue-')),
        hasLength(3),
      );
    },
  );

  test(
    'complete Quran goal with no explicit ranges generates new work',
    () async {
      final provider = HifzProvider();
      addTearDown(provider.dispose);
      final plan = await provider.approveOnboarding(
        profile: _profile,
        goal: const HifzGoal(id: 'complete', type: HifzGoalType.completeQuran),
        preferences: _preferences,
        selections: const MemorizationSelections(),
        now: _today,
      );
      expect(
        plan.tasks.where((t) => t.type == HifzTaskType.newMemorization),
        isNotEmpty,
      );
      expect(plan.tasks.first.range.start, const QuranRef(surah: 1, ayah: 1));
    },
  );

  test('completed carried revision does not return as overdue work', () async {
    final repository = HifzRepository();
    final today = DateTime.now();
    await repository.save(
      (await repository.load()).copyWith(
        profile: _profile,
        goal: const HifzGoal(id: 'g', type: HifzGoalType.maintain),
        preferences: _preferences,
        tasks: [
          HifzDailyTask(
            id: 'original',
            planId: 'old',
            date: today.subtract(const Duration(days: 2)),
            type: HifzTaskType.olderRevision,
            range: _range(1, 2),
            estimatedSeconds: 60,
            status: HifzTaskStatus.pending,
          ),
          HifzDailyTask(
            id: 'carried',
            planId: 'recent',
            date: today.subtract(const Duration(days: 1)),
            type: HifzTaskType.recentRevision,
            range: _range(1, 2),
            estimatedSeconds: 60,
            status: HifzTaskStatus.completed,
            completedAt: today,
          ),
        ],
      ),
    );
    final provider = HifzProvider(repository: repository);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(provider.overdueTasks, isEmpty);
    final plan = await provider.regenerateFuturePlan(
      reason: 'refresh',
      now: today,
    );
    expect(
      plan.tasks.where((t) => t.type == HifzTaskType.olderRevision),
      isEmpty,
    );
    expect(provider.state.tasks.first.id, 'original');
  });

  test('regenerating before setup is rejected without saving a plan', () async {
    final provider = HifzProvider(quranSource: HifzQuranSource());
    addTearDown(provider.dispose);
    await expectLater(
      provider.regenerateFuturePlan(reason: 'test'),
      throwsStateError,
    );
    expect(provider.state.plans, isEmpty);
  });

  test(
    'recalculating today keeps completed work visible and deducts its time',
    () async {
      final provider = HifzProvider();
      addTearDown(provider.dispose);
      final now = DateTime.now();
      await provider.approveOnboarding(
        profile: _profile,
        goal: HifzGoal(id: 'g', targetRanges: [QuranRange.surah(2)]),
        preferences: _preferences,
        selections: const MemorizationSelections(),
        now: now,
      );
      final first = provider.todayTasks.first;
      await provider.completeTask(first.id);
      await provider.regenerateFuturePlan(reason: 'refresh', now: now);
      expect(provider.todayTasks.map((t) => t.id), contains(first.id));
      expect(
        provider.todayTasks.fold<int>(0, (sum, t) => sum + t.estimatedSeconds),
        lessThanOrEqualTo(600),
      );
    },
  );
}
