# Quran Hifz Assistant — Part 1: Foundation and Onboarding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the complete Hifz data foundation, local repository, first-time onboarding, and AlNoor More-screen entry without changing existing Quran or audio behavior.

**Architecture:** A focused `lib/features/hifz/` module uses pure Quran-reference/domain models, immutable JSON-serializable state, a serialized SharedPreferences repository, and one Provider controller. The feature reuses AlNoor's existing Quran metadata, localization, theme, feature catalog, and navigation.

**Tech Stack:** Flutter 3.47.9, Dart 3.13.7, Provider 6.1.1, SharedPreferences 2.2.2, `flutter_test`, existing `QuranMetadata` and `QuranService`.

**Spec:** `docs/quran_hifz_assistant/PRODUCT_SPECIFICATION.md`

## Global Constraints

- Preserve all pre-existing uncommitted changes. Inspect `git status --short` before editing shared files and make only targeted edits.
- Do not create a git commit unless the user explicitly requests one.
- Use only `assets/quran/uthmani.json` through `QuranService` for canonical Quran text.
- Do not create a second Quran database, duplicate the Quran reader, add a backend, or add another state-management solution.
- Do not implement real speech recognition in v1. The adapter must report unavailable and must never fabricate transcripts or confidence.
- Do not use `QuranMetadata.getTotalPagesRead` for memorization. Page-based mode remains unavailable.
- Recordings and metadata are local-first. No audio upload, analytics, or public sharing.
- Every user-visible string must have Arabic and English entries in `AppLocalizations`.
- Quran text uses RTL and `AppTheme.quranArabic`; all controls use existing Material 3 themes and accessible touch targets.
- Every task ends with `flutter analyze` and the relevant `flutter test`; do not claim success without command output.

## Preflight Baseline

- [ ] Record the current branch, `git status --short`, and existing diff summary without changing or discarding user work.
- [ ] Run `flutter analyze` and save the exact output as the pre-Hifz baseline.
- [ ] Run `flutter test` and save the exact output as the pre-Hifz baseline. Identify any pre-existing failures by name; never weaken or remove those tests.
- [ ] Begin Task 1 only after the baseline is captured. Later final verification compares against this evidence.

---

## File Structure

### Created under `lib/features/hifz/`

- `domain/quran_reference.dart`: canonical surah/ayah references, ranges, Juz boundaries, absolute-position conversion.
- `models/hifz_enums.dart`: stable enum values used by JSON and UI.
- `models/hifz_profile.dart`: profile, goal, preferences, and memorization selections.
- `models/hifz_plan.dart`: plans, daily tasks, segments, and mastery.
- `models/hifz_recitation.dart`: recordings, recognition results, and evaluations.
- `models/hifz_revision.dart`: revision schedules and sessions.
- `models/hifz_reminders.dart`: reminder preferences.
- `models/hifz_statistics.dart`: derived dashboard statistics.
- `models/hifz_state.dart`: schema-versioned aggregate state and migrations.
- `data/hifz_repository.dart`: serialized local persistence.
- `providers/hifz_provider.dart`: feature state and onboarding actions.
- `screens/hifz_feature_screen.dart`: loading/error/onboarding/home switch.
- `screens/hifz_onboarding_screen.dart`: six-step first-time flow.
- `screens/hifz_home_screen.dart`: saved profile/goal summary and edit entry.
- `widgets/hifz_range_picker.dart`: validated surah/ayah range selection.

### Modified integration files

- `lib/main.dart`: register `HifzProvider`.
- `lib/data/more_features_catalog.dart`: add `quranHifz` route and catalog entry.
- `lib/core/navigation/more_feature_navigator.dart`: map the route to `HifzFeatureScreen`.
- `lib/l10n/app_localizations.dart`: Arabic/English feature and onboarding copy.
- `test/feature_illustrations_test.dart`: expect 19 features after adding the Hifz illustration.
- `test/more_features_test.dart`: cover Hifz search and navigation.

