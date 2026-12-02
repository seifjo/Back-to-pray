# Quran Hifz Assistant — Part 3: Recording, Evaluation, Mastery, and Revision Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add private recitation recording/playback, an honest unavailable recognition adapter, deterministic Quran word comparison, dual evaluation, verse mastery, weak-verse tracking, spaced revision, and all seven scoped test modes.

**Architecture:** Recording and playback sit behind injectable services so permission, lifecycle, file, and audio behavior can be tested with fakes. Pure normalization/comparison/mastery/revision/test-generator functions never touch Flutter widgets or external services. Provider controllers persist metadata and history while audio remains in app-private files.

**Tech Stack:** Flutter, Provider, `record`, existing `just_audio`, `audio_session`, `path_provider`, `permission_handler`, SharedPreferences, canonical `QuranService`.

**Spec:** `docs/quran_hifz_assistant/PRODUCT_SPECIFICATION.md`

**Depends on:** `docs/superpowers/plans/2026-11-29-quran-hifz-01-foundation.md` and `docs/superpowers/plans/2026-11-29-quran-hifz-02-planning-sessions.md`

## Global Constraints

- Preserve all pre-existing uncommitted changes and make targeted edits to shared files.
- Do not create a git commit unless the user explicitly requests one.
- Recordings are private, local-first files. No uploads, hidden processing, analytics, or sharing.
- V1 recognition must return unavailable. Never simulate recognition, confidence, or accuracy.
- Word comparison uses canonical text from `QuranService`; never replace or modify it.
- Automatic differences are possibilities requiring review, never proof of error or Tajweed correctness.
- Manual evaluation can override assisted suggestions and is required for mastery progression.
- One successful recording cannot permanently mark a difficult passage mastered.
- Overdue revision and evaluation history must never disappear.
- Tests may select only memorized or explicitly scoped content.
- All user-visible strings require Arabic and English localization.
- Every task ends with `flutter analyze` and relevant `flutter test` commands.

---

## File Structure

### Created

- `lib/features/hifz/services/hifz_recorder_service.dart`: recorder abstraction and `record` adapter.
- `lib/features/hifz/services/hifz_recording_playback_service.dart`: private-file playback.
- `lib/features/hifz/providers/hifz_recording_controller.dart`: recording lifecycle and metadata actions.
- `lib/features/hifz/domain/quran_text_normalizer.dart`: conservative Arabic normalization.
- `lib/features/hifz/domain/quran_text_comparator.dart`: word alignment and possible differences.
- `lib/features/hifz/services/speech_recognition_service.dart`: recognition contract and unavailable implementation.
- `lib/features/hifz/domain/mastery_service.dart`: evaluation-to-mastery rules.
- `lib/features/hifz/domain/revision_scheduler.dart`: spaced intervals and weak-verse selection.
- `lib/features/hifz/domain/hifz_test_generator.dart`: seven scoped test modes.
- `lib/features/hifz/screens/hifz_recitation_screen.dart`: range selection, recorder, playback, evaluation.
- `lib/features/hifz/screens/hifz_comparison_screen.dart`: canonical text, transcript state, possible differences.
- `lib/features/hifz/screens/hifz_revision_screen.dart`: today, overdue, weak, recent, completed.
- `lib/features/hifz/screens/hifz_test_screen.dart`: open/closed book and test results.
- `lib/features/hifz/widgets/recording_waveform.dart`: amplitude visualization.

### Modified

- `pubspec.yaml`: add `record` using `flutter pub add record`.
- `android/app/src/main/AndroidManifest.xml`: add `RECORD_AUDIO`.
- `ios/Runner/Info.plist`: add microphone usage description.
- `lib/features/hifz/models/hifz_recitation.dart`: add uncertain token indexes.
- `lib/features/hifz/models/hifz_state.dart`: migrate schema version 1 to 2 and increment `currentSchemaVersion`.
- `lib/features/hifz/providers/hifz_provider.dart`: recording, evaluation, mastery, revision, and test-history actions.
- `lib/features/hifz/screens/hifz_session_screen.dart`: add recording entry.
- `lib/l10n/app_localizations.dart`: recording, privacy, comparison, evaluation, revision, and test copy.

### Tests

- `test/hifz_recorder_service_test.dart`
- `test/hifz_recording_controller_test.dart`
- `test/hifz_text_comparison_test.dart`
- `test/hifz_speech_recognition_test.dart`
- `test/hifz_mastery_revision_test.dart`
- `test/hifz_test_generator_test.dart`
- `test/hifz_recitation_widget_test.dart`

---

