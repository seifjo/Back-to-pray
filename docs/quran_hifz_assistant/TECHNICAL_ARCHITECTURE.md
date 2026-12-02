# Quran Memorization Assistant — Technical Architecture

**Document date:** 2026-11-30  
**Status:** Current implementation architecture. Release verification is tracked in `IMPLEMENTATION_REPORT.md`.

## 1. Purpose

This document describes how the Quran Memorization Assistant is integrated into AlNoor without creating a second Quran database, duplicating the Quran reader, or introducing a backend.

The feature is local-first. Quran content comes from the existing verified source, reciter audio uses the existing global player, and private recordings remain in app-private storage.

## 2. High-level component model

```text
More hub
  └─ HifzFeatureScreen
       ├─ Onboarding / editor
       └─ Hifz home and feature screens
            ├─ HifzProvider
            │    ├─ HifzRepository
            │    │    └─ SharedPreferences: alnoor_hifz_state_v1
            │    ├─ HifzQuranSource
            │    │    └─ QuranService + canonical metadata
            │    ├─ AdaptivePlanner
            │    ├─ MasteryService
            │    ├─ RevisionScheduler
            │    ├─ HifzTestGenerator
            │    ├─ HifzStatisticsCalculator
            │    └─ HifzReminderScheduler
            │         └─ NotificationServiceHifzReminderGateway
            │              └─ NotificationService
            └─ HifzRecordingController
                 ├─ HifzRecorderService
                 ├─ HifzRecordingFiles
                 └─ HifzRecordingPlaybackService
```

## 3. Module responsibilities

### 3.1 `domain/`

Contains pure Dart logic with no Flutter widget dependencies:

- `quran_reference.dart`: canonical surah/ayah references and inclusive ranges.
- `plannable_ayah.dart`: canonical ayah plus planning price metadata.
- `adaptive_planner.dart`: deterministic daily allocation.
- `mastery_service.dart`: evaluation-to-mastery transitions.
- `revision_scheduler.dart`: spaced-revision intervals.
- `quran_text_normalizer.dart`: comparison-only normalization.
- `quran_text_comparator.dart`: deterministic word alignment.
- `hifz_test_generator.dart`: seven scoped test modes.
- `hifz_statistics_calculator.dart`: dashboard and practice metrics.
- `hifz_reminder_planner.dart`: reminder occurrences and quiet-hour adjustment.
- `hifz_repetition_queue.dart`: finite reciter repetition queue.

Pure domain code is directly testable without widgets or platform plugins.

### 3.2 `models/`

Contains immutable data models:

- `HifzProfile`
- `HifzGoal`
- `HifzPreferences`
- `MemorizationSelections`
- `HifzPlan` and `HifzDailyTask`
- `MemorizationSegment`
- `VerseMastery`
- `RecitationRecording`
- `SpeechRecognitionResult`
- `MemorizationEvaluation`
- `RevisionSchedule` and `RevisionSession`
- `HifzPracticeSession`
- `HifzReminderPreferences`
- `HifzState`

Models normalize invalid input, expose unmodifiable collections where appropriate, implement value equality, and serialize to JSON.

### 3.3 `data/`

- `hifz_repository.dart`: serialized load/save/clear and failed-mutation recovery.
- `hifz_quran_source.dart`: canonical text and metadata adapter.
- `hifz_recording_files.dart`: safe app-private file allocation, resolution, deletion, and clear-all.

### 3.4 `services/`

- `hifz_recorder_service.dart`: platform recording behind a testable interface.
- `hifz_recording_playback_service.dart`: private playback and streams.
- `speech_recognition_service.dart`: V1 unavailable recognition boundary.
- `hifz_listening_coordinator.dart`: coordinates listening tasks with global audio.
- `hifz_reminder_scheduler.dart`: gateway contract, localized scheduling, and synchronization.

### 3.5 `providers/`

- `HifzProvider`: aggregate persisted state and user operations.
- `HifzRecordingController`: transient recording and private playback state.

### 3.6 `screens/` and `widgets/`

Screens compose providers and domain results into Material UI. Widgets include the range picker, task cards, progress ring, mastery distribution, and activity chart.

`HifzShell` provides five persistent destinations through `IndexedStack`: home, daily plan, recitation, revision, and tests. The shell owns or accepts one shared `HifzRecordingController`, which is forwarded through daily-plan, revision, session, and recitation routes. `HifzFeatureScreen` guards route exit while a take is recording, paused, or stopping. Settings reuse the six-step onboarding editor and expose independent reminder controls, honest reminder status, privacy/limitation copy, and confirmed local-only clear-all.

## 4. State management

### 4.1 Aggregate state

`HifzState` is immutable. Every mutation creates a candidate state, persists it, and only then publishes it to listeners.

This ordering prevents the UI from showing a change that was not successfully saved.

### 4.2 Mutation serialization

