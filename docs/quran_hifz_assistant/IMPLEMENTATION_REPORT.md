# Quran Memorization Assistant — Implementation Report

**Document date:** 2026-11-30  
**Application:** AlNoor / Back to Prayer  
**Application version:** `1.0.1+5`  
**Branch:** `main`  
**Base commit:** `27a1837581bc63ad50a7853887a9b6c7bc1d9ac0`  
**Report status:** Implementation and automated release verification complete. Manual Android and iOS verification remain unperformed on this host; the three full-suite failures and 113 analyzer infos are the recorded pre-existing baseline, not Hifz regressions.

## 1. Executive summary

The Quran Memorization Assistant is implemented inside the existing AlNoor Flutter application as a local-first feature. It reuses the app's canonical Quran metadata and text, existing Quran reader, reciter catalog, global audio player, localization system, theme, and notification infrastructure.

The implemented core includes:

- Arabic-first onboarding with English localization.
- Surah, Juz, and custom ayah-range selection.
- Independent memorization and revise-first selections.
- A versioned local data store with schema migration.
- A deterministic adaptive planner and persisted plan versions.
- Daily ayah/group practice sessions.
- Existing-reader integration for canonical verses.
- Finite recitation repetition through the existing global player.
- Private local recording, waveform display, playback, evaluation, and deletion.
- Deterministic Quran word comparison.
- An honest unavailable speech-recognition boundary for V1.
- Manual evaluation, mastery, weak-verse tracking, spaced revision, and seven scoped test modes.
- Practice statistics and a progress dashboard.
- Reminder occurrence planning, quiet hours, stable notification IDs, migration safety, permission handling, and serialized synchronization.
- A persistent five-tab shell with a shared recording controller, recording-safe navigation, setup editor, independent reminder settings, privacy/limitation copy, and confirmed local-only clear-all.
- Automated accessibility and responsiveness hardening for Arabic/English, narrow screens, enlarged text, lazy revision history, waveform repaint isolation, and recorder lifecycle cleanup.

Final automated verification is recorded: full analysis returned to the 113-issue baseline with zero warnings/errors; the full suite reported 562 passed and the same 3 pre-existing failures; the required existing-feature regression subset passed 64 tests; and the debug APK built successfully. Manual Android verification was not performed because the configured emulator was offline and failed to start. iOS build/device verification requires macOS/Xcode.

## 2. Product scope and user workflows

### 2.1 Onboarding and setup

The feature is opened from the existing More hub. Onboarding collects:

1. Display name and memorization level.
2. Existing memorization selections.
3. Revise-first selections.
4. Goal and target ranges.
5. Study preferences, reciter, portion mode, and repetitions.
6. Review and approval.

Onboarding drafts are persisted so the user can resume. The same six-step editor is reused for later setup changes.

### 2.2 Planning and daily practice

The planner consumes canonical ayah references and produces a seven-day plan. Plan generations are versioned. A newer plan carries forward at most three unfinished tasks, as required by the approved specification.

Daily tasks support:

- Ayah-by-ayh memorization.
- Group memorization.
- Revision.
- Existing-reader navigation.
- Reciter playback with finite repetition.
- Completion tracking.

Synthetic progression is used only to plan future days in memory. Synthetic mastery is never persisted and is never presented as assessed mastery.

### 2.3 Recording and evaluation

A selected canonical range can be recorded privately. The recorder supports:

- Microphone permission handling.
- Start, pause, resume, and stop.
- Elapsed time and amplitude waveform.
- Local file allocation and metadata persistence.
- Private playback with a separate audio player.
- Pending-save retry and discard states.
- Manual evaluation and deletion.

Private recordings do not enter the global reciter queue and are not uploaded by the application.

### 2.4 Comparison and recognition

Quran comparison is deterministic and operates on canonical text supplied by the existing Quran source. Normalization is limited to comparison behavior; stored and displayed Quran text is not rewritten.

V1 speech recognition is intentionally unavailable. The recognition adapter returns an unavailable status with no engine, transcript, or confidence score. Missing transcription is never treated as proof of a memorization mistake.

### 2.5 Mastery, revision, and tests

Manual evaluation updates mastery and revision priority. A single success does not permanently master a difficult passage. Weak verses and overdue revisions remain visible.

Seven test modes restrict generated questions to their approved scope:

- Memorized portions.
- Revise-first portions.
- Weak verses.
- Overdue revision.
- Surah scope.
- Juz scope.
- Custom range scope.

### 2.6 Statistics and dashboard

Dashboard values are derived from persisted practice, evaluation, revision, recording, and mastery records. The dashboard distinguishes declared memorization from assessed mastery and avoids misleading percentages when no valid goal exists.