### Task 1: Recorder dependency, permissions, and injectable service

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `ios/Runner/Info.plist`
- Create: `lib/features/hifz/services/hifz_recorder_service.dart`
- Test: `test/hifz_recorder_service_test.dart`

**Interfaces:**
- Produces:
  - `enum HifzRecorderState { idle, ready, recording, paused, stopping, permissionDenied, error }`
  - `class RecordingAmplitude { final double current; final double max; }`
  - `abstract class HifzRecorderService { Future<bool> hasPermission(); Future<void> start(String path); Future<void> pause(); Future<void> resume(); Future<Duration> stop(); Stream<RecordingAmplitude> get amplitudeStream; Future<void> dispose(); }`
  - `class RecordHifzRecorderService implements HifzRecorderService`
  - Constructor accepts an optional package recorder adapter for tests.

- [ ] **Step 1: Write the failing service-contract test**

```dart
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRecorder implements HifzRecorderService {
  bool permission = true;
  bool started = false;
  bool paused = false;
  String? path;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start(String filePath) async {
    path = filePath;
    started = true;
  }

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<Duration> stop() async {
    started = false;
    return const Duration(seconds: 12);
  }

  @override
  Stream<RecordingAmplitude> get amplitudeStream => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

void main() {
  test('permission denial prevents start', () async {
    final recorder = FakeRecorder()..permission = false;
    expect(await recorder.hasPermission(), isFalse);
    expect(recorder.started, isFalse);
  });

  test('pause and resume preserve the same recording path', () async {
    final recorder = FakeRecorder();
    await recorder.start('private/recording.m4a');
    await recorder.pause();
    expect(recorder.paused, isTrue);
    await recorder.resume();
    expect(recorder.paused, isFalse);
    expect(recorder.path, 'private/recording.m4a');
    expect(await recorder.stop(), const Duration(seconds: 12));
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_recorder_service_test.dart`

Expected: FAIL because the service contract does not exist.

- [ ] **Step 3: Add dependency and platform declarations**

Run: `flutter pub add record`

Record the resolved version in `IMPLEMENTATION_REPORT.md`. Add `<uses-permission android:name="android.permission.RECORD_AUDIO" />` to the Android manifest. Add `NSMicrophoneUsageDescription` with Arabic/English explanatory text to `ios/Runner/Info.plist`. Do not add storage or internet permissions solely for recording; app-private documents storage needs neither external-storage permission.

- [ ] **Step 4: Implement the adapter**

