# Quran Memorization Assistant — Test Plan and Verification Record

**Document date:** 2026-11-30  
**Status:** Automated verification complete. Full analysis and full suite retain only the recorded pre-existing baseline; targeted regressions and the Android debug build pass. Manual Android and iOS verification remain unperformed.

## 1. Test layers

### 1.1 Pure domain tests

Validate logic without widgets or plugins:

- Canonical references and ranges.
- Quran source validation and text preservation.
- Adaptive planning.
- Completion-rate calculation.
- Mastery transitions.
- Spaced revision.
- Word normalization and comparison.
- Test-scope generation.
- Statistics.
- Reminder occurrence planning.
- Finite repetition queue construction.

### 1.2 Model and repository tests

Validate:

- Defaults and clamping.
- JSON round trips.
- Value equality and hashing.
- Immutable collections.
- Schema migration.
- Unknown fields.
- Malformed records.
- Serialized load/save/clear.
- Failed-write recovery.
- Fail-closed behavior.
- Recording path safety.

### 1.3 Provider and controller tests

Validate:

- Onboarding draft and completion.
- Plan approval and carry-over.
- Task transitions.
- Evaluation and mastery updates.
- Revision completion.
- Reminder save-to-sync ordering.
- Clear-all serialization.
- Recorder state transitions.
- Private playback state.
- Pending-save retry and discard.
- Error reporting.

### 1.4 Widget tests

Validate:

- Onboarding steps and editor mode.
- Home and daily-plan presentation.
- Existing-reader navigation arguments.
- Recitation controls and states.
- Comparison and test screens.
- Dashboard metrics and empty states.
- Arabic RTL and English LTR.
- Narrow screens and enlarged text.
- Permission and error UI.
- Persistent five-tab state retention and shared-controller identity.

Real asset and disk I/O in widget tests must run through `tester.runAsync`. Periodic recording timers require bounded pumps rather than `pumpAndSettle` while recording.

### 1.5 Regression tests

Protect existing AlNoor behavior:

- Quran navigation.
- Quran reciters.
- Global audio player.
- Feature integration.
- More features.
- Saved library.
- Recovery reminders.
- Notification locale.
- Quran integrity.

## 2. Required commands

### 2.1 Static analysis

```bash
flutter analyze
```

Scoped analysis is also used during each task:

```bash
flutter analyze <changed files>
```

### 2.2 Full test suite

```bash
flutter test
```

### 2.3 Targeted Hifz tests

```bash
flutter test test/hifz_*_test.dart
```

### 2.4 Reminder lifecycle and ordering

```bash
flutter test test/hifz_reminder_planner_test.dart test/hifz_reminder_scheduler_test.dart test/hifz_notification_gateway_test.dart test/hifz_notification_migration_test.dart --test-randomize-ordering-seed=42
```

### 2.5 Existing-feature regression subset

```bash
flutter test test/phase7_qa_integrity_test.dart test/quran_navigation_test.dart test/quran_reciters_test.dart test/global_audio_player_test.dart test/features_integration_test.dart test/more_features_test.dart test/saved_library_test.dart test/recovery_reminders_test.dart test/notification_locale_test.dart
```

### 2.6 Debug Android build

```bash
flutter build apk --debug
```

## 3. Recorded verification checkpoints

### 3.1 Part 1 baseline and completion gate

At the Part 1 completion checkpoint:

```text
flutter test:
333 passed, 3 failed

flutter analyze:
113 issues, identical count to baseline
0 warnings/errors
```

The three failures were recorded as pre-existing baseline failures in the Adhkar reader and Quran tafsir tests. The final full-suite rerun in section 5 reproduced the same three failures with no Hifz failures.

### 3.2 Onboarding and integration

```text
Focused onboarding/integration suite:
44 passed
```

### 3.3 Canonical source and Hifz regression

```text
Hifz regression checkpoint:
118 passed
```

### 3.4 Statistics, repository, and daily plan

```text
53 passed
```

### 3.5 Dashboard widget tests

```text
5 passed
```

### 3.6 Reminder planner, scheduler, gateway, and migration

Latest randomized run:

```text
--test-randomize-ordering-seed=42
33 passed
```

This run includes:

- Disabled reminders cancel old IDs without requesting permission.
- Permission denial schedules nothing.
- Inexact fallback reporting.
- Serialized rapid updates.
- Localized copy.
- Quiet-hour behavior.
- Stable IDs.
- Legacy migration retry.
- Blocked Hifz sync after failed migration.
- Per-attempt readiness outcome isolation.
- Test-order independence.
- Idempotent permission requests across concurrent and subsequent initialization calls.
- Gateway-level outcome isolation during immediate retry.

### 3.7 Shell, settings, privacy, and accessibility

```text
Required shell/settings/onboarding/controller/recitation suite:
53 passed

Accessibility and responsiveness suite:
10 passed

Required accessibility/daily-plan/recitation/revision/statistics suite:
64 passed

Complete Hifz suite:
335 passed

Scoped Hifz analysis:
No issues found!
```