### 2.7 Reminders

Memorization and revision reminders are independently enabled. Preferences include:

- Preferred time for each reminder kind.
- Active weekdays.
- Quiet-hour start and end.
- Localized notification copy.

Reminder behavior includes:

- Stable IDs `4700–4713`.
- Memorization IDs `4700–4706` by weekday.
- Revision IDs `4707–4713` by weekday.
- Weekly recurrence using `DateTimeComponents.dayOfWeekAndTime`.
- Half-open quiet intervals `[start, end)`.
- Cross-midnight quiet-hour handling.
- Weekday-preserving adjustment before rollover.
- Exact alarm scheduling with inexact fallback.
- Serialized save, synchronization, and clear-all operations.
- Retryable legacy worship-ID migration before Hifz scheduling.

## 3. Architecture

### 3.1 Feature structure

The feature is organized under `lib/features/hifz/`:

- `domain/`: pure planning, comparison, mastery, revision, statistics, reminder planning, and repetition logic.
- `models/`: immutable preferences, profile, plan, state, recording, evaluation, revision, practice, and reminder models.
- `data/`: versioned repository, canonical Quran adapter, and private recording-file storage.
- `services/`: recorder, playback, recognition boundary, listening coordination, and reminder gateway.
- `providers/`: aggregate Hifz state and recording controller.
- `screens/`: onboarding, home, daily plan, session, recitation, comparison, evaluation, revision, tests, and statistics.
- `widgets/`: range picker, task cards, progress indicators, charts, and mastery distribution.

### 3.2 State management

The feature uses Provider `ChangeNotifier` instances:

- `HifzProvider` owns the immutable aggregate `HifzState`.
- `HifzRecordingController` owns transient recorder and private-playback state.

Provider mutations are serialized. Reminder updates use a dedicated queue so a complete save-to-sync operation cannot overlap clear-all or a later reminder update.

### 3.3 Persistence

Hifz data is stored locally in SharedPreferences under:

```text
alnoor_hifz_state_v1
```

The JSON document currently uses schema version `3`. Versions `1`, `2`, and `3` are accepted and normalized to the current schema. Unsupported newer versions fail visibly rather than being overwritten.

Repository load, save, and clear operations share a serialized queue. Failed mutations attempt to restore the exact prior value; if recovery fails, the repository fails closed.

### 3.4 Quran source of truth

The feature does not create a second Quran database.

Canonical inputs are:

- `QuranMetadata.ayahsPerSurah`
- `QuranMetadata.cumulativeAyahs`
- `QuranMetadata.totalAyahs`
- `QuranMetadata.juzBoundaries`
- `QuranService.getSurahDetail(surah)`
- `assets/quran/uthmani.json`

The Hifz source validates ranges before loading and preserves canonical text byte-for-byte.

### 3.5 Audio architecture

Two audio paths are intentionally separate:

- Reciter audio uses the existing global player and audio session.
- Private recitation playback uses a dedicated player.

This prevents private recordings from entering the reciter queue and prevents reciter controls from controlling private recordings.

## 4. Dependencies

The feature uses the existing application stack and adds no backend.

Relevant dependencies include:

- Flutter and Material.
- Provider `6.1.1`.
- SharedPreferences `2.5.5`.
- `uuid`.
- `record 7.2.0`.
- `path 1.9.1`.
- `just_audio`.
- `audio_session`.
- `path_provider`.
- `permission_handler`.
- `flutter_local_notifications 17.2.4`.
- `timezone` and `flutter_timezone`.

No speech-recognition package or remote recognition service is included in V1.

## 5. Data and privacy model

### 5.1 Stored data

The local Hifz document contains:

- Profile and onboarding status.
- Goal and target ranges.
- Study and reminder preferences.
- Memorization and revise-first selections.
- Plans and daily tasks.
- Memorization segments.
- Mastery records.
- Recording metadata.
- Recognition-result placeholders.
- Evaluations.
- Revision schedules and sessions.
- practice sessions.

### 5.2 Recording files

Audio files are stored in app-private storage under:

```text
hifz_recordings/
```

Recording metadata stores a relative path, not an absolute external path. Invalid or unsafe imported paths are rejected during migration.

### 5.3 Privacy guarantees

- Recordings remain local by default.
- The application does not upload recordings.
- No hidden audio upload exists.
- Recognition is unavailable rather than simulated.
- No confidence score is fabricated.
- Notification copy does not expose private recitation content.
- Clear-all is designed to cancel Hifz reminders, delete recording files, clear only the Hifz storage key, and reset in-memory state.

