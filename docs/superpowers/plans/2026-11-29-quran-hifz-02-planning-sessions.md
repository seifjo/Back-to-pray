# Quran Hifz Assistant — Part 2: Adaptive Planning and Daily Sessions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Generate and approve realistic adaptive plans, present today's workload, open exact verses in AlNoor's existing reader, and support ayah/group memorization with existing reciter audio.

**Architecture:** Pure planner functions consume canonical ranges, mastery, revision schedules, task history, and text-derived time estimates. `HifzProvider` persists plan versions and task transitions. Screens consume Provider state, delegate reader navigation to `QuranNavigation`, and delegate all reciter playback to the existing `IslamicAudioPlayer`.

**Tech Stack:** Flutter, Provider, SharedPreferences, existing `QuranService`, `QuranMetadata`, `QuranAudioCatalog`, `QuranOfflineStore`, `IslamicAudioPlayer`, `just_audio`, `audio_service`, `uuid`.

**Spec:** `docs/quran_hifz_assistant/PRODUCT_SPECIFICATION.md`

**Depends on:** `docs/superpowers/plans/2026-11-29-quran-hifz-01-foundation.md`

## Global Constraints

- Preserve all pre-existing uncommitted changes and make targeted edits to shared files.
- Do not create a git commit unless the user explicitly requests one.
- Use only canonical text from `QuranService`; never generate or alter Quran text.
- Do not duplicate the Quran reader. Use `QuranNavigation.openAyah` for all reader entry points.
- Do not create a second reciter catalog or audio repository.
- Do not use approximate page mappings. Page mode remains unavailable.
- Planner logic must be deterministic, pure, and independent of Flutter widgets.
- Preserve completed historical tasks and evaluations during every recalculation.
- Do not punish missed days or create unlimited backlog.
- Do not claim guaranteed completion dates or mastery from completed tasks alone.
- All user-visible strings require Arabic and English localization.
- Every task ends with `flutter analyze` and relevant `flutter test` commands.

---

## File Structure

### Created

- `lib/features/hifz/domain/plannable_ayah.dart`: text-derived planning input.
- `lib/features/hifz/domain/adaptive_planner.dart`: deterministic allocation and recalculation.
- `lib/features/hifz/data/hifz_quran_source.dart`: canonical text loading and time estimates.
- `lib/features/hifz/domain/hifz_repetition_queue.dart`: finite repeated track queue builder.
- `lib/features/hifz/services/hifz_listening_coordinator.dart`: global-player coordination.
- `lib/features/hifz/screens/hifz_daily_plan_screen.dart`: today's tasks and progress.
- `lib/features/hifz/screens/hifz_session_screen.dart`: ayah/group memorization experience.
- `lib/features/hifz/widgets/hifz_task_card.dart`: task presentation.
- `lib/features/hifz/widgets/hifz_progress_header.dart`: session progress and time.

### Modified

- `lib/features/hifz/providers/hifz_provider.dart`: plan generation, approval, completion, and recalculation.
- `lib/features/hifz/screens/hifz_onboarding_screen.dart`: connect step 6 to real initial plan generation.
- `lib/features/hifz/screens/hifz_home_screen.dart`: open today's plan and show approved plan summary.
- `lib/l10n/app_localizations.dart`: planner, daily session, and audio copy.

### Tests

- `test/hifz_planner_test.dart`
- `test/hifz_plan_provider_test.dart`
- `test/hifz_daily_plan_test.dart`
- `test/hifz_repetition_queue_test.dart`

---

### Task 1: Canonical text loader and planning estimates

**Files:**
- Create: `lib/features/hifz/domain/plannable_ayah.dart`
- Create: `lib/features/hifz/data/hifz_quran_source.dart`
- Test: `test/hifz_quran_source_test.dart`

**Interfaces:**
- Produces:
  - `class PlannableAyah { QuranRef ref; String canonicalText; int newSeconds; int revisionSeconds; }`
  - `class HifzQuranSource { Future<List<PlannableAyah>> load(QuranRange range); Future<Map<QuranRef, String>> loadRanges(List<QuranRange> ranges); }`
  - `int estimateNewMemorizationSeconds(String canonicalText)`
  - `int estimateRevisionSeconds(String canonicalText)`