Use the package recorder with AAC-LC encoding and a path supplied by the controller. `hasPermission` delegates to the package permission API. `start` creates no directory and accepts only the controller-provided private path. `pause`, `resume`, and `stop` delegate directly and translate package failures into recorder errors. Map package amplitude events to `RecordingAmplitude` without persisting raw waveform samples. `dispose` releases recorder resources.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_recorder_service_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/services/hifz_recorder_service.dart test/hifz_recorder_service_test.dart`

Expected: no issues.

---

### Task 2: Private recording storage and playback

**Files:**
- Create: `lib/features/hifz/services/hifz_recording_playback_service.dart`
- Create: `lib/features/hifz/data/hifz_recording_files.dart`
- Test: `test/hifz_recording_files_test.dart`

**Interfaces:**
- Produces:
  - `class HifzRecordingFiles { Future<File> allocate(String recordingId); Future<File> resolve(String relativePath); Future<void> delete(String relativePath); Future<void> deleteAll(); }`
  - `class HifzPlaybackException implements Exception`
  - `class HifzRecordingPlaybackService { Future<void> load(File file); Future<void> play(); Future<void> pause(); Future<void> seek(Duration position); Future<void> stop(); Stream<Duration> get positionStream; Stream<Duration?> get durationStream; Future<void> dispose(); }`
  - Constructors accept injectable directory and `AudioPlayer` instances for tests.

- [ ] **Step 1: Write the failing file-storage tests**

```dart
import 'dart:io';
import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recording_playback_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  test('allocates one private file and rejects path traversal', () async {
    final temp = await Directory.systemTemp.createTemp('hifz-files-');
    final files = HifzRecordingFiles(directoryProvider: () async => temp);
    final recording = await files.allocate('rec-1');
    expect(recording.parent.path, contains('hifz_recordings'));
    expect(recording.path, endsWith('rec-1.m4a'));
    await expectLater(files.resolve('../secret.m4a'), throwsArgumentError);
    await temp.delete(recursive: true);
  });

  test('missing recording file produces a recoverable playback error', () async {
    final temp = await Directory.systemTemp.createTemp('hifz-playback-');
    addTearDown(() => temp.delete(recursive: true));
    final player = AudioPlayer();
    final playback = HifzRecordingPlaybackService(player: player);
    await expectLater(
      playback.load(File('${temp.path}/missing.m4a')),
      throwsA(isA<HifzPlaybackException>()),
    );
    await playback.dispose();
  });

  test('deleteAll removes only the Hifz recording directory', () async {
    final temp = await Directory.systemTemp.createTemp('hifz-files-');
    final outside = File('${temp.path}/keep.txt')..writeAsStringSync('keep');
    final files = HifzRecordingFiles(directoryProvider: () async => temp);
    await files.allocate('rec-1');
    await files.deleteAll();
    expect(outside.existsSync(), isTrue);
    expect(Directory('${temp.path}/hifz_recordings').existsSync(), isFalse);
    await temp.delete(recursive: true);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_recording_files_test.dart`

Expected: FAIL because the file service does not exist.

- [ ] **Step 3: Implement private files**

Default to `getApplicationDocumentsDirectory()` and create a `hifz_recordings` subdirectory. `allocate` accepts only UUID-like recording IDs, creates the directory if needed, and returns a nonexistent `.m4a` path. `resolve` rejects absolute paths, `..`, separators outside the filename, and symlink traversal; it returns a path only inside the Hifz directory. `delete` removes a single file and treats an already-missing file as success. `deleteAll` removes only the Hifz recording directory and recreates it empty.

- [ ] **Step 4: Implement playback**

Use a dedicated `AudioPlayer` instance. `load` verifies that the resolved file exists, calls `setFilePath`, and maps missing/corrupt-file or platform failures to a readable `HifzPlaybackException`; it never reports success for an unloaded file. `play`/`pause`/`seek`/`stop` delegate to it, and streams expose position/duration. Translate load failures into a recoverable playback error with replay, delete, and record-again actions. `dispose` releases the player. Never route private recordings through the global reciter queue.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_recording_files_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/data/hifz_recording_files.dart lib/features/hifz/services/hifz_recording_playback_service.dart test/hifz_recording_files_test.dart`

Expected: no issues.

---

### Task 3: Recording controller and recitation UI

**Files:**
- Create: `lib/features/hifz/providers/hifz_recording_controller.dart`
- Create: `lib/features/hifz/widgets/recording_waveform.dart`
- Create: `lib/features/hifz/screens/hifz_recitation_screen.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Modify: `lib/features/hifz/screens/hifz_session_screen.dart`
- Test: `test/hifz_recording_controller_test.dart`
- Test: `test/hifz_recitation_widget_test.dart`

**Interfaces:**
- Adds to `HifzProvider`:
  - `Future<RecitationRecording> addRecording(RecitationRecording recording)`
  - `Future<void> deleteRecording(String recordingId)`
- Produces:
  - `class HifzRecordingController extends ChangeNotifier`
  - Constructor: `HifzRecordingController({required HifzRecorderService recorder, required HifzRecordingFiles files, required HifzRecordingPlaybackService playback, required Future<RecitationRecording> Function(RecitationRecording) addRecording, Future<void> Function()? pauseGlobalAudio, String Function()? idFactory, DateTime Function()? clock})`.
  - Getters for state, selected range, elapsed duration, amplitude, current recording, playback state, and error.
  - `Future<void> selectRange(QuranRange range)`, `Future<void> start()`, `Future<void> pause()`, `Future<void> resume()`, `Future<void> stop()`, `Future<void> playCurrent()`, `Future<void> pausePlayback()`, `Future<void> deleteCurrent()`.
  - `class HifzRecitationScreen extends StatelessWidget { final HifzRecordingController? controller; }`; a null controller renders a recoverable setup error for isolated widget tests instead of throwing a provider lookup.

- [ ] **Step 1: Write the failing controller tests**

```dart
import 'dart:async';
import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recording_playback_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRecorder implements HifzRecorderService {
  bool permission = true;
  int starts = 0;
  int stops = 0;
  @override
  Future<bool> hasPermission() async => permission;
  @override
  Future<void> start(String path) async => starts++;
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<Duration> stop() async { stops++; return const Duration(seconds: 9); }
  @override
  Stream<RecordingAmplitude> get amplitudeStream => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

class FakePlayback implements HifzRecordingPlaybackService {
  @override
  Future<void> load(File file) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> stop() async {}
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

void main() {
  test('denied permission does not create a recording', () async {
    final temp = await Directory.systemTemp.createTemp('hifz-controller-');
    addTearDown(() => temp.delete(recursive: true));
    final recorder = FakeRecorder()..permission = false;
    final saved = <RecitationRecording>[];
    final controller = HifzRecordingController(
      recorder: recorder,
      files: HifzRecordingFiles(directoryProvider: () async => temp),
      playback: FakePlayback(),
      addRecording: (recording) async {
        saved.add(recording);
        return recording;
      },
    );
    await controller.selectRange(QuranRange.surah(112));
    await controller.start();
    expect(recorder.starts, 0);
    expect(saved, isEmpty);
    expect(controller.state, HifzRecorderState.permissionDenied);
    await controller.dispose();
  });

  test('stop persists metadata only after a real recorder stop', () async {
    final temp = await Directory.systemTemp.createTemp('hifz-controller-');
    addTearDown(() => temp.delete(recursive: true));
    final recorder = FakeRecorder();
    final saved = <RecitationRecording>[];
    final controller = HifzRecordingController(
      recorder: recorder,
      files: HifzRecordingFiles(directoryProvider: () async => temp),
      playback: FakePlayback(),
      addRecording: (recording) async {
        saved.add(recording);
        return recording;
      },
    );
    await controller.selectRange(QuranRange.surah(112));
    await controller.start();
    await controller.stop();
    expect(recorder.starts, 1);
    expect(recorder.stops, 1);
    expect(saved, hasLength(1));
    expect(controller.currentRecording?.durationMs, 9000);
    await controller.dispose();
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_recording_controller_test.dart`

Expected: FAIL because the controller does not exist.

- [ ] **Step 3: Implement controller lifecycle**

Inject recorder, file service, playback service, ID factory, clock, an `addRecording` callback, and an optional global-audio pause callback. `selectRange` validates the range. `start` checks permission, pauses the global reciter player through the callback, allocates a private path, starts the recorder, and starts elapsed-time/amplitude subscriptions. `pause` and `resume` delegate without allocating a new file. `stop` stops the recorder, creates metadata from the selected range and returned duration, calls `addRecording`, and only then exposes the saved recording. If recorder start/stop fails, remove the incomplete newly allocated file and reset to a clear error state. If metadata persistence fails after a valid recording, preserve the private audio file, surface a recoverable save error, and do not claim the recording is saved. `deleteCurrent` deletes the file first and metadata second; a file-deletion failure keeps metadata and surfaces the error. `dispose` cancels timers/subscriptions and releases services.

- [ ] **Step 4: Implement recitation UI**

Show range selection, microphone permission explanation, record/pause/resume/stop controls, elapsed duration, amplitude waveform, recording date/range, replay/pause/seek, delete/record-again, assisted-comparison action, and manual evaluation action. Distinguish not-determined, denied, restricted, and permanently denied permission states; denied states include an `openAppSettings` action without creating metadata. Use accessible 48px minimum controls and localized privacy copy. The assisted action opens `HifzComparisonScreen`; it never displays a fake transcript. Add a recording action to `HifzSessionScreen` for the current task range.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_recording_controller_test.dart test/hifz_recitation_widget_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/providers/hifz_recording_controller.dart lib/features/hifz/screens/hifz_recitation_screen.dart lib/features/hifz/widgets/recording_waveform.dart test/hifz_recording_controller_test.dart test/hifz_recitation_widget_test.dart`

Expected: no issues.

---

### Task 4: Conservative Arabic normalization and word comparison

**Files:**
- Create: `lib/features/hifz/domain/quran_text_normalizer.dart`
- Create: `lib/features/hifz/domain/quran_text_comparator.dart`
- Modify: `lib/features/hifz/models/hifz_recitation.dart`
- Modify: `lib/features/hifz/models/hifz_state.dart`
- Test: `test/hifz_text_comparison_test.dart`

**Interfaces:**
- Adds `List<int> uncertainTokenIndexes` to `SpeechRecognitionResult`, defaulting to an empty list.
- Produces:
  - `String normalizeQuranForComparison(String input)`
  - `List<String> tokenizeNormalizedQuran(String normalized)`
  - `enum WordDifferenceType { omitted, added, substituted, repeated, order }`
  - `class WordDifference { int? expectedIndex; int? recognizedIndex; WordDifferenceType type; String? expectedWord; String? recognizedWord; }`
  - `class QuranTextComparison { String originalText; String transcript; List<WordDifference> differences; List<int> uncertainTokenIndexes; bool get hasPossibleDifferences; }`
  - `QuranTextComparison compareQuranText({required String canonicalText, required String transcript, List<int> uncertainTokenIndexes = const []})`

- [ ] **Step 1: Write the failing synthetic comparison tests**

```dart
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_text_comparator.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const canonical = 'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ';

  test('exact normalized match has no differences', () {
    final result = compareQuranText(
      canonicalText: canonical,
      transcript: 'قل هو الله أحد الله الصمد',
    );
    expect(result.hasPossibleDifferences, isFalse);
  });

  test('detects a possible omitted word', () {
    final result = compareQuranText(
      canonicalText: canonical,
      transcript: 'قل هو الله أحد الصمد',
    );
    expect(result.differences.any((item) => item.type == WordDifferenceType.omitted), isTrue);
  });

  test('detects additions, substitutions, and repetitions', () {
    expect(compareQuranText(canonicalText: canonical, transcript: '$canonical الله').differences,
      contains(isA<WordDifference>().having((item) => item.type, 'type', WordDifferenceType.added)));
    expect(compareQuranText(canonicalText: canonical, transcript: canonical.replaceFirst('أحد', 'واحد')).differences,
      contains(isA<WordDifference>().having((item) => item.type, 'type', WordDifferenceType.substituted)));
    expect(compareQuranText(canonicalText: canonical, transcript: canonical.replaceFirst('الله', 'الله الله')).differences,
      contains(isA<WordDifference>().having((item) => item.type, 'type', WordDifferenceType.repeated)));
  });

  test('diacritics and documented hamza variants normalize conservatively', () {
    final result = compareQuranText(
      canonicalText: 'أَحَدٌ إِلَّا',
      transcript: 'احد الا',
    );
    expect(result.hasPossibleDifferences, isFalse);
    expect(normalizeQuranForComparison('مَوْلَىٰ'), normalizeQuranForComparison('مولى'));
  });

  test('uncertain tokens remain separate from differences', () {
    final result = compareQuranText(
      canonicalText: canonical,
      transcript: 'قل هو الله أحد الله الصمد',
      uncertainTokenIndexes: [2],
    );
    expect(result.uncertainTokenIndexes, [2]);
    expect(result.hasPossibleDifferences, isFalse);
  });

  test('swapped adjacent words are marked as possible order differences', () {
    final result = compareQuranText(
      canonicalText: 'الله أكبر',
      transcript: 'أكبر الله',
    );
    expect(result.differences, isNotEmpty);
    expect(result.differences.any((item) => item.type == WordDifferenceType.order), isTrue);
  });

  test('schema 1 recognition results migrate with an empty uncertainty list', () async {
    SharedPreferences.setMockInitialValues({
      'alnoor_hifz_state_v1': '{"schemaVersion":1,"recognitionResults":[{"id":"speech-1","recordingId":"rec-1","status":"unavailable","createdAt":"2026-11-29T00:00:00.000Z"}]}',
    });
    final state = await HifzRepository().load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.recognitionResults.single.uncertainTokenIndexes, isEmpty);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_text_comparison_test.dart`

Expected: FAIL because normalization/comparison do not exist.

- [ ] **Step 3: Implement normalization**

Remove Arabic diacritics, Quran pause marks, tatweel, and recognition punctuation for the comparison copy only. Normalize alef variants `أإآٱ` to `ا`, `ؤ` to `و`, and `ئ` to `ي`; preserve standalone hamza and do not normalize ta-marbuta to ha. Collapse whitespace and tokenize on spaces. Keep the original canonical string unchanged in the result.

- [ ] **Step 4: Implement alignment**

Use dynamic-programming edit alignment with match cost 0, substitution cost 1, insertion/deletion cost 1. Convert gaps to omitted/added differences. Detect a recognized token duplicated against the same expected token as repeated. Before classifying substitutions, detect adjacent expected tokens reversed in the recognized sequence and emit one `order` difference for the pair. For remaining substitutions, when the recognized token also appears in the expected sequence within a three-token window, classify it as a possible order difference instead. Store original token indexes and words for display. Uncertain indexes are copied separately and never converted into definite mistakes. Add schema migration 2 that supplies an empty uncertain-token list for existing records and updates repository tests to expect `HifzState.currentSchemaVersion`.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_text_comparison_test.dart test/hifz_recitation_models_test.dart test/hifz_repository_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/domain/quran_text_normalizer.dart lib/features/hifz/domain/quran_text_comparator.dart lib/features/hifz/models/hifz_recitation.dart lib/features/hifz/models/hifz_state.dart test/hifz_text_comparison_test.dart`

Expected: no issues.

---

### Task 5: Recognition abstraction and assisted-review screen

**Files:**
- Create: `lib/features/hifz/services/speech_recognition_service.dart`
- Create: `lib/features/hifz/screens/hifz_comparison_screen.dart`
- Test: `test/hifz_speech_recognition_test.dart`

**Interfaces:**
- Produces:
  - `enum SpeechRecognitionAvailability { available, unavailable, consentRequired, networkRequired, unsupported }`
  - `abstract class SpeechRecognitionService { Future<SpeechRecognitionAvailability> availability(); Future<SpeechRecognitionResult> transcribe(RecitationRecording recording); }`
  - `class UnavailableSpeechRecognitionService implements SpeechRecognitionService`
  - `class HifzComparisonScreen extends StatelessWidget { final RecitationRecording recording; }`

- [ ] **Step 1: Write the failing recognition tests**

```dart
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/services/speech_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v1 recognizer is explicitly unavailable', () async {
    final service = UnavailableSpeechRecognitionService();
    expect(await service.availability(), SpeechRecognitionAvailability.unavailable);
  });

  test('unavailable recognition returns no transcript or confidence', () async {
    final service = UnavailableSpeechRecognitionService();
    final recording = RecitationRecording(
      id: 'rec-1', surah: 112, startAyah: 1, endAyah: 4,
      durationMs: 10000, createdAt: DateTime(2026, 11, 29),
      relativePath: 'rec-1.m4a', evaluationStatus: HifzRecognitionStatus.unavailable,
    );
    final result = await service.transcribe(recording);
    expect(result.status, HifzRecognitionStatus.unavailable);
    expect(result.transcript, isNull);
    expect(result.uncertainTokenIndexes, isEmpty);
    expect(result.toJson().containsKey('confidence'), isFalse);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_speech_recognition_test.dart`

Expected: FAIL because the recognition abstraction does not exist.

- [ ] **Step 3: Implement the honest adapter**

`UnavailableSpeechRecognitionService` always returns `SpeechRecognitionAvailability.unavailable`. `transcribe` returns a persisted-status result with null engine/transcript and no uncertain tokens. It must not read or upload the audio file. Any future adapter must implement the same contract and declare processing/privacy behavior before registration.

- [ ] **Step 4: Implement assisted-review screen**

Load the canonical range through `HifzQuranSource` and show it unchanged with RTL typography. Call `availability()` and display a clear Arabic/English unavailable explanation, privacy note, replay action, and manual-evaluation action. Do not show a transcript box, confidence meter, mismatch list, or success result when recognition is unavailable. Keep the comparison rendering component ready to accept a real `QuranTextComparison` later without simulating one.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_speech_recognition_test.dart test/hifz_text_comparison_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/services/speech_recognition_service.dart lib/features/hifz/screens/hifz_comparison_screen.dart test/hifz_speech_recognition_test.dart`

Expected: no issues.

---

### Task 6: Dual evaluation, mastery updates, and weak verses

**Files:**
- Create: `lib/features/hifz/domain/mastery_service.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Modify: `lib/features/hifz/screens/hifz_recitation_screen.dart`
- Test: `test/hifz_mastery_revision_test.dart`

**Interfaces:**
- Produces:
  - `class MasteryUpdate { VerseMastery mastery; RevisionSchedule schedule; }`
  - `class MasteryService { static MasteryUpdate applyEvaluation({required VerseMastery previous, required HifzEvaluation evaluation, required DateTime now, RevisionSchedule? previousSchedule, String? notes}); }`
  - Adds `Future<void> submitEvaluation({required QuranRange range, String? recordingId, required HifzEvaluation evaluation, String notes})` to `HifzProvider`.

- [ ] **Step 1: Write the failing mastery tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/mastery_service.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 29);
  final initial = VerseMastery(
    ref: const QuranRef(surah: 112, ayah: 1),
    level: HifzMasteryLevel.notAssessed,
  );

  test('one success becomes memorized, not permanently mastered', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.mastered,
      now: now,
    );
    expect(update.mastery.level, HifzMasteryLevel.memorized);
    expect(update.mastery.successfulAttempts, 1);
    expect(update.schedule.nextDueDate, DateTime(2026, 11, 30));
  });

  test('repeated spaced successes can reach mastered', () {
    var mastery = initial;
    for (final days in [0, 1, 4]) {
      mastery = MasteryService.applyEvaluation(
        previous: mastery,
        evaluation: HifzEvaluation.mastered,
        now: now.add(Duration(days: days)),
      ).mastery;
    }
    expect(mastery.level, HifzMasteryLevel.mastered);
    expect(mastery.successfulAttempts, 3);
  });

  test('struggle shortens revision and records weak performance', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.notMastered,
      now: now,
    );
    expect(update.mastery.level, HifzMasteryLevel.needsRevision);
    expect(update.mastery.revisionAttempts, 1);
    expect(update.schedule.nextDueDate, now);
  });

  test('not tested does not invent mastery', () {
    final update = MasteryService.applyEvaluation(
      previous: initial,
      evaluation: HifzEvaluation.notTested,
      now: now,
    );
    expect(update.mastery.level, HifzMasteryLevel.notAssessed);
    expect(update.mastery.successfulAttempts, 0);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_mastery_revision_test.dart`

Expected: FAIL because mastery rules do not exist.

- [ ] **Step 3: Implement mastery rules**

`mastered` increments successful attempts. Attempts 1–2 produce `memorized`; attempt 3 or later produces `mastered` only when the previous two evaluations were successful. `needsRevision` and `notMastered` increment revision attempts, set `needsRevision`, reset the successful streak, and schedule same-day or next-day review. `notTested` changes no mastery counters and schedules no success interval. Successful intervals are 1, 3, 7, 14, and 30 days based on the successful streak. Notes and last evaluation are preserved. `HifzProvider.submitEvaluation` appends an evaluation record, updates every ayah in the range, updates revision schedules, saves, and notifies only after success.

- [ ] **Step 4: Implement manual evaluation UI**

Show the four required Arabic labels with English translations, optional notes, save/cancel actions, and a confirmation that self-evaluation updates future revision. The user can correct or override any assisted suggestion. Do not automatically submit mastery when a recording stops.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_mastery_revision_test.dart test/hifz_plan_provider_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/domain/mastery_service.dart lib/features/hifz/providers/hifz_provider.dart test/hifz_mastery_revision_test.dart`

Expected: no issues.

---

### Task 7: Spaced revision and weak-verse screens

**Files:**
- Create: `lib/features/hifz/domain/revision_scheduler.dart`
- Create: `lib/features/hifz/screens/hifz_revision_screen.dart`
- Modify: `lib/features/hifz/providers/hifz_provider.dart`
- Test: `test/hifz_revision_screen_test.dart`

**Interfaces:**
- Produces:
  - `List<VerseMastery> weakVerses(List<VerseMastery> mastery, {required DateTime now})`
  - `List<VerseMastery> overdueVerses(List<VerseMastery> mastery, {required DateTime now})`
  - `class HifzRevisionScreen extends StatelessWidget`
  - Adds `Future<void> completeRevision({required QuranRange range, required int completed, required int total})` to `HifzProvider`.

- [ ] **Step 1: Write the failing scheduler tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/domain/revision_scheduler.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 29);

  test('weak verses include repeated struggle and user revision state', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.needsRevision,
        revisionAttempts: 2,
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.mastered,
        successfulAttempts: 5,
      ),
    ];
    expect(weakVerses(mastery, now: now).map((item) => item.ref.ayah), [1]);
  });

  test('overdue verses remain visible after their date passes', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.memorized,
        nextRevisionDate: DateTime(2026, 11, 20),
      ),
    ];
    expect(overdueVerses(mastery, now: now), hasLength(1));
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_revision_screen_test.dart`

Expected: FAIL because revision screening does not exist.

- [ ] **Step 3: Implement revision logic**

Weak verses are entries with at least two revision attempts, a latest evaluation of needs revision/not mastered, or a next review more than seven days overdue. Recognition uncertainty may add a separate visual marker when a real recognizer exists, but it never changes a definite-error count. Overdue verses are entries whose next revision date is before today and are never removed for being late. `completeRevision` appends a `RevisionSession`, updates completed ayah mastery through the existing evaluation flow when the user supplies an evaluation, and preserves incomplete items.

- [ ] **Step 4: Implement revision UI**

Provide sections for today, overdue, weak verses, recently memorized, and completed sessions. Each item shows canonical range, last evaluation, next due date, attempt counts, and a start-revision action. Starting a revision opens `HifzSessionScreen` in revision mode. Empty states explain how to add memorized content or complete a session.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_revision_screen_test.dart test/hifz_mastery_revision_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/domain/revision_scheduler.dart lib/features/hifz/screens/hifz_revision_screen.dart test/hifz_revision_screen_test.dart`

Expected: no issues.

---

### Task 8: Seven scoped test modes

**Files:**
- Create: `lib/features/hifz/domain/hifz_test_generator.dart`
- Create: `lib/features/hifz/screens/hifz_test_screen.dart`
- Test: `test/hifz_test_generator_test.dart`

**Interfaces:**
- Adds enum `HifzTestMode { openBook, closedBook, missingAyah, randomMemorized, fullSurah, randomRange, weakVerses }`.
- Produces:
  - `class HifzTestQuestion { QuranRange range; QuranRef? promptRef; QuranRef? answerRef; bool requiresHiddenText; }`
  - `class HifzTestGenerator { static List<HifzTestQuestion> generate({required HifzTestMode mode, required List<MemorizationSegment> scope, required List<VerseMastery> mastery, QuranRef? anchor, int? randomSeed}); }`

- [ ] **Step 1: Write the failing generator tests**

```dart
import 'package:back_to_prayer/features/hifz/domain/hifz_test_generator.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final scope = [
    MemorizationSegment(
      id: 'seg-1', range: QuranRange.surah(112),
      status: HifzMasteryLevel.memorized, createdAt: DateTime(2026, 11, 29), source: 'goal',
    ),
  ];

  test('each scoped mode returns canonical references; weak mode may be empty', () {
    for (final mode in HifzTestMode.values.where((mode) => mode != HifzTestMode.weakVerses)) {
      final questions = HifzTestGenerator.generate(
        mode: mode, scope: scope, mastery: const [], randomSeed: 7,
      );
      expect(questions, isNotEmpty, reason: mode.name);
      for (final question in questions) {
        expect(question.range.isValid, isTrue);
        expect(question.range.start.surah, 112);
      }
    }
    expect(HifzTestGenerator.generate(
      mode: HifzTestMode.weakVerses, scope: scope, mastery: const [], randomSeed: 7,
    ), isEmpty);
  });

  test('weak-verses mode excludes strong verses when weak items exist', () {
    final mastery = [
      VerseMastery(ref: const QuranRef(surah: 112, ayah: 1), level: HifzMasteryLevel.needsRevision, revisionAttempts: 3),
      VerseMastery(ref: const QuranRef(surah: 112, ayah: 2), level: HifzMasteryLevel.mastered, successfulAttempts: 5),
    ];
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.weakVerses, scope: scope, mastery: mastery, randomSeed: 1,
    );
    expect(questions.every((question) => question.range.start.ayah == 1), isTrue);
  });

  test('empty scope returns no questions instead of testing unmemorized text', () {
    expect(HifzTestGenerator.generate(
      mode: HifzTestMode.randomMemorized, scope: const [], mastery: const [], randomSeed: 1,
    ), isEmpty);
  });
}
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `flutter test test/hifz_test_generator_test.dart`

Expected: FAIL because the generator does not exist.

- [ ] **Step 3: Implement all seven modes**

Build the eligible ayah set from `scope` only, deduplicated in canonical order. Open-book uses visible text; closed-book hides it. Missing-ayah uses an eligible ayah as the prompt and the next eligible ayah in the same surah as the answer. Random-memorized shuffles with `Random(randomSeed ?? 0)`. Full-surah groups the selected scope by surah. Random-range selects a contiguous eligible run. Weak-verses filters to weak mastery entries and returns empty if none exist. Never add an ayah merely because it is adjacent to scope.

- [ ] **Step 4: Implement test UI**

Show mode selection, scope summary, question progress, canonical prompt where allowed, hidden text for closed-book/missing-ayah modes, reveal action, replay/listening action, and manual self-evaluation. Completing a test appends evaluation history through `HifzProvider.submitEvaluation`; it does not auto-master content. Preserve surah/ayah order for non-random modes.

- [ ] **Step 5: Run tests and verify they pass**

Run: `flutter test test/hifz_test_generator_test.dart test/hifz_mastery_revision_test.dart test/quran_navigation_test.dart`

Expected: PASS.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/hifz/domain/hifz_test_generator.dart lib/features/hifz/screens/hifz_test_screen.dart test/hifz_test_generator_test.dart`

Expected: no issues.

---

## Part 3 Completion Gate

- Microphone permission denial is graceful and never creates metadata.
- Start/pause/resume/stop, waveform, replay, deletion, and metadata persistence work with real device services and fake-backed tests.
- Audio files remain in app-private storage and are never uploaded.
- V1 recognition is explicitly unavailable and produces no transcript or confidence.
- Synthetic comparison tests cover exact, omission, addition, substitution, repetition, diacritics, hamza, uncertainty, and ordering.
- Manual evaluation overrides assisted suggestions and updates mastery/revision only after save.
- One success does not permanently master a difficult passage.
- Weak and overdue revision remains visible.
- All seven test modes use only memorized/scoped content.
- Existing reader, audio, navigation, saved-library, notification, and Quran integrity tests still pass.