### Created asset

- `assets/feature_illustrations/quran_hifz.webp`: premium teal/gold memorization illustration.

---

### Task 1: Canonical Quran references and ranges

**Files:**
- Create: `lib/features/hifz/domain/quran_reference.dart`
- Test: `test/hifz_quran_reference_test.dart`

**Interfaces:**
- Produces:
  - `class QuranRef { final int surah; final int ayah; bool get isValid; int get absoluteAyah; }`
  - `class QuranRange { final QuranRef start; final QuranRef end; bool get isValid; int get ayahCount; bool contains(QuranRef ref); List<QuranRef> get refs; }`
  - `QuranRange.surah(int surahNumber)`
  - `QuranRange.juz(int juzNumber)`
  - `QuranRange.between({required int surah, required int startAyah, required int endAyah})`
  - `QuranRef.fromAbsolute(int absoluteAyah)`

- [ ] **Step 1: Write the failing tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/data/quran_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validates canonical surah and ayah boundaries', () {
    expect(QuranRef(surah: 1, ayah: 7).isValid, isTrue);
    expect(QuranRef(surah: 2, ayah: 286).isValid, isTrue);
    expect(QuranRef(surah: 115, ayah: 1).isValid, isFalse);
    expect(QuranRef(surah: 2, ayah: 287).isValid, isFalse);
  });

  test('builds exact surah and Juz ranges', () {
    final fatiha = QuranRange.surah(1);
    expect(fatiha.start, const QuranRef(surah: 1, ayah: 1));
    expect(fatiha.end, const QuranRef(surah: 1, ayah: 7));
    expect(fatiha.ayahCount, 7);

    final juz30 = QuranRange.juz(30);
    expect(juz30.start, const QuranRef(surah: 78, ayah: 1));
    expect(juz30.end, const QuranRef(surah: 114, ayah: 6));
    expect(juz30.refs.length, greaterThan(500));
  });

  test('rejects reversed and invalid ranges', () {
    expect(QuranRange.between(surah: 2, startAyah: 255, endAyah: 254).isValid, isFalse);
    expect(QuranRange.between(surah: 1, startAyah: 0, endAyah: 2).isValid, isFalse);
  });

  test('roundtrips absolute ayah positions', () {
    final ref = QuranRef.fromAbsolute(QuranMetadata.totalAyahs);
    expect(ref, const QuranRef(surah: 114, ayah: 6));
    expect(ref.absoluteAyah, QuranMetadata.totalAyahs);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_quran_reference_test.dart`

Expected: FAIL because `quran_reference.dart` does not exist.

- [ ] **Step 3: Implement the domain types**

Create `QuranRef` as an immutable value object with equality and validation against `QuranMetadata.ayahsPerSurah`. Compute absolute positions from `QuranMetadata.cumulativeAyahs`. Implement `fromAbsolute` by walking surah boundaries. Create `QuranRange` with `isValid` requiring both references to be valid and `start.absoluteAyah <= end.absoluteAyah`. Implement `refs` by iterating absolute positions and converting each to `QuranRef`. Implement Juz end as the reference immediately before the next Juz start, with Juz 30 ending at 114:6.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_quran_reference_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/domain/quran_reference.dart test/hifz_quran_reference_test.dart`

Expected: no issues.

---

### Task 2: Profile, goal, preferences, and selection models

**Files:**
- Create: `lib/features/hifz/models/hifz_enums.dart`
- Create: `lib/features/hifz/models/hifz_profile.dart`
- Test: `test/hifz_profile_models_test.dart`

**Interfaces:**
- Produces:
  - Enums: `HifzMemorizationLevel`, `HifzGoalType { surah, juz, multipleJuz, completeQuran, maintain }`, `HifzPortionMode { ayah, group, custom }`.
  - `class HifzProfile { String? displayName; HifzMemorizationLevel level; bool onboardingCompleted; }`
  - `class HifzGoal { String id; HifzGoalType type; List<QuranRange> targetRanges; DateTime? targetDate; }`
  - `class HifzPreferences { int dailyMinutes; List<int> studyDays; int studyTimeMinutes; bool separateSessions; HifzPortionMode portionMode; int groupSize; String reciterId; int repetitions; }`
  - `class MemorizationSelections { List<QuranRange> memorized; List<QuranRange> reviseFirst; }`
  - Every class exposes `toJson()`, `fromJson(Map<String, dynamic>)`, and `copyWith`, plus value-based `==` and `hashCode`. List fields are compared by ordered element value, not list identity.

- [ ] **Step 1: Write the failing tests**

```dart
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
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_profile_models_test.dart`

Expected: FAIL because the model files do not exist.

- [ ] **Step 3: Implement the models**

Use enum names in JSON and a `tryParse` helper that falls back to the declared default. Clamp daily minutes to 10–180, study time to 0–1439, group size to 1–20, and repetitions to 1–20. Keep only study-day integers 1–7, remove duplicates, and sort. Store goal ranges using each `QuranRange.toJson()`. The default reciter ID must come from `QuranRecitersCatalog.defaultReciterId`, not a hardcoded duplicate.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_profile_models_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/models/hifz_enums.dart lib/features/hifz/models/hifz_profile.dart test/hifz_profile_models_test.dart`

Expected: no issues.

---

### Task 3: Plan, task, segment, and mastery models

**Files:**
- Create: `lib/features/hifz/models/hifz_plan.dart`
- Test: `test/hifz_plan_models_test.dart`

**Interfaces:**
- Adds enums `HifzTaskType { newMemorization, recentRevision, olderRevision, listening, recitationTest }`, `HifzTaskStatus { pending, completed, skipped, rescheduled }`, `HifzMasteryLevel { notAssessed, practiced, memorized, needsRevision, mastered }`, `HifzEvaluation { mastered, needsRevision, notMastered, notTested }`.
- Produces:
  - `class HifzPlan { String id; int version; DateTime generatedAt; DateTime startDate; int dailyMinutes; HifzPreferences preferencesSnapshot; List<HifzDailyTask> tasks; String? adjustmentReason; }`
  - `class HifzDailyTask { String id; String planId; DateTime date; HifzTaskType type; QuranRange range; int estimatedSeconds; HifzTaskStatus status; DateTime? completedAt; String? adjustmentReason; }`
  - `class MemorizationSegment { String id; QuranRange range; HifzMasteryLevel status; DateTime createdAt; String source; }`
  - `class VerseMastery { QuranRef ref; HifzMasteryLevel level; int successfulAttempts; int revisionAttempts; DateTime? lastPracticeDate; HifzEvaluation? lastEvaluation; DateTime? nextRevisionDate; String notes; }`
  - Every class exposes JSON roundtrip, `copyWith`, and value-based `==`/`hashCode`.

- [ ] **Step 1: Write the failing tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daily task roundtrip preserves canonical range and status', () {
    final task = HifzDailyTask(
      id: 'task-1',
      planId: 'plan-1',
      date: DateTime(2026, 11, 29),
      type: HifzTaskType.newMemorization,
      range: QuranRange.surah(112),
      estimatedSeconds: 240,
      status: HifzTaskStatus.pending,
      adjustmentReason: 'Initial plan',
    );
    expect(HifzDailyTask.fromJson(task.toJson()), task);
  });

  test('mastery counters never become negative', () {
    final mastery = VerseMastery(
      ref: const QuranRef(surah: 112, ayah: 1),
      level: HifzMasteryLevel.needsRevision,
      successfulAttempts: 0,
      revisionAttempts: 0,
    );
    expect(mastery.copyWith(successfulAttempts: -1).successfulAttempts, 0);
    expect(mastery.copyWith(revisionAttempts: -2).revisionAttempts, 0);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_plan_models_test.dart`

Expected: FAIL because `hifz_plan.dart` does not exist.

- [ ] **Step 3: Implement the models**

Serialize dates as UTC ISO-8601 strings and enums by name. Clamp attempt counters at zero. Validate every task range with `QuranRange.isValid`; invalid ranges throw `FormatException`. Preserve task status and timestamps exactly so historical completed tasks survive future recalculation.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_plan_models_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/models/hifz_plan.dart test/hifz_plan_models_test.dart`

Expected: no issues.

---

### Task 4: Recording, evaluation, revision, reminder, and statistics models

**Files:**
- Create: `lib/features/hifz/models/hifz_recitation.dart`
- Create: `lib/features/hifz/models/hifz_revision.dart`
- Create: `lib/features/hifz/models/hifz_reminders.dart`
- Create: `lib/features/hifz/models/hifz_statistics.dart`
- Test: `test/hifz_recitation_models_test.dart`

**Interfaces:**
- Adds enums `HifzRecognitionStatus { unavailable, pending, completed, failed }` and `HifzReminderKind { memorization, revision }`.
- Produces:
  - `class RecitationRecording { String id; int surah; int startAyah; int endAyah; int durationMs; DateTime createdAt; String relativePath; HifzRecognitionStatus evaluationStatus; }`
  - `class SpeechRecognitionResult { String id; String recordingId; String? engine; HifzRecognitionStatus status; String? transcript; List<QuranRange> uncertainRanges; DateTime createdAt; }`
  - `class MemorizationEvaluation { String id; String? recordingId; QuranRange range; String? automaticSummary; HifzEvaluation userEvaluation; String notes; DateTime createdAt; }`
  - `class RevisionSchedule { String id; QuranRange range; int intervalDays; DateTime nextDueDate; DateTime? lastReviewedAt; }`
  - `class RevisionSession { String id; DateTime date; QuranRange range; int completed; int total; List<String> completedTaskIds; }`
  - `class HifzReminderPreferences { bool memorizationEnabled; bool revisionEnabled; int memorizationTimeMinutes; int revisionTimeMinutes; List<int> activeDays; int quietStartMinutes; int quietEndMinutes; }`
  - `class HifzStatistics { int memorizedAyahs; int totalMemorizedSurahs; int totalMemorizedJuz; int goalTotalAyahs; int goalMemorizedAyahs; Map<HifzMasteryLevel, int> masteryDistribution; int weakVerseCount; int revisionDue; int revisionOverdue; int revisionCompleted; int totalRecordings; int totalPracticeSeconds; Map<DateTime, int> weeklyActivity; Map<DateTime, int> monthlyActivity; int currentStreak; int bestStreak; }`
  - All classes in this task expose JSON roundtrip where persisted, `copyWith` where mutable composition is needed, and value-based `==`/`hashCode`. `HifzStatistics` is recomputed and is not authoritative persisted state.

- [ ] **Step 1: Write the failing tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recording metadata roundtrips without storing audio bytes', () {
    final recording = RecitationRecording(
      id: 'rec-1',
      surah: 112,
      startAyah: 1,
      endAyah: 4,
      durationMs: 12000,
      createdAt: DateTime.utc(2026, 11, 29),
      relativePath: 'rec-1.m4a',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    );
    final json = recording.toJson();
    expect(json.containsKey('audioBytes'), isFalse);
    expect(RecitationRecording.fromJson(json), recording);
  });

  test('unavailable recognition never fabricates transcript or confidence', () {
    final result = SpeechRecognitionResult(
      id: 'speech-1',
      recordingId: 'rec-1',
      status: HifzRecognitionStatus.unavailable,
      createdAt: DateTime.utc(2026, 11, 29),
    );
    expect(result.transcript, isNull);
    expect(result.toJson().containsKey('confidence'), isFalse);
  });

  test('revision session completion is clamped to total', () {
    final session = RevisionSession(
      id: 'revision-1',
      date: DateTime(2026, 11, 29),
      range: QuranRange.surah(112),
      completed: 8,
      total: 4,
    );
    expect(session.completed, 4);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_recitation_models_test.dart`

Expected: FAIL because the model files do not exist.

- [ ] **Step 3: Implement the models**

Store only recording metadata and a relative filename. Reject absolute paths in `RecitationRecording.fromJson`. Clamp duration and revision counts at zero, and completed revision items to the session total. `SpeechRecognitionResult` has no confidence field. Reminder times use minutes after midnight and active days use 1–7. `HifzStatistics` is a pure value object and is not persisted as authoritative data.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_recitation_models_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/models/hifz_recitation.dart lib/features/hifz/models/hifz_revision.dart lib/features/hifz/models/hifz_reminders.dart lib/features/hifz/models/hifz_statistics.dart test/hifz_recitation_models_test.dart`

Expected: no issues.

---

### Task 5: Versioned state repository and migrations

**Files:**
- Create: `lib/features/hifz/models/hifz_state.dart`
- Create: `lib/features/hifz/data/hifz_repository.dart`
- Test: `test/hifz_repository_test.dart`

**Interfaces:**
- Produces:
  - `class HifzState { static const int currentSchemaVersion = 1; int schemaVersion; HifzProfile? profile; HifzGoal? goal; HifzPreferences preferences; MemorizationSelections selections; List<HifzPlan> plans; List<HifzDailyTask> tasks; List<MemorizationSegment> segments; List<VerseMastery> mastery; List<RecitationRecording> recordings; List<SpeechRecognitionResult> recognitionResults; List<MemorizationEvaluation> evaluations; List<RevisionSchedule> revisionSchedules; List<RevisionSession> revisionSessions; HifzReminderPreferences reminders; }`
  - `HifzState` exposes `toJson()` and `copyWith` and migrates to `currentSchemaVersion`; the constant is incremented only by later migration tasks.
  - `class HifzRepository { Future<HifzState> load(); Future<void> save(HifzState state); Future<void> clear(); }`
  - `class HifzStorageException implements Exception`
  - Repository constructor accepts `Future<SharedPreferences> Function()? preferencesFactory` and `String? storageKey`.

- [ ] **Step 1: Write the failing tests**

```dart
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('missing state returns current-schema defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.profile, isNull);
    expect(state.preferences.dailyMinutes, 20);
  });

  test('save and load preserve historical records', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    await repository.save(state.copyWith(profile: const HifzProfile(
      displayName: 'Saif',
      level: HifzMemorizationLevel.surahs,
      onboardingCompleted: true,
    )));
    final restored = await repository.load();
    expect(restored.profile?.displayName, 'Saif');
  });

  test('serialized saves preserve invocation order without lost updates', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    await Future.wait([
      for (var i = 0; i < 10; i++)
        repository.save(state.copyWith(profile: HifzProfile(
          displayName: 'user-$i', level: HifzMemorizationLevel.beginner,
          onboardingCompleted: false,
        ))),
    ]);
    expect((await repository.load()).profile?.displayName, 'user-9');
  });

  test('failed write surfaces storage error and preserves previous raw data', () async {
    const key = 'alnoor_hifz_state_v1';
    SharedPreferences.setMockInitialValues({key: '{"schemaVersion":1}'});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setString') throw PlatformException(code: 'write_failed');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = HifzRepository();
    final state = await repository.load();
    await expectLater(
      repository.save(state.copyWith(profile: const HifzProfile(
        displayName: 'Saif', level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ))),
      throwsA(isA<HifzStorageException>()),
    );
    expect((await SharedPreferences.getInstance()).getString(key), '{"schemaVersion":1}');
  });

  test('corrupt state throws a visible storage exception', () async {
    SharedPreferences.setMockInitialValues({'alnoor_hifz_state_v1': '{bad json'});
    final repository = HifzRepository();
    await expectLater(repository.load(), throwsA(isA<HifzStorageException>()));
  });

  test('unknown fields are ignored without losing known data', () async {
    SharedPreferences.setMockInitialValues({
      'alnoor_hifz_state_v1': '{"schemaVersion":1,"futureField":true}',
    });
    final state = await HifzRepository().load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.profile, isNull);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_repository_test.dart`

Expected: FAIL because the repository does not exist.

- [ ] **Step 3: Implement state and repository**

Use storage key `alnoor_hifz_state_v1`. Implement a single `Future<void> _writeQueue = Future.value()` and chain each save so read-modify-write operations cannot overlap; a rejected write must not poison later queued writes. Encode with `jsonEncode(state.toJson())`. Decode inside `try/catch`, convert failures to `HifzStorageException`, and never overwrite corrupt raw data automatically. Implement `HifzState.migrate(Map<String, dynamic>)` as a version switch; version 1 uses tolerant per-field parsing, skips malformed optional records while retaining valid siblings/history, and ignores unknown keys. `clear()` removes only the Hifz key.

- [ ] **Step 4: Run the test and verify it passes**

Run: `flutter test test/hifz_repository_test.dart`

Expected: PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/features/hifz/models/hifz_state.dart lib/features/hifz/data/hifz_repository.dart test/hifz_repository_test.dart`

Expected: no issues.

---

### Task 6: Provider, onboarding, home, and More integration

**Files:**
- Create: `lib/features/hifz/providers/hifz_provider.dart`
- Create: `lib/features/hifz/widgets/hifz_range_picker.dart`
- Create: `lib/features/hifz/screens/hifz_onboarding_screen.dart`
- Create: `lib/features/hifz/screens/hifz_home_screen.dart`
- Create: `lib/features/hifz/screens/hifz_feature_screen.dart`
- Create: `assets/feature_illustrations/quran_hifz.webp`
- Modify: `lib/main.dart`
- Modify: `lib/data/more_features_catalog.dart`
- Modify: `lib/core/navigation/more_feature_navigator.dart`
- Modify: `lib/l10n/app_localizations.dart`
- Modify: `test/feature_illustrations_test.dart`
- Modify: `test/more_features_test.dart`
- Test: `test/hifz_onboarding_test.dart`

**Interfaces:**
- Produces:
  - `class HifzProvider extends ChangeNotifier`
  - Getters: `bool isLoading`, `String? error`, `HifzState state`, `bool needsOnboarding`, `Future<void> ready`.
  - Methods: `Future<void> saveOnboardingDraft({required HifzProfile profile, HifzGoal? goal, HifzPreferences? preferences, MemorizationSelections? selections})`, `Future<void> completeOnboarding({required HifzProfile profile, required HifzGoal goal, required HifzPreferences preferences, required MemorizationSelections selections})`, `Future<void> updateProfile(HifzProfile profile)`, `Future<void> updateGoal(HifzGoal goal)`, `Future<void> updatePreferences(HifzPreferences preferences)`, `Future<void> updateSelections(MemorizationSelections selections)`.
  - `class HifzFeatureScreen extends StatelessWidget`
  - `class HifzOnboardingScreen extends StatefulWidget`
  - `class HifzHomeScreen extends StatelessWidget`

- [ ] **Step 1: Write the failing widget and catalog tests**

```dart
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Hifz is searchable in Arabic and English', () {
    expect(MoreFeaturesCatalog.search('hifz').map((f) => f.id), contains('quran_hifz'));
    expect(MoreFeaturesCatalog.search('حفظ').map((f) => f.id), contains('quran_hifz'));
  });

  testWidgets('first launch shows onboarding and saves a profile', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HifzFeatureScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzOnboardingScreen), findsOneWidget);

    await provider.completeOnboarding(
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
      preferences: const HifzPreferences(),
      selections: const MemorizationSelections(),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzHomeScreen), findsOneWidget);
  });

  test('partial onboarding resumes without marking completion', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final provider = HifzProvider(repository: repository);
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Saif', level: HifzMemorizationLevel.surahs,
        onboardingCompleted: false,
      ),
    );
    expect(provider.state.profile?.onboardingCompleted, isFalse);
    final resumed = HifzProvider(repository: repository);
    await resumed.ready;
    expect(resumed.needsOnboarding, isTrue);
    expect(resumed.state.profile?.displayName, 'Saif');
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_onboarding_test.dart`

Expected: FAIL because the provider/screens and catalog route do not exist.

- [ ] **Step 3: Implement the provider**

Construct `HifzRepository`, store the constructor's `load()` future as `_loadFuture`, and expose it as `Future<void> ready`. Every mutating method awaits `ready` before reading state. Mark loading during initial load, expose `HifzStorageException` text in `error`, and serialize updates through one mutation future so rapid UI actions cannot overwrite each other. Every update clones the current state, applies the change, saves, then updates memory and notifies listeners. `saveOnboardingDraft` persists partial answers with `onboardingCompleted: false` and never marks the profile complete. If save fails, restore the previous in-memory state, retain the raw stored data, set `error`, and notify listeners. `completeOnboarding` must set `onboardingCompleted: true` only after a successful save.

- [ ] **Step 4: Implement onboarding and home screens**

Build a six-step `PageView` with a step indicator, back/next controls, and editable previous answers. Persist a draft through `saveOnboardingDraft` whenever the user advances a completed step; `HifzFeatureScreen` resumes the saved profile/goal/preferences/selections while `onboardingCompleted` remains false. Step 1 collects only an optional display name and memorization level. Step 2 uses `HifzRangePicker` for memorized and revise-first surah, Juz, and custom ayah ranges without assuming continuity from Al-Fatiha. Step 3 offers 10–15, 20–30, 45, 60, or custom daily minutes, study days, preferred time, and separate-session choice. Step 4 offers specific surah, Juz, multiple Juz, complete Quran, or maintain/strengthen goals plus an optional target period. Step 5 offers ayah/group/custom portions, the existing reciter catalog, repetitions, and an unavailable page-mode explanation. Step 6 shows a plan-preview explanation and an approval button; Part 2 replaces this explanation with a real generated preview and connects approval atomically. Until then, the approval action saves onboarding and opens the home summary without claiming a generated plan exists. The home screen shows display name, level, goal ranges, daily minutes, reciter, and an edit action.

- [ ] **Step 5: Add localization, catalog entry, navigation, provider, and asset**

Add Arabic/English keys for the feature name, description, all six onboarding steps, controls, unavailable page mode, validation errors, and home summary. Add `MoreFeatureRoute.quranHifz`, a `quran_hifz` worship-category entry with teal accent, and a `MoreFeatureNavigator.pageFor` branch returning `const HifzFeatureScreen()`. Register `ChangeNotifierProvider(create: (_) => HifzProvider())` in `lib/main.dart`. Generate a premium teal/gold WebP illustration showing an open Quran, subtle crescent light, and a memorization progress motif; save it as `assets/feature_illustrations/quran_hifz.webp`. Update the illustration count test from 18 to 19.

- [ ] **Step 6: Run tests and verify they pass**

Run: `flutter test test/hifz_onboarding_test.dart test/more_features_test.dart test/feature_illustrations_test.dart`

Expected: PASS.

- [ ] **Step 7: Analyze**

Run: `flutter analyze lib/features/hifz lib/main.dart lib/data/more_features_catalog.dart lib/core/navigation/more_feature_navigator.dart lib/l10n/app_localizations.dart test/hifz_onboarding_test.dart test/more_features_test.dart test/feature_illustrations_test.dart`

Expected: no issues.

---

## Part 1 Completion Gate

- Canonical range/Juz tests pass.
- All Hifz models roundtrip through JSON.
- Corrupt storage is surfaced without data loss.
- First-time onboarding and later editing persist successfully.
- The More feature is searchable in Arabic/English and navigates correctly.
- Existing feature, illustration, Quran navigation, and integrity tests still pass.
- No reader, reciter, notification, or saved-library behavior is changed.