- [ ] **Step 1: Write the failing tests**

```dart
import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('time estimates are deterministic and bounded', () {
    expect(estimateNewMemorizationSeconds('قل هو الله أحد'), 45);
    expect(estimateRevisionSeconds('قل هو الله أحد'), 30);
    expect(estimateNewMemorizationSeconds(''), 45);
  });

  test('loads canonical Al-Fatiha text through QuranService', () async {
    final source = HifzQuranSource();
    final ayahs = await source.load(QuranRange.surah(1));
    expect(ayahs.length, 7);
    expect(ayahs.first.ref, const QuranRef(surah: 1, ayah: 1));
    expect(ayahs.first.canonicalText, contains('بِسْمِ'));
    expect(ayahs.every((ayah) => ayah.newSeconds > 0), isTrue);
  });

  test('invalid ranges fail instead of returning placeholder verses', () async {
    final source = HifzQuranSource();
    await expectLater(
      source.load(QuranRange.between(surah: 1, startAyah: 1, endAyah: 99)),
      throwsFormatException,
    );
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_quran_source_test.dart`

Expected: FAIL because the source does not exist.

- [ ] **Step 3: Implement canonical loading**

Inject `QuranService` with a default constructor value for production. Validate the requested range before loading. Load the surah detail once per referenced surah, select the exact ayah indexes, and preserve text unchanged. Count words by splitting on whitespace after removing Quran pause marks only for estimation; the stored `canonicalText` remains untouched. Use `max(45, wordCount * 8)` for new memorization seconds and `max(30, wordCount * 4)` for revision seconds.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_quran_source_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/domain/plannable_ayah.dart lib/features/hifz/data/hifz_quran_source.dart test/hifz_quran_source_test.dart`

Expected: no issues.

---

### Task 2: Deterministic adaptive planner

**Files:**
- Create: `lib/features/hifz/domain/adaptive_planner.dart`
- Test: `test/hifz_planner_test.dart`

**Interfaces:**
- Consumes: `QuranRange`, `QuranRef`, `HifzProfile`, `HifzGoal`, `HifzPreferences`, `MemorizationSelections`, `VerseMastery`, `RevisionSchedule`, `HifzDailyTask`, `PlannableAyah`.
- Produces:
  - `class PlannerResult { HifzPlan plan; List<QuranRange> revisionRanges; List<QuranRange> newRanges; String adjustmentReason; }`
  - `class AdaptivePlanner { static PlannerResult generate({required HifzProfile profile, required HifzGoal goal, required HifzPreferences preferences, required MemorizationSelections selections, required List<VerseMastery> mastery, required List<RevisionSchedule> revisions, required List<HifzDailyTask> history, required List<PlannableAyah> goalAyahs, required DateTime date, required String Function() idFactory}); }`
  - `double recentCompletionRate(List<HifzDailyTask> history, DateTime now)`
  - `int estimateRemainingStudyDays({required int remainingAyahs, required double recentAyahsPerStudyDay})`

- [ ] **Step 1: Write the failing planner tests**

```dart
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
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_planner_test.dart`

Expected: FAIL because the planner does not exist.

- [ ] **Step 3: Implement allocation rules**

Treat a date as a rest day when its weekday is not in `preferences.studyDays`. For study days, set the budget to `dailyMinutes * 60`. Build due revision candidates from `RevisionSchedule.nextDueDate <= date` and mastery entries with `nextRevisionDate <= date`; sort weak/overdue items first and remove duplicate canonical ayahs. Reserve up to 45% of the budget for revision when weak or overdue work exists, otherwise up to 25%. Reserve up to 15% for recent revision from mastery practiced in the last seven days. Calculate recent completion over the previous 28 local calendar days using only completed and pending tasks. When completion is below 60% or at least three weak verses exist, halve the remaining new-memorization allocation and record a clear adjustment reason; at 60–84% completion cap new allocation at 80% of the remainder; at 85% or higher with no weak/overdue pressure use the remainder so workload can grow gradually without exceeding the budget. For `HifzGoalType.maintain`, allocate no new ayahs. Otherwise allocate new ayahs in canonical goal order, excluding ranges already memorized or mastered. Group them according to `portionMode` and `groupSize`. If `separateSessions` is true and budget remains, add a listening task for the selected new range using 60% of its new-memorization estimate. Add a recitation test only when memorized scope exists and at least 20% of the budget remains. Never exceed the budget. Use the injected ID factory and set plan version to the highest historical plan version plus one.

- [ ] **Step 4: Implement estimates without promises**

`estimateRemainingStudyDays` divides remaining new ayahs by the observed ayahs-per-study-day average, with a minimum of one. If there is no history, return `null` so the UI displays an estimate range only after the first completed study days. The UI must label the result as an estimate, never a guaranteed completion date.

- [ ] **Step 5: Run the test and verify it passes**

Run: `flutter test test/hifz_planner_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/domain/adaptive_planner.dart test/hifz_planner_test.dart`

Expected: no issues.

---

### Task 3: Provider plan lifecycle and history-preserving recalculation

**Files:**
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Test: `test/hifz_plan_provider_test.dart`

**Interfaces:**
- Adds:
  - `Future<List<PlannerResult>> previewInitialPlan({required HifzProfile profile, required HifzGoal goal, required HifzPreferences preferences, required MemorizationSelections selections, DateTime? now})`
  - `Future<HifzPlan> approveOnboarding({required HifzProfile profile, required HifzGoal goal, required HifzPreferences preferences, required MemorizationSelections selections, DateTime? now})`
  - `Future<HifzPlan?> generateInitialPlan({DateTime? now})`
  - `Future<HifzPlan> regenerateFuturePlan({required String reason, DateTime? now})`
  - `Future<void> completeTask(String taskId, {HifzEvaluation? evaluation})`
  - `Future<void> skipTask(String taskId, String reason)`
  - `HifzPlan? get currentPlan`
  - `List<HifzDailyTask> get todayTasks`

- [ ] **Step 1: Write the failing provider tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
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

  test('approval completes onboarding and saves a real seven-day plan', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    final plan = await provider.approveOnboarding(
      profile: const HifzProfile(
        displayName: null, level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1', type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 10, studyDays: [1, 2, 3, 4, 5, 6, 7]),
      selections: const MemorizationSelections(),
      now: DateTime(2026, 11, 29),
    );
    expect(provider.state.profile?.onboardingCompleted, isTrue);
    expect(provider.state.plans.single.id, plan.id);
    expect(plan.tasks.map((task) => task.date).toSet(), hasLength(7));
  });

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
    expect(provider.state.tasks.where((task) => task.id == 'completed-history'), hasLength(1));
    expect(provider.state.plans.last.version, greaterThan(1));
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_plan_provider_test.dart`

