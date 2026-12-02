# Quran Hifz Assistant — Part 4: Dashboard, Reminders, Polish, and Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Complete the five-tab Hifz experience with accurate progress statistics, privacy controls, non-duplicating reminders, accessibility/polish, required documentation, and full regression/build evidence.

**Architecture:** Statistics are recomputed from canonical references, mastery, tasks, evaluations, revision sessions, recordings, and timed practice sessions. Reminders use a pure occurrence planner plus a narrow gateway to the existing notification service. The final shell preserves recording/session state with `IndexedStack`.

**Tech Stack:** Flutter, Provider, SharedPreferences, `flutter_local_notifications`, `timezone`, existing `NotificationService`, custom Flutter `CustomPainter` charts, `flutter_test`.

**Spec:** `docs/quran_hifz_assistant/PRODUCT_SPECIFICATION.md`

**Depends on:** Parts 1–3 in `docs/superpowers/plans/`.

## Global Constraints

- Preserve all pre-existing uncommitted changes and make targeted edits to shared files.
- Do not create a git commit unless the user explicitly requests one.
- Statistics must distinguish memorized, practiced, needs revision, mastered, and not assessed.
- Never infer mastery from task completion alone or display a percentage without its scope/denominator.
- Reminders must be encouraging, respect quiet hours and active days, and never duplicate existing prayer/recovery IDs.
- Notification permission denial and inexact-alarm fallback must be shown honestly.
- All recordings and progress data remain local unless the user explicitly deletes them.
- Do not add a charting dependency when existing Flutter painting is sufficient.
- All user-visible strings require Arabic and English localization.
- Every task ends with `flutter analyze` and relevant `flutter test` commands.
- Final completion requires actual full-suite, analyze, and build output; do not write assumed results.

---

## File Structure

### Created

- `lib/features/hifz/models/hifz_practice.dart`: timed practice-session records.
- `lib/features/hifz/domain/hifz_statistics_calculator.dart`: derived metrics.
- `lib/features/hifz/domain/hifz_reminder_planner.dart`: active-day and quiet-hour occurrences.
- `lib/features/hifz/services/hifz_reminder_scheduler.dart`: notification gateway and rescheduling.
- `lib/features/hifz/screens/hifz_shell.dart`: five-tab `IndexedStack`.
- `lib/features/hifz/screens/hifz_statistics_screen.dart`: dashboard.
- `lib/features/hifz/screens/hifz_settings_screen.dart`: profile/goal/preferences/reminders/privacy.
- `lib/features/hifz/widgets/hifz_goal_progress_ring.dart`
- `lib/features/hifz/widgets/hifz_mastery_distribution.dart`
- `lib/features/hifz/widgets/hifz_activity_chart.dart`

### Modified

- `lib/features/hifz/models/hifz_state.dart`: schema version 3 with practice sessions.
- `lib/features/hifz/providers/hifz_provider.dart`: practice time, settings, clear-all, reminder actions.
- `lib/features/hifz/screens/hifz_feature_screen.dart`: open `HifzShell` after onboarding.
- `lib/features/hifz/screens/hifz_session_screen.dart`: active-time tracking.
- `lib/features/hifz/screens/hifz_home_screen.dart`: dashboard/settings entry.
- `lib/core/services/notification_service.dart`: public Hifz reminder scheduling/cancellation.
- `lib/l10n/app_localizations.dart`: dashboard, reminders, settings, privacy, and accessibility copy.

### Documentation

- `docs/quran_hifz_assistant/TECHNICAL_ARCHITECTURE.md`
- `docs/quran_hifz_assistant/ADAPTIVE_PLANNER.md`
- `docs/quran_hifz_assistant/SPEECH_RECOGNITION.md`
- `docs/quran_hifz_assistant/AUDIO_PRIVACY.md`
- `docs/quran_hifz_assistant/DATA_SCHEMA.md`
- `docs/quran_hifz_assistant/TEST_PLAN.md`
- `docs/quran_hifz_assistant/IMPLEMENTATION_REPORT.md`

### Tests

- `test/hifz_statistics_test.dart`
- `test/hifz_reminder_planner_test.dart`
- `test/hifz_settings_test.dart`
- `test/hifz_shell_test.dart`
- `test/hifz_accessibility_test.dart`

---