The clear-all settings flow is implemented with explicit confirmation, active-take guards, reminder cancellation, private recording-file deletion, namespaced storage clearing, provider reset, controller reset, and return to onboarding. Failures are surfaced without claiming success. The operation remains privacy-first rather than transactional across filesystem and preferences; if repository clearing fails after audio deletion, stale metadata remains until a successful retry.

## 6. Planner behavior

The planner is pure Dart and has no Flutter, clock, or randomness dependency. Tests inject time and input state.

Key rules include:

- Daily minutes are clamped to `10–180`.
- Repetitions are clamped to `1–20`.
- Group size is clamped to `1–20`.
- Study days normalize to unique sorted weekdays `1–7`.
- Memorization estimates use canonical ayah counts with approved minimum floors.
- Weak and behind-plan work receives priority within defined caps.
- Revision receives the approved share of study time.
- Rest days are respected.
- Local calendar days are extracted after `.toLocal()`.
- Chunk boundaries do not bridge excluded ayahs.
- A surah-tail group may be shorter than the configured group size so remaining ayahs stay plannable.

## 7. Recording and playback status

Implemented controller states include:

- Idle.
- Permission denied.
- Ready.
- Recording.
- Paused.
- Stopping.
- Error.

Private playback states include:

- Idle.
- Loading.
- Playing.
- Paused.
- Error.

The controller exposes elapsed time, amplitude, waveform, current recording, pending-save state, playback position, duration, and error keys.

Implemented hardening includes:

- Revision completion and optional evaluation persist in one provider mutation/save.
- Amplitude subscriptions and timers stop at the correct lifecycle boundaries.
- Pending-save retry/discard is blocked while stopping.
- Range/open/start actions cannot discard an active or pending take.
- Stop failures preserve the active take and remain retryable.
- Seek and playback failures are surfaced consistently.
- Recording metadata is removed before its file; a file-deletion failure preserves metadata for retry.
- Recorder disposal stops the platform recorder as a final safety measure.
- Widget regressions cover retry, discard, playback failure, delete failure, permission-denied UI, Arabic RTL, narrow screens, and large text.

Physical-device microphone, playback, alarm, and notification-delivery behavior remains unverified until manual Android testing.

## 8. Notification initialization and migration safety

Notification initialization is single-flight and returns an immutable per-attempt `NotificationInitializationResult`. Each waiter inspects the result of the exact attempt it awaited, rather than mutable global error state.

Readiness performs:

- Timezone preparation.
- Plugin initialization.
- Legacy worship reminder-ID migration.

Readiness does not request notification permission. Existing `initialize()` callers request permission once after successful readiness, including under concurrent calls. The Hifz scheduler requests permission only when at least one reminder kind is enabled.

Legacy worship IDs `4700–4715` are cancelled once before Hifz synchronization. The migration flag is written only after every cancellation succeeds. A failed migration is reported and retried later.

Worship hash slots `600–615` now map to `4800–4815`; other worship IDs remain unchanged.

## 9. Localization and design

The feature uses the existing AlNoor teal/gold Material identity. English and Arabic strings are centralized in `lib/l10n/app_localizations.dart`.

Arabic-first behavior includes RTL layout and localized reminder channel metadata. Automated accessibility/responsiveness verification now covers semantic labels and tab selection, minimum touch targets, permission-denied guidance, English/Arabic 320px layouts at 1.8x text scale, lazy revision-history construction, waveform repaint isolation, and recorder disposal cleanup. Physical-device screen-reader validation remains part of manual platform verification.

## 10. Verification evidence

### 10.1 Verified checkpoints

The following focused checkpoints have been run during implementation:

- Part 1 full suite: `333 passed`, with the same `3` pre-existing baseline failures recorded at that checkpoint.
- Part 1 full analysis: `113` issues, identical to the recorded baseline count, with `0` warnings/errors.
- Onboarding and integration focused suite: `44 passed`.
- Canonical source and Hifz regression checkpoint: `118 passed`.
- Statistics, repository, and daily-plan suite: `53 passed`.
- Dashboard widget suite: `5 passed`.
- Reminder/notification suite with randomized ordering seed `42`: `33 passed`.
- Accessibility and responsiveness suite: `10 passed`.
- Required Task 6 focused suite: `64 passed`.
- Complete Hifz suite: `335 passed`.
- Scoped analysis for Hifz shell/settings/accessibility/recorder hardening: no issues.

The randomized reminder run specifically covers test-order independence after adding singleton reset support.

### 10.2 Red/green evidence

The latest reminder fix round recorded:

- Disabled Hifz synchronization initially failed with `2` permission requests instead of `0`.
- After separating readiness from permission requests, the regression passed.
- Repeated `initialize()` calls initially produced `8` Android permission method calls instead of `2`; the lifecycle guard reduced this to one request cycle.
- Two-waiter/immediate-retry tests at service and gateway levels verify that each waiter retains its own initialization outcome.
- The combined reminder, planner, scheduler, gateway, and migration suite passed under randomized ordering.

### 10.3 Final automated release gates

The required commands were run sequentially on 2026-11-30.

```text
flutter analyze
Exit code: 1
113 issues found, identical to the recorded baseline count
0 warnings, 0 errors
```

The first analyzer run found one Hifz-introduced unused import in `test/hifz_accessibility_test.dart`. After removing it, a new `prefer_const_constructors` info in `test/hifz_revision_ui_test.dart` was corrected. A transient const cleanup introduced three `unnecessary_const` infos, which were also corrected. The final run returned exactly to the 113-issue baseline; no Hifz analyzer issues remain.

```text
flutter test
Exit code: 1
562 passed, 3 failed
```

The three failures are the recorded pre-existing baseline failures:

- `test/adhkar_reader_controls_test.dart`: Arabic locale shows Arabic swipe hint.
- `test/adhkar_reader_controls_test.dart`: count increments and bookmark toggles live.
- `test/quran_tafsir_phase2_test.dart`: TafsirProvider returns unavailable for unpublished ayahs.

No Hifz test failed. The complete Hifz suite independently passed all 335 tests.

```text
flutter test test/phase7_qa_integrity_test.dart test/quran_navigation_test.dart test/quran_reciters_test.dart test/global_audio_player_test.dart test/features_integration_test.dart test/more_features_test.dart test/saved_library_test.dart test/recovery_reminders_test.dart test/notification_locale_test.dart --reporter expanded
Exit code: 0
64 passed
```

```text
flutter build apk --debug
Exit code: 0
Built build\app\outputs\flutter-apk\app-debug.apk
```

APK size: 294 MB. Build warnings were limited to upcoming Flutter support warnings for Gradle 8.14.0, AGP 8.11.1, and Kotlin 2.2.20, plus obsolete Java 8 source/target warnings.

```text
git diff --check
Exit code: 0
```

Git emitted only existing LF-to-CRLF conversion warnings for generated plugin files and `pubspec.lock`; there were no whitespace errors.

### 10.4 Platform verification not performed

- `flutter devices` found Windows, Chrome, and Edge only; `emulator-5554` was reported offline.
- `adb` was not available on the shell `PATH`.
- `flutter emulators` listed seven configured Android emulators.
- `flutter emulators --launch Pixel_7_Pro` exited with code 1 during startup.
- Therefore no APK installation or manual Android checklist result is claimed.
- iOS build/device verification cannot run on this Windows host. The macOS/CI command is `flutter build ios --no-codesign`.
- Independent whole-branch review was not performed because Part 4 Task 8 explicitly prohibits spawning subagents. A controller self-review and the automated gates above were completed instead.

## 11. Known limitations

- Speech recognition is unavailable in V1.
- The application does not claim to be a qualified Quran teacher.
- No scholarly certification is claimed.
- Word comparison is deterministic but cannot judge tajweed, pronunciation quality, fluency, or meaning.
- Synthetic future progress is not assessed mastery.
- Android exact-alarm behavior depends on platform permission and may fall back to inexact alarms.
- The Android emulator was offline and `Pixel_7_Pro` failed to start, so manual verification has not been claimed.
- Clear-all is privacy-first but not transactional across filesystem and preferences.
- The full suite retains three pre-existing baseline failures, and full analysis retains 113 pre-existing baseline infos.

## 12. Manual Android verification

### 12.1 Status

Not performed. No Android device or online emulator was available. `flutter devices` reported `emulator-5554` offline, and launching the configured `Pixel_7_Pro` emulator exited with code 1 during startup. No manual pass is claimed.

### 12.2 Required environment record

For a future run, record:

- Device manufacturer/model or AVD name.
- Android version/API.
- AlNoor version and APK path.
- Date/time and tester.
- Each step, expected result, actual result, and defect ID.

### 12.3 Exact checklist