Expected: FAIL because plan lifecycle methods do not exist.

- [ ] **Step 3: Implement plan generation**

Allow repository injection in `HifzProvider` for tests. Each plan method awaits `provider.ready` before reading state and enqueues its state mutation through the provider's serialized update path. Load canonical goal ayahs once, call `AdaptivePlanner.generate` for each of the next seven local dates, and combine those daily results into one versioned `HifzPlan` with a preferences snapshot. `generateInitialPlan` throws `StateError` when profile, goal, or onboarding completion is missing, then appends and saves the plan and its tasks. `previewInitialPlan` performs the same seven-day calculation from supplied draft answers but never persists or changes `onboardingCompleted`. `approveOnboarding` validates the drafts and saves the completed profile, goal, preferences, selections, plan, and tasks in one repository write; a save failure leaves the prior state unchanged. `regenerateFuturePlan` marks unfinished tasks dated today or later as `rescheduled`, leaves all completed and past tasks unchanged, generates a new seven-calendar-day plan, appends it, and saves. Missed past pending tasks remain visible as overdue; at most the three most recent overdue revision tasks are carried into the new plan, while older overdue items stay in history and the weak-verse/revision screens. Record the caller-provided reason and planner adjustments.

- [ ] **Step 4: Implement task transitions**

`completeTask` sets status to completed and `completedAt` only after a successful save. When an evaluation is supplied, append a `MemorizationEvaluation` in Part 3; Part 2 updates task state only. `skipTask` requires a non-empty reason, sets status to skipped, and never deletes the task. `currentPlan` is the last plan by `generatedAt` then version. `todayTasks` filters the current plan by local date and excludes skipped/rescheduled tasks.