### Task 1: Practice sessions and statistics calculator

**Files:**
- Create: `lib/features/hifz/models/hifz_practice.dart`
- Create: `lib/features/hifz/domain/hifz_statistics_calculator.dart`
- Modify: `lib/features/hifz/models/hifz_state.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Modify: `lib/features/hifz/screens/hifz_session_screen.dart`
- Test: `test/hifz_statistics_test.dart`

**Interfaces:**
- Produces:
  - `class HifzPracticeSession { String id; DateTime startedAt; DateTime endedAt; int activeSeconds; String? taskId; }`
  - `class HifzStatisticsCalculator { static HifzStatistics calculate({required HifzState state, required DateTime now, int periodDays = 7}); }`
  - Adds `Future<void> recordPracticeSession({required DateTime startedAt, required DateTime endedAt, required int activeSeconds, String? taskId})` to `HifzProvider`.
  - `HifzState.currentSchemaVersion` becomes 3 and includes `List<HifzPracticeSession> practiceSessions`.

- [ ] **Step 1: Write the failing statistics tests**

```dart
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_statistics_calculator.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('schema 2 state migrates with an empty practice-session history', () async {
    SharedPreferences.setMockInitialValues({
      'alnoor_hifz_state_v1': '{"schemaVersion":2}',
    });
    final state = await HifzRepository().load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.practiceSessions, isEmpty);
  });

  test('overlapping memorized ranges do not double-count ayahs', () async {
    SharedPreferences.setMockInitialValues({});
    final state = (await HifzRepository().load()).copyWith(
      selections: MemorizationSelections(memorized: [QuranRange.surah(112)]),
      mastery: [
        for (var i = 1; i <= 4; i++)
          VerseMastery(ref: QuranRef(surah: 112, ayah: i), level: HifzMasteryLevel.memorized),
      ],
    );
    final stats = HifzStatisticsCalculator.calculate(state: state, now: DateTime(2026, 11, 29));
    expect(stats.memorizedAyahs, 4);
    expect(stats.totalMemorizedSurahs, 1);
  });

  test('partial surah is not counted as a fully memorized surah', () async {
    SharedPreferences.setMockInitialValues({});
    final state = (await HifzRepository().load()).copyWith(
      mastery: [VerseMastery(ref: const QuranRef(surah: 2, ayah: 1), level: HifzMasteryLevel.memorized)],
    );
    final stats = HifzStatisticsCalculator.calculate(state: state, now: DateTime(2026, 11, 29));
    expect(stats.memorizedAyahs, 1);
    expect(stats.totalMemorizedSurahs, 0);
  });

  test('streak uses distinct local completion days and preserves best streak', () async {
    SharedPreferences.setMockInitialValues({});
    final state = (await HifzRepository().load()).copyWith(tasks: [
      for (final day in [25, 26, 28, 29])
        HifzDailyTask(
          id: 'task-$day', planId: 'p', date: DateTime(2026, 11, day),
          type: HifzTaskType.recentRevision, range: QuranRange.surah(112),
          estimatedSeconds: 60, status: HifzTaskStatus.completed,
          completedAt: DateTime(2026, 11, day),
        ),
    ]);
    final stats = HifzStatisticsCalculator.calculate(state: state, now: DateTime(2026, 11, 29));
    expect(stats.currentStreak, 2);
    expect(stats.bestStreak, 2);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_statistics_test.dart`

Expected: FAIL because practice sessions/statistics do not exist.

- [ ] **Step 3: Implement practice tracking and migration**

Add `HifzPracticeSession` JSON serialization with nonnegative active seconds. Add schema migration 3 that supplies an empty practice-session list for version 1/2 state. Change repository/model tests to assert `HifzState.currentSchemaVersion` rather than hardcoded version 1. In `HifzSessionScreen`, track active foreground time with a periodic timer, pause when the app is inactive, and call `recordPracticeSession` on exit/completion. Do not add recording duration to active practice time a second time.

- [ ] **Step 4: Implement statistics**

Deduplicate canonical ayahs by absolute position. Count a surah/Juz as fully memorized only when every validated ayah in its boundary has `memorized` or `mastered` level. Compute goal progress from distinct goal ayahs. Build mastery distribution from all tracked ayahs. Count weak and overdue entries using Part 3 rules. Compute revision completion from revision tasks due within `periodDays` ending on `now` and report overdue separately. Sum active practice seconds, recording count, weekly/monthly completed activity, and distinct local completion-day streaks. A missed day resets current streak but not best streak.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_statistics_test.dart test/hifz_repository_test.dart test/hifz_mastery_revision_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/models/hifz_practice.dart lib/features/hifz/domain/hifz_statistics_calculator.dart lib/features/hifz/models/hifz_state.dart test/hifz_statistics_test.dart`

Expected: no issues.

---

### Task 2: Dashboard and custom accessible charts

**Files:**
- Create: `lib/features/hifz/widgets/hifz_goal_progress_ring.dart`
- Create: `lib/features/hifz/widgets/hifz_mastery_distribution.dart`
- Create: `lib/features/hifz/widgets/hifz_activity_chart.dart`
- Create: `lib/features/hifz/screens/hifz_statistics_screen.dart`
- Test: `test/hifz_statistics_screen_test.dart`

**Interfaces:**
- Produces:
  - `class HifzGoalProgressRing extends StatelessWidget`
  - `class HifzMasteryDistribution extends StatelessWidget`
  - `class HifzActivityChart extends StatelessWidget`
  - `class HifzStatisticsScreen extends StatelessWidget`

- [ ] **Step 1: Write the failing widget tests**

```dart
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_statistics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dashboard shows honest zero state and metric labels', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HifzStatisticsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzGoalProgressRing), findsOneWidget);
    expect(find.byType(HifzMasteryDistribution), findsOneWidget);
    expect(find.byType(HifzActivityChart), findsOneWidget);
    expect(find.textContaining('0 / 0'), findsWidgets);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_statistics_screen_test.dart`

Expected: FAIL because the dashboard does not exist.

- [ ] **Step 3: Implement dashboard**

Show loading/error/empty/populated states and a seven-day/thirty-day period selector for revision metrics. Include memorized surahs/Juz/ayahs, goal progress ring with numerator/denominator, mastery distribution, weak/overdue counts, revision completion, recording count, active practice time, weekly/monthly activity, and current/best streaks. Use existing theme colors and card styles. Every chart has a semantic label and a textual summary; color is never the only signal. Zero-goal state displays `0 / 0` with an explanation instead of a misleading 100%.

- [ ] **Step 4: Implement custom painters**

Use `CustomPainter` for the progress ring, stacked mastery bar, and weekly/monthly bars. No chart package is added. Clamp values, handle zero totals, support text scaling by keeping labels outside the painted area, and repaint only when metrics change.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_statistics_screen_test.dart test/hifz_statistics_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/screens/hifz_statistics_screen.dart lib/features/hifz/widgets/hifz_goal_progress_ring.dart lib/features/hifz/widgets/hifz_mastery_distribution.dart lib/features/hifz/widgets/hifz_activity_chart.dart test/hifz_statistics_screen_test.dart`

Expected: no issues.

---

### Task 3: Reminder occurrence planner

**Files:**
- Create: `lib/features/hifz/domain/hifz_reminder_planner.dart`
- Test: `test/hifz_reminder_planner_test.dart`

**Interfaces:**
- Produces:
  - `class HifzReminderOccurrence { int id; HifzReminderKind kind; DateTime when; String payload; }`
  - `class HifzReminderPlanner { static List<HifzReminderOccurrence> plan({required HifzReminderPreferences preferences, required DateTime now}); }`
  - Reserved IDs: memorization 4700–4706 and revision 4707–4713, mapped by weekday 1–7.

- [ ] **Step 1: Write the failing reminder tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('disabled reminders produce no occurrences', () {
    expect(HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: false, revisionEnabled: false,
        memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
        activeDays: [1, 2, 3, 4, 5, 6, 7], quietStartMinutes: 1320, quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 29),
    ), isEmpty);
  });

  test('active days and quiet hours shift reminders safely', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true, revisionEnabled: true,
        memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
        activeDays: [7], quietStartMinutes: 1320, quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 29, 10),
    );
    expect(occurrences.map((item) => item.id), containsAll([4706, 4713]));
    expect(occurrences.every((item) => item.when.hour >= 7), isTrue);
  });

  test('memorization and revision never share an ID', () {
    final occurrences = HifzReminderPlanner.plan(
      preferences: const HifzReminderPreferences(
        memorizationEnabled: true, revisionEnabled: true,
        memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
        activeDays: [1, 2, 3, 4, 5, 6, 7], quietStartMinutes: 1320, quietEndMinutes: 420,
      ),
      now: DateTime(2026, 11, 29),
    );
    expect(occurrences.map((item) => item.id).toSet(), hasLength(14));
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_reminder_planner_test.dart`

Expected: FAIL because the planner does not exist.

- [ ] **Step 3: Implement occurrence planning**

For each enabled reminder kind and active weekday, compute the next local occurrence at the preferred minute. If it falls in quiet hours, shift to the quiet-hour end; support quiet periods that cross midnight. Return one occurrence per kind/weekday with stable IDs 4700–4713 and payloads `hifz_memorization` or `hifz_revision`. Do not schedule past occurrences. The planner is pure and uses an injected `DateTime now`.

- [ ] **Step 4: Run tests and verify they pass**

Run: `flutter test test/hifz_reminder_planner_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/domain/hifz_reminder_planner.dart test/hifz_reminder_planner_test.dart`

Expected: no issues.

---

### Task 4: Notification gateway and rescheduling

**Files:**
- Create: `lib/features/hifz/services/hifz_reminder_scheduler.dart`
- Modify: `lib/core/services/notification_service.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Test: `test/hifz_reminder_scheduler_test.dart`

**Interfaces:**
- Produces:
  - `class HifzReminderSyncResult { bool permissionGranted; int scheduledCount; bool usedInexactAlarms; String? error; }`
  - `abstract class HifzReminderGateway { Future<bool> requestPermissions(); Future<bool> schedule(HifzReminderOccurrence occurrence, {required String title, required String body}); Future<void> cancel(int id); }`
  - `class NotificationServiceHifzReminderGateway implements HifzReminderGateway`
  - `class HifzReminderScheduler { Future<HifzReminderSyncResult> sync(HifzReminderPreferences preferences); HifzReminderSyncResult? get lastResult; }`
  - Adds `Future<void> updateReminders(HifzReminderPreferences preferences)` and `HifzReminderSyncResult? get reminderStatus` to `HifzProvider`.
  - Adds public generic `Future<bool> scheduleZonedReminder({required int id, required String title, required String body, required DateTime when, required String channelId, required String channelName, required String channelDescription, String? payload, DateTimeComponents? matchDateTimeComponents})` and `Future<void> cancelReminder(int id)` to `NotificationService`; the boolean reports whether exact scheduling succeeded or inexact fallback was used.

- [ ] **Step 1: Write the failing scheduler tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_reminder_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeGateway implements HifzReminderGateway {
  final scheduled = <int>[];
  final cancelled = <int>[];
  bool granted = true;
  bool exactScheduling = true;
  @override
  Future<bool> requestPermissions() async => granted;
  @override
  Future<bool> schedule(HifzReminderOccurrence occurrence, {required String title, required String body}) async {
    scheduled.add(occurrence.id);
    return exactScheduling;
  }
  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}

void main() {
  test('sync cancels old Hifz IDs before scheduling replacements', () async {
    final gateway = FakeGateway();
    final scheduler = HifzReminderScheduler(gateway: gateway);
    final result = await scheduler.sync(const HifzReminderPreferences(
      memorizationEnabled: true, revisionEnabled: false,
      memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
      activeDays: [7], quietStartMinutes: 1320, quietEndMinutes: 420,
    ));
    expect(gateway.cancelled, containsAll([4700, 4707]));
    expect(gateway.scheduled, [4706]);
    expect(result.scheduledCount, 1);
    expect(result.usedInexactAlarms, isFalse);
  });

  test('inexact alarm fallback is reported to settings', () async {
    final gateway = FakeGateway()..exactScheduling = false;
    final scheduler = HifzReminderScheduler(gateway: gateway);
    final result = await scheduler.sync(const HifzReminderPreferences(
      memorizationEnabled: true, revisionEnabled: false,
      memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
      activeDays: [7], quietStartMinutes: 1320, quietEndMinutes: 420,
    ));
    expect(result.usedInexactAlarms, isTrue);
    expect(result.scheduledCount, 1);
  });

  test('permission denial stores preferences but schedules nothing', () async {
    final gateway = FakeGateway()..granted = false;
    final scheduler = HifzReminderScheduler(gateway: gateway);
    final result = await scheduler.sync(const HifzReminderPreferences(
      memorizationEnabled: true, revisionEnabled: true,
      memorizationTimeMinutes: 120, revisionTimeMinutes: 180,
      activeDays: [1], quietStartMinutes: 1320, quietEndMinutes: 420,
    ));
    expect(gateway.scheduled, isEmpty);
    expect(result.permissionGranted, isFalse);
    expect(result.scheduledCount, 0);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_reminder_scheduler_test.dart`

Expected: FAIL because the scheduler does not exist.

- [ ] **Step 3: Extend the existing notification service**

Add public generic `scheduleZonedReminder` and `cancelReminder` methods. `scheduleZonedReminder` reuses `_ensureLocalTimezone` and a dedicated plain notification channel. Change private `_zonedSchedule` to return `true` after exact scheduling, `false` after successful inexact fallback, and rethrow if both fail; existing callers may continue ignoring the boolean. The Hifz gateway requests permissions and calls the generic method with IDs only from 4700–4713. Do not touch prayer, worship, recovery, achievement, or Hijri IDs.

- [ ] **Step 4: Implement synchronization**

On every preference change, cancel all 14 Hifz IDs, then request permission if either reminder is enabled. If denied, keep preferences persisted and return a permission-required result without scheduling. If granted, plan occurrences and schedule each with localized encouraging copy, accumulating scheduled count and whether any inexact fallback was used. Expose `lastResult` so settings can state that reminders are approximate when exact alarms are unavailable. `HifzProvider.updateReminders` saves preferences first, then calls the scheduler, stores `reminderStatus`, and surfaces notification errors without rolling back the user's preferences.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_reminder_scheduler_test.dart test/hifz_reminder_planner_test.dart test/recovery_reminders_test.dart test/notification_locale_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/services/hifz_reminder_scheduler.dart lib/core/services/notification_service.dart test/hifz_reminder_scheduler_test.dart`

Expected: no issues.

---

### Task 5: Five-tab shell, settings, and privacy controls

**Files:**
- Create: `lib/features/hifz/screens/hifz_shell.dart`
- Create: `lib/features/hifz/screens/hifz_settings_screen.dart`
- Modify: `lib/features/hifz/screens/hifz_feature_screen.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Test: `test/hifz_shell_test.dart`
- Test: `test/hifz_settings_test.dart`

**Interfaces:**
- Produces:
  - `class HifzShell extends StatefulWidget { final HifzRecordingController? recordingController; }`
  - `class HifzSettingsScreen extends StatelessWidget`
  - Extends `HifzProvider` constructor with optional `HifzRecordingFiles? recordingFiles` and `Future<void> Function()? cancelReminders` for testability; production supplies the app-private file service and reminder cancellation callback.
  - Adds `Future<void> clearAllHifzData()` to `HifzProvider`.
  - Shell tabs: home, daily plan, recitation, revision, statistics.

- [ ] **Step 1: Write the failing shell/settings tests**

```dart
import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_settings_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shell preserves pages and exposes five destinations', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: provider, child: const MaterialApp(home: HifzShell())),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(IndexedStack), findsOneWidget);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('clear-all deletes local data only after explicit confirmation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final temp = await Directory.systemTemp.createTemp('hifz-clear-');
    addTearDown(() => temp.delete(recursive: true));
    final files = HifzRecordingFiles(directoryProvider: () async => temp);
    final recordingFile = await files.allocate('rec-1');
    await recordingFile.writeAsString('private audio');
    final repository = HifzRepository();
    await repository.save((await repository.load()).copyWith(
      profile: const HifzProfile(
        displayName: 'Saif', level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
    ));
    final provider = HifzProvider(
      repository: repository,
      recordingFiles: files,
      cancelReminders: () async {},
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: provider, child: const MaterialApp(home: HifzSettingsScreen())),
    );
    await tester.pumpAndSettle();
    expect(provider.state.profile, isNotNull);
    await tester.tap(find.byKey(const Key('hifz-clear-all')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(provider.state.profile, isNotNull);
    await tester.tap(find.byKey(const Key('hifz-confirm-clear')));
    await tester.pumpAndSettle();
    expect(provider.state.profile, isNull);
    expect(recordingFile.existsSync(), isFalse);
    expect((await SharedPreferences.getInstance()).containsKey('alnoor_hifz_state_v1'), isFalse);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_shell_test.dart test/hifz_settings_test.dart`

Expected: FAIL because shell/settings do not exist.

- [ ] **Step 3: Implement the shell**

Use `IndexedStack` with the five final screens and a Material 3 `NavigationBar`. Convert `HifzFeatureScreen` to own and dispose the `HifzRecordingController` above the shell, pass it to `HifzShell`, and use a shell-local `Navigator` for session routes so the controller remains in scope. A null controller in isolated tests renders the recitation screen's setup error. Wrap the feature in `PopScope` to block route exit while recording or paused recording is active and direct the user to stop/save first; never silently dispose an active recording. Show localized labels الرئيسية، خطة اليوم، التسميع، المراجعة، إحصائياتي. `HifzFeatureScreen` opens onboarding when needed, otherwise `HifzShell`.

- [ ] **Step 4: Implement settings and clear-all**

Allow editing profile, memorization selections, goal, availability, portion preference, reciter, repetitions, and reminder preferences. Save goal/time/selection changes and then call `regenerateFuturePlan` with a localized reason; save reminder changes and then call `updateReminders`. Display `reminderStatus` for denied notification permission and inexact-alarm fallback. Show local-storage/privacy explanations, recognition unavailability, and page-mode limitation. Clear-all requires an `AlertDialog` confirmation with cancel and `Key('hifz-confirm-clear')` actions, cancels Hifz reminders, stops/disposes recording/playback, deletes the private recording directory, clears only the Hifz SharedPreferences key, resets in-memory state, and returns to onboarding. A failure at any step is surfaced and does not falsely claim deletion.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_shell_test.dart test/hifz_settings_test.dart test/hifz_onboarding_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/screens/hifz_shell.dart lib/features/hifz/screens/hifz_settings_screen.dart lib/features/hifz/providers/hifz_provider.dart test/hifz_shell_test.dart test/hifz_settings_test.dart`

Expected: no issues.

---

### Task 6: Accessibility, responsive, and performance polish

**Files:**
- Modify: all `lib/features/hifz/screens/` and `lib/features/hifz/widgets/` files
- Test: `test/hifz_accessibility_test.dart`

**Interfaces:**
- Produces no new public types.

- [ ] **Step 1: Write the failing accessibility tests**

```dart
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';

void main() {
  testWidgets('onboarding controls meet touch target and semantics expectations', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: provider, child: const MaterialApp(home: HifzFeatureScreen())),
    );
    await tester.pumpAndSettle();
    final next = find.byKey(const Key('hifz-onboarding-next'));
    expect(next, findsOneWidget);
    final size = tester.getSize(next);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(tester.getSemantics(next), isNotNull);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_accessibility_test.dart`

Expected: FAIL until the next control has the required key, size, and semantics.

- [ ] **Step 3: Apply polish**

Audit every interactive control for 48px minimum targets, semantic labels, focus order, and non-color status cues. Test narrow phone widths and enlarged text for overflow. Use `ListView.builder` for long ranges/history, avoid rebuilding the entire Hifz tree on amplitude ticks, keep waveform painting isolated, and cancel timers/streams on dispose. Use existing theme typography/colors and restrained transitions. Ensure Arabic RTL and English LTR layouts both work.

- [ ] **Step 4: Run tests and verify they pass**

Run: `flutter test test/hifz_accessibility_test.dart test/hifz_session_test.dart test/hifz_statistics_screen_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz`

Expected: no issues.

---

### Task 7: Required technical documentation

**Files:**
- Create/Update: all files under `docs/quran_hifz_assistant/` listed in File Structure.
- Keep: `docs/quran_hifz_assistant/PRODUCT_SPECIFICATION.md`

**Interfaces:**
- Produces no code interfaces.

- [ ] **Step 1: Write architecture and schema documents**

Create `TECHNICAL_ARCHITECTURE.md` with module boundaries, dependencies, provider/service lifetimes, reader/audio/notification integration, error flow, and file responsibilities. Create `DATA_SCHEMA.md` with every model field, JSON representation, schema versions 1–3, migrations, recording-file rules, deletion behavior, and local-only limitations.

- [ ] **Step 2: Write planner, recognition, and privacy documents**

Create `ADAPTIVE_PLANNER.md` with exact allocation rules, time estimates, completion-rate window, weak-verse behavior, missed-day redistribution, plan versioning, and test cases. Create `SPEECH_RECOGNITION.md` with the v1 unavailable adapter, future adapter contract, privacy consent requirements, normalization/alignment rules, and accuracy limitations. Create `AUDIO_PRIVACY.md` with permission flow, app-private storage, playback isolation, deletion, no-upload guarantee, and platform notes.

- [ ] **Step 3: Write test plan from executed coverage**

Create `TEST_PLAN.md` listing every automated test file, scenario, command, and actual result. Include manual Android permission/recording/playback/reminder/offline/deletion checks. Clearly state that synthetic comparison fixtures do not validate real speech-recognition accuracy.

- [ ] **Step 4: Review documentation for placeholders and contradictions**

Run: `grep -R -n -E 'TBD|TODO|PLACEHOLDER|to be decided' docs/quran_hifz_assistant`

Expected: no matches. Confirm all eight required files exist and agree with implemented behavior.

---

### Task 8: Full regression, builds, and implementation report

**Files:**
- Create/Update: `docs/quran_hifz_assistant/IMPLEMENTATION_REPORT.md`
- Modify: only files required to fix verified regressions.

**Interfaces:**
- Produces no code interfaces.

- [ ] **Step 1: Run static analysis**

Run: `flutter analyze`

Record the exact output and exit code. Fix all issues introduced by Hifz; identify any pre-existing issues separately with evidence.

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`

Record total tests, failures, skipped tests, duration, and exact failing names. Do not weaken or delete existing tests. If failures are pre-existing, prove them against the baseline or unchanged files; otherwise fix them and rerun.

- [ ] **Step 3: Run targeted regression suites**

Run: `flutter test test/phase7_qa_integrity_test.dart test/quran_navigation_test.dart test/quran_reciters_test.dart test/global_audio_player_test.dart test/features_integration_test.dart test/more_features_test.dart test/saved_library_test.dart test/recovery_reminders_test.dart test/notification_locale_test.dart`

Expected: PASS. Record actual output.

- [ ] **Step 4: Build Android debug APK**

Run: `flutter build apk --debug`

Record output, duration, and APK path. If the Android toolchain is unavailable, record the blocker instead of claiming a build.

- [ ] **Step 5: Check iOS build feasibility**

Run: `flutter build ios --no-codesign` only when running on macOS with Xcode. On Windows, record that iOS build verification is not available in this environment and provide the command for CI/macOS.

- [ ] **Step 6: Perform manual Android verification**

Install the debug APK on an Android device/emulator. Verify More entry, Arabic/English onboarding, back/edit navigation, plan approval, exact reader target, reciter repetition, microphone denial and grant, record/pause/resume/stop, waveform, replay, delete, manual evaluation, weak/overdue revision, all seven test modes, dashboard zero/populated states, reminder permission/quiet hours/cancellation, tab switching during recording, offline core flows, and clear-all deletion. Record device/OS/API, steps, expected/actual results, and defects.

- [ ] **Step 7: Write the implementation report**

Include all 17 required sections from the product specification: implemented features, reused infrastructure, new dependencies/reasons, models/migrations, planner behavior, recording/playback, recognition engine/limitations, comparison limitations, manual/automatic evaluation, revision, notifications, privacy, files changed, actual tests, build results, blockers, and manual Android instructions. Do not use assumed success language.

---

## Part 4 Completion Gate

- Dashboard metrics match the specified definitions and never double-count overlapping ranges.
- Zero states do not display misleading percentages.
- Five-tab navigation preserves active recording/session state.
- Reminder IDs do not collide with existing notification ranges.
- Preferences cancel/reschedule reminders and respect permission, active days, and quiet hours.
- Settings can edit every onboarding choice and clear all local Hifz data after confirmation.
- Arabic/English, RTL/LTR, touch targets, semantics, narrow screens, and enlarged text are verified.
- All eight required documents exist and contain actual results/limitations.
- `flutter analyze`, full `flutter test`, targeted regression tests, and applicable builds have recorded outcomes.
- Any unavailable platform verification or recognition/page-mapping blocker is documented honestly.