These checkpoints cover persistent five-tab state, shared-controller identity, recording-safe route exit, setup editing, independent reminder controls/status, confirmed clear-all, English/Arabic privacy copy, stable semantics/touch targets, 320px/1.8x layouts, lazy revision history, waveform repaint isolation, and recorder lifecycle cleanup.

### 3.8 Scoped analysis

Latest Hifz scoped analysis:

```text
No issues found! (ran in 2.0s)
```

## 4. Red/green regression evidence

### 4.1 Quiet-hour weekday drift

Initial tests showed reminders moving to the wrong weekday after quiet-hour adjustment. The planner was changed to adjust quiet hours before rollover and preserve the selected weekday.

### 4.2 Clear-all race

A regression demonstrated that clear-all could cancel reminders before an in-flight synchronization completed. A dedicated reminder queue serialized the complete operation.

### 4.3 Failed migration followed by Hifz scheduling

A regression demonstrated that Hifz synchronization could proceed after failed legacy-ID migration. Scheduler preflight gating blocked synchronization until readiness succeeded.

### 4.4 Mutable initialization error race

A regression demonstrated that disabled Hifz synchronization could prompt for permission. A second regression verifies that two readiness waiters retain the outcome of their own attempt even when an immediate retry succeeds.

The disabled-sync test initially reported:

```text
Expected: 0 permission requests
Actual: 2
```

After separating readiness from permission requests, it passed.

### 4.5 Repeated notification permission requests

The idempotence regression initially reported `8` Android permission method calls instead of `2`. A lifecycle guard now limits `initialize()` to one permission-request cycle, including concurrent calls. A gateway-level regression also verifies that an immediate successful retry cannot rewrite the outcome observed by an earlier waiter.

## 5. Final automated verification

The required commands were run sequentially on 2026-11-30.

### 5.1 Static analysis

```bash
flutter analyze
```

```text
Exit code: 1
113 issues found, identical to the recorded baseline count
0 warnings, 0 errors
```

The first run exposed one Hifz-introduced unused import in `test/hifz_accessibility_test.dart`. Removing it exposed one new `prefer_const_constructors` info in `test/hifz_revision_ui_test.dart`; the const correction then exposed three `unnecessary_const` infos. All four Hifz-introduced findings were corrected, and the final analyzer result returned exactly to the 113-issue baseline.

### 5.2 Full suite

```bash
flutter test
```

```text
Exit code: 1
562 passed, 3 failed
```

Failures:

- `test/adhkar_reader_controls_test.dart`: Arabic locale shows Arabic swipe hint.
- `test/adhkar_reader_controls_test.dart`: count increments and bookmark toggles live.
- `test/quran_tafsir_phase2_test.dart`: TafsirProvider returns unavailable for unpublished ayahs.

These are the same three failures recorded at the Part 1 baseline. No Hifz test failed; the complete Hifz suite independently passed 335 tests.

### 5.3 Existing-feature regression subset

```bash
flutter test test/phase7_qa_integrity_test.dart test/quran_navigation_test.dart test/quran_reciters_test.dart test/global_audio_player_test.dart test/features_integration_test.dart test/more_features_test.dart test/saved_library_test.dart test/recovery_reminders_test.dart test/notification_locale_test.dart --reporter expanded
```

```text
Exit code: 0
64 passed
```

### 5.4 Android debug build

```bash
flutter build apk --debug
```

```text
Exit code: 0
Built build\app\outputs\flutter-apk\app-debug.apk
```

APK size: 294 MB. Build warnings concern upcoming Flutter support for Gradle 8.14.0, AGP 8.11.1, and Kotlin 2.2.20, plus obsolete Java 8 source/target options.

### 5.5 Diff check

```bash
git diff --check
```

```text
Exit code: 0
```

Only existing LF-to-CRLF conversion warnings were emitted for generated plugin files and `pubspec.lock`; no whitespace errors were found.

## 6. Manual Android verification

Not performed. `flutter devices` found Windows, Chrome, and Edge, and reported `emulator-5554` offline. `adb` was not on the shell `PATH`. `flutter emulators` listed seven AVDs, but `flutter emulators --launch Pixel_7_Pro` exited with code 1 during startup. No APK installation or manual pass is claimed.

The exact manual script is documented in `IMPLEMENTATION_REPORT.md` §12 and covers onboarding, range selection, planning, reader navigation, reciter repetition, recording, playback, permission denial, evaluation, revision, test modes, reminders, localization, accessibility, tab switching during recording, route-exit guards, offline flows, and confirmed clear-all with actual file/metadata deletion.

## 7. Platform limitations

- iOS build and device verification cannot be performed on this Windows host; use `flutter build ios --no-codesign` on macOS/CI.
- Independent whole-branch review was not performed because Part 4 Task 8 prohibits spawning subagents; controller self-review and automated gates were completed.
- Android exact-alarm behavior depends on device policy and permission.
- Real speech-recognition accuracy is out of scope until a validated engine exists.
- Word comparison does not validate tajweed or teacher-level recitation quality.

## 8. Release evidence policy

A feature is not reported complete based only on code inspection. Completion requires:

- Actual command output.
- Documented failures and blockers.
- No concealed skipped checks.
- No fabricated build or manual-test results.
- A final implementation report that matches the verified worktree.