- [ ] **Step 5: Run the test and verify it passes**

Run: `flutter test test/hifz_plan_provider_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/providers/hifz_provider.dart test/hifz_plan_provider_test.dart`

Expected: no issues.

---

### Task 4: Daily plan screen and existing-reader integration

**Files:**
- Create: `lib/features/hifz/widgets/hifz_task_card.dart`
- Create: `lib/features/hifz/widgets/hifz_progress_header.dart`
- Create: `lib/features/hifz/screens/hifz_daily_plan_screen.dart`
- Modify: `lib/features/hifz/screens/hifz_home_screen.dart`
- Modify: `lib/features/hifz/screens/hifz_onboarding_screen.dart`
- Modify: `lib/l10n/app_localizations.dart`
- Test: `test/hifz_daily_plan_test.dart`

**Interfaces:**
- Produces:
  - `class HifzDailyPlanScreen extends StatelessWidget`
  - `class HifzTaskCard extends StatelessWidget`
  - `class HifzProgressHeader extends StatelessWidget`
  - Task cards call `QuranNavigation.openAyah(context, surahNumber: task.range.start.surah, ayahNumber: task.range.start.ayah, ayahTo: task.range.end.surah == task.range.start.surah ? task.range.end.ayah : null)` for same-surah ranges.
  - Cross-surah tasks open at their exact start reference and display the full range label.

- [ ] **Step 1: Write the failing widget tests**

```dart
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_daily_plan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('daily screen shows empty state when no plan is approved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HifzDailyPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No approved plan'), findsOneWidget);
  });

  testWidgets('daily screen shows task range, duration, and progress', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repository = HifzRepository();
    final task = HifzDailyTask(
      id: 'task-1', planId: 'plan-1', date: today,
      type: HifzTaskType.newMemorization, range: QuranRange.surah(112),
      estimatedSeconds: 240, status: HifzTaskStatus.pending,
    );
    await repository.save((await repository.load()).copyWith(
      plans: [HifzPlan(
        id: 'plan-1', version: 1, generatedAt: today, startDate: today,
        dailyMinutes: 10, preferencesSnapshot: const HifzPreferences(),
        tasks: [task], adjustmentReason: 'Initial plan',
      )],
    ));
    final provider = HifzProvider(repository: repository);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HifzDailyPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzProgressHeader), findsOneWidget);
    expect(find.byKey(const Key('hifz-task-task-1')), findsOneWidget);
    expect(find.textContaining('4'), findsWidgets);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_daily_plan_test.dart`

Expected: FAIL because the daily screen does not exist.

- [ ] **Step 3: Implement the daily screen**

Show loading, storage-error, no-plan, rest-day, and populated states. The populated state shows total estimated minutes, completed/total tasks, new/revision/listening/test sections, and an overdue banner. Each `HifzTaskCard` uses `Key('hifz-task-${task.id}')` and displays localized surah name, ayah range, task type, duration, and status. Tapping a task opens the existing reader using `QuranNavigation.openAyah`. Add a separate session action that opens `HifzSessionScreen` for the first incomplete new/listening task. Do not create a reader inside the Hifz module.

- [ ] **Step 4: Connect onboarding approval and home navigation**