Repository operations share a queue. Provider-level reminder operations use a dedicated queue so the complete save-to-sync sequence is atomic with respect to later reminder updates and clear-all.

### 4.3 Failure behavior

- Initial repository load failure blocks mutation instead of overwriting unread data with defaults.
- Failed saves attempt to restore the exact previous value.
- If restoration fails, the repository fails closed.
- Reminder failures are surfaced through status rather than silently reported as success.

## 5. Quran integration

The feature uses:

- `QuranMetadata.ayahsPerSurah`
- `QuranMetadata.cumulativeAyahs`
- `QuranMetadata.totalAyahs`
- `QuranMetadata.juzBoundaries`
- `QuranService.getSurahDetail(surah)`
- `assets/quran/uthmani.json`

`HifzQuranSource` validates all requested ranges before loading. It memoizes per-surah loads and preserves canonical text byte-for-byte.

The existing Quran reader remains the only reader. Hifz tasks navigate to it with canonical references.

## 6. Planning pipeline

```text
Profile + goal + preferences + selections + mastery + revisions + history
  → AdaptivePlanner.generate
  → PlannerResult
  → HifzPlan with version and preference snapshot
  → repository save
  → UI publication
```

The planner:

- Reads no clock internally.
- Uses no randomness.
- Uses local calendar days.
- Produces deterministic output for identical input.
- Allocates due revision first, then recent revision, then new memorization, then optional listening and recitation testing.
- Never persists synthetic future mastery.

## 7. Reciter audio integration

Reciter tracks come from the existing catalog. `HifzRepetitionQueue` creates finite repeated track identities and attaches the Hifz session ID in track extras.

The queue uses the existing global audio player. Repetitions are clamped to `0..20` at the queue boundary and to `1..20` by persisted preferences.

Private recording playback is deliberately separate.

## 8. Recording architecture

```text
HifzRecordingController
  → HifzRecorderService.start(file.path)
  → amplitude stream
  → timer elapsed updates
  → stop()
  → RecitationRecording metadata
  → HifzProvider.addRecording()
  → repository save
```

Recording files are allocated under app-private `hifz_recordings/`. IDs are restricted to a safe character set. Path resolution rejects absolute paths, traversal, separators, wrong extensions, and symlink escapes.

The controller serializes start, pause, resume, stop, retry, discard, range selection, playback, and reset transitions. Stop failures leave the active take recoverable. Pending-save retry/discard is blocked while stopping, and range/open/start actions cannot discard an active or pending take. Amplitude subscriptions and timers are cancelled at the correct lifecycle boundaries, and widget disposal stops the recorder as a final safety measure.

Playback uses a separate player and exposes position/duration streams to the controller. Seek and playback failures are surfaced consistently. Recording deletion removes metadata before deleting the file, preserving metadata when file deletion fails so the user can retry.

## 9. Recognition and comparison boundary

`UnavailableSpeechRecognitionService` always reports unavailable. Its result contains:

- `status: unavailable`
- `engine: null`
- `transcript: null`
- empty uncertain ranges and token indexes
- no confidence field

Comparison is independent of recognition. It can compare a supplied transcript deterministically, but V1 does not claim to produce one from audio.

## 10. Reminder architecture

```text
HifzProvider.updateReminders
  → save preferences
  → HifzReminderScheduler.sync
       → gateway.ensureReady
       → cancel 4700–4713
       → if disabled: finish
       → request permission
       → plan occurrences
       → schedule exact, fall back to inexact
```

Notification readiness is single-flight and returns an immutable per-attempt result. It performs timezone setup, plugin initialization, and legacy-ID migration without prompting for permission. `initialize()` requests permission at most once per service lifecycle; Hifz readiness and disabled synchronization never prompt.

Legacy worship IDs `4700–4715` are migrated once. The completion flag is written only after all cancellations succeed.

## 11. Localization

All user-visible Hifz strings are centralized in `lib/l10n/app_localizations.dart`. Arabic is the default; English is selected when `app_locale` is `en`.

Notification channel name and description are localized through the same localization system.

## 12. Security and privacy boundaries

- No Hifz backend.
- No audio upload.
- No hidden network recognition.
- No fabricated confidence.
- No second Quran database.
- No Quran text generation or alteration.
- No absolute recording paths in metadata.
- No path traversal or symlink escape in recording storage.
- No notification payload containing private recitation content.

## 13. Testing strategy

Tests are organized around:

- Pure domain behavior.
- Model normalization and equality.
- Repository serialization and migration.
- Provider lifecycle and failure behavior.
- Recorder/playback controllers with fakes.
- Widget behavior with real asset I/O moved through `tester.runAsync`.
- Reminder planner, scheduler, gateway, migration, and permission behavior.
- Existing-reader, reciter, navigation, notification, saved-library, and Quran-integrity regression.

Final full-suite and build results are recorded in `TEST_PLAN.md` and `IMPLEMENTATION_REPORT.md`.