1. Install `build/app/outputs/flutter-apk/app-debug.apk` on an online Android device/emulator.
2. Open More → Quran Memorization Assistant. Complete onboarding in Arabic, then repeat in English; verify RTL/LTR and localized copy.
3. Use Back, edit a previous answer, kill/reopen the app, and confirm the draft resumes or completed onboarding opens the home tab.
4. Select surah, Juz, and custom ranges; confirm duplicate and descending ranges are rejected and revise-first selections remain independent.
5. Generate and approve a plan; confirm plan versioning, at-most-three unfinished task carry-over, and exact reader target for a daily task.
6. Play reciter audio with finite repetition; confirm the existing global player stops after the configured count.
7. Deny microphone permission and confirm the explanation/settings path appears without a fake recording. Grant permission and record, pause, resume, stop, observe waveform/elapsed time, replay, evaluate, and delete.
8. Confirm recognition is labeled unavailable and no transcript or confidence is fabricated.
9. Complete manual evaluation and confirm mastery, weak-verse, history, and spaced-revision changes.
10. Open weak/overdue revision and run all seven test modes; confirm each mode stays within its approved scope.
11. Check dashboard zero and populated states; confirm declared memorization is distinct from assessed mastery.
12. Enable memorization and revision reminders independently; test permission denial, quiet hours, cancellation, rescheduling, stable IDs, and inexact fallback where device policy requires it.
13. Start a recording, switch tabs, and confirm the take/controller state is retained. Attempt route exit and confirm the recording/paused/stopping guard blocks it until stop/save or discard.
14. Enable airplane mode after assets are available and repeat onboarding, planning, reader, practice, evaluation, revision, and dashboard flows; confirm core flows work offline.
15. Switch Arabic/English, use enlarged text and a narrow screen, and confirm no blocking overflow.
16. Confirm clear-all; verify Hifz reminders, recording files, metadata, preferences, and history are removed while unrelated AlNoor data remains. If a deletion stage fails, confirm the app reports failure and preserves retryable state.

## 13. Source map

Key implementation files:

- `lib/features/hifz/models/hifz_state.dart` — aggregate state and schema migration.
- `lib/features/hifz/data/hifz_repository.dart` — serialized local persistence.
- `lib/features/hifz/data/hifz_quran_source.dart` — canonical Quran adapter.
- `lib/features/hifz/domain/adaptive_planner.dart` — deterministic planner.
- `lib/features/hifz/domain/quran_text_comparator.dart` — deterministic comparison.
- `lib/features/hifz/domain/mastery_service.dart` — mastery rules.
- `lib/features/hifz/domain/revision_scheduler.dart` — spaced revision.
- `lib/features/hifz/domain/hifz_test_generator.dart` — scoped tests.
- `lib/features/hifz/providers/hifz_provider.dart` — aggregate state operations.
- `lib/features/hifz/providers/hifz_recording_controller.dart` — recorder/playback state and lifecycle guards.
- `lib/features/hifz/screens/hifz_shell.dart` — persistent five-tab shell and shared-controller ownership.
- `lib/features/hifz/screens/hifz_settings_screen.dart` — setup/reminder settings, privacy copy, and confirmed clear-all.
- `lib/features/hifz/screens/hifz_feature_screen.dart` — feature entry and recording-safe route exit.
- `lib/features/hifz/screens/hifz_onboarding_screen.dart` — six-step onboarding/editor and responsive navigation.
- `lib/features/hifz/screens/hifz_recitation_screen.dart` — recitation UI, waveform repaint isolation, and range synchronization.
- `lib/features/hifz/screens/hifz_revision_screen.dart` — lazy revision/history list.
- `lib/features/hifz/services/hifz_recorder_service.dart` — platform recorder.
- `lib/features/hifz/services/hifz_recording_playback_service.dart` — private playback.
- `lib/features/hifz/services/speech_recognition_service.dart` — unavailable V1 recognition boundary.
- `lib/features/hifz/services/hifz_reminder_scheduler.dart` — reminder gateway and synchronization.
- `lib/features/hifz/domain/hifz_reminder_planner.dart` — pure reminder occurrence planning.
- `lib/core/services/notification_service.dart` — notification initialization, migration, and scheduling.
- `lib/l10n/app_localizations.dart` — English and Arabic copy.
- `test/hifz_accessibility_test.dart` — semantics, touch targets, RTL/LTR, narrow/large-text, lazy-list, repaint, and disposal regressions.
- `test/hifz_shell_test.dart` and `test/hifz_settings_test.dart` — persistent tabs, shared controller, route guards, reminders, privacy, and clear-all.

## 14. Release decision

Implementation and automated release verification are complete. The debug APK exists at `build/app/outputs/flutter-apk/app-debug.apk`; all 335 Hifz tests and all 64 targeted existing-feature regressions pass. The full suite's three failures and the analyzer's 113 infos match the recorded pre-existing baseline.

Final release approval remains conditional on manual Android verification, iOS build/device verification on macOS/Xcode, and acceptance of the documented pre-existing baseline failures/infos. No manual or independent-review pass is claimed.