When onboarding enters step 6, call `previewInitialPlan` with the current draft answers and show loading/error/retry states. Display the seven-day daily workload, today's new/revision/listening/test minutes, weekly targets, estimate range when available, and planner adjustment reasons without activating the plan. Replace the Part 1 placeholder approval action with `approveOnboarding`, which saves onboarding and the approved plan atomically. On success, open `HifzHomeScreen`; on failure, keep the user on step 6 with the error and retry action. Add a “خطة اليوم / Today's plan” card on the home screen that opens `HifzDailyPlanScreen`.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_daily_plan_test.dart test/hifz_onboarding_test.dart test/quran_navigation_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/screens/hifz_daily_plan_screen.dart lib/features/hifz/widgets/hifz_task_card.dart lib/features/hifz/widgets/hifz_progress_header.dart test/hifz_daily_plan_test.dart`

Expected: no issues.

---

### Task 5: Ayah and grouped memorization session

**Files:**
- Create: `lib/features/hifz/screens/hifz_session_screen.dart`
- Modify: `lib/features/hifz/screens/hifz_daily_plan_screen.dart`
- Test: `test/hifz_session_test.dart`

**Interfaces:**
- Produces:
  - `class HifzSessionScreen extends StatefulWidget { final HifzDailyTask task; final bool revisionMode; }` with `revisionMode` defaulting to false.
  - Session loads `List<PlannableAyah>` for `task.range` through `HifzQuranSource`.
  - Session emits `onTaskCompleted` only after the user explicitly completes the final ayah/group.

- [ ] **Step 1: Write the failing widget tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_session_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ayah mode hides and reveals canonical text', (tester) async {
    final task = HifzDailyTask(
      id: 'task-1', planId: 'plan-1', date: DateTime(2026, 11, 29),
      type: HifzTaskType.newMemorization, range: QuranRange.surah(1),
      estimatedSeconds: 120, status: HifzTaskStatus.pending,
    );
    await tester.pumpWidget(MaterialApp(home: HifzSessionScreen(task: task)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hifz-canonical-text')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hifz-hide-text')));
    await tester.pump();
    expect(find.byKey(const Key('hifz-canonical-text')), findsNothing);
    await tester.tap(find.byKey(const Key('hifz-reveal-text')));
    await tester.pump();
    expect(find.byKey(const Key('hifz-canonical-text')), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_session_test.dart`

Expected: FAIL because the session screen does not exist.

- [ ] **Step 3: Implement session behavior**

Load canonical ayahs and show loading/error states. Ayah mode displays one ayah at a time; group mode displays the configured group. Provide previous/next controls, hide/reveal, a range label, and progress. The text widget uses `TextDirection.rtl` and `AppTheme.quranArabic` without modifying the string. “Open in reader” calls `QuranNavigation.openAyah` for the current ayah. The final action calls `onTaskCompleted`; it does not silently mark earlier ayahs mastered. Page mode is not rendered because no reliable page mapping exists.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_session_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/screens/hifz_session_screen.dart test/hifz_session_test.dart`

Expected: no issues.

---

### Task 6: Finite reciter repetition using the existing player

**Files:**
- Create: `lib/features/hifz/domain/hifz_repetition_queue.dart`
- Create: `lib/features/hifz/services/hifz_listening_coordinator.dart`
- Modify: `lib/features/hifz/screens/hifz_session_screen.dart`
- Test: `test/hifz_repetition_queue_test.dart`

**Interfaces:**
- Produces:
  - `class HifzRepetitionQueue { static List<IslamicAudioTrack> build({required List<IslamicAudioTrack> sourceTracks, required int repetitions}); }`
  - `class HifzListeningCoordinator { Future<void> playRange(QuranRange range, {int? repetitions}); Future<void> stop(); }`
  - Coordinator constructor accepts `IslamicAudioPlayer`, `QuranAudioSettingsProvider`, and `QuranOfflineStore` access through existing static APIs.

- [ ] **Step 1: Write the failing queue tests**

```dart
import 'package:back_to_prayer/core/services/quran_audio_catalog.dart';
import 'package:back_to_prayer/data/quran_reciters_catalog.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_repetition_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a finite queue with unique repeat IDs', () {
    final reciter = QuranRecitersCatalog.defaultReciter;
    final track = QuranAudioCatalog.ayah(
      surahNumber: 1,
      surahNameEn: 'Al-Fatiha',
      surahNameAr: 'الفاتحة',
      ayahNumber: 1,
      absoluteAyah: 1,
      reciter: reciter,
    )!;
    final queue = HifzRepetitionQueue.build(sourceTracks: [track], repetitions: 3);
    expect(queue, hasLength(3));
    expect(queue.map((item) => item.id).toSet(), hasLength(3));
    expect(queue.every((item) => item.streamUrl == track.streamUrl), isTrue);
    expect(queue.every((item) => item.extras['reciterId'] == reciter.id), isTrue);
  });

  test('repetition count is clamped to a safe finite range', () {
    final reciter = QuranRecitersCatalog.defaultReciter;
    final track = QuranAudioCatalog.ayah(
      surahNumber: 1,
      surahNameEn: 'Al-Fatiha',
      surahNameAr: 'الفاتحة',
      ayahNumber: 1,
      absoluteAyah: 1,
      reciter: reciter,
    )!;
    expect(HifzRepetitionQueue.build(sourceTracks: [track], repetitions: 0), isEmpty);
    expect(HifzRepetitionQueue.build(sourceTracks: [track], repetitions: 99), hasLength(20));
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_repetition_queue_test.dart`

Expected: FAIL because the queue builder does not exist.

- [ ] **Step 3: Implement the queue builder**

Clamp repetitions to 1–20; zero returns an empty queue. For each source track and repetition index, construct a new `IslamicAudioTrack` with the same metadata and an ID suffix `_hifz_$repeatIndex`. Preserve all extras, including reciter, surah, ayah, absolute ayah, and quality. Unique IDs prevent duplicate queue-item identity and avoid resuming a saved position from a previous repetition. Do not change the source catalog IDs.

- [ ] **Step 4: Implement the coordinator**

Validate the range and reciter ayah availability. Build source tracks through `QuranAudioCatalog.ayah`, using `QuranAudioCatalog.absoluteAyahNumber` and the selected reciter/quality from `QuranAudioSettingsProvider`. Resolve downloaded ayahs through `QuranOfflineStore.isAyahSaved` and `ayahFile`, keyed by each repeated track ID. Set repeat mode to none and shuffle off, call `IslamicAudioPlayer.playQueue`, and expose a stop method that stops only the Hifz-initiated queue. If any selected ayah has no audio, show the existing localized unavailable message and do not start partial playback.

- [ ] **Step 5: Connect session controls**

Add play/repeat, stop, previous ayah, and next ayah actions to `HifzSessionScreen`. Use the user's configured repetition count by default and allow 1–20. Preserve existing global-player speed controls and do not create a new reciter player.

- [ ] **Step 6: Run tests and verify they pass**

Run: `flutter test test/hifz_repetition_queue_test.dart test/global_audio_player_test.dart test/quran_reciters_test.dart test/hifz_session_test.dart`

Expected: PASS.

- [ ] **Step 7: Analyze**

Run: `flutter analyze lib/features/hifz/domain/hifz_repetition_queue.dart lib/features/hifz/services/hifz_listening_coordinator.dart lib/features/hifz/screens/hifz_session_screen.dart test/hifz_repetition_queue_test.dart`

Expected: no issues.

---

## Part 2 Completion Gate

- Initial onboarding generates and persists a real approved plan.
- Different daily budgets produce plans within the minute budget.
- Weak/overdue revision reduces new memorization.
- Missed days reschedule realistically without deleting completed history.
- Daily tasks display canonical ranges, duration, status, and progress.
- Task taps open the existing Quran reader at the correct ayah.
- Ayah and group sessions load canonical text and support hide/reveal.
- Finite reciter repetition uses existing tracks and the shared player.
- Existing reader, reciter, global audio, navigation, and Quran integrity tests still pass.
