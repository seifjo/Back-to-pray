import 'dart:async';
import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recording_playback_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late HifzRecordingFiles files;
  late _Recorder recorder;
  late _Playback playback;
  late HifzRecordingController controller;
  late List<RecitationRecording> saved;
  late List<String> deleted;
  var ids = 0;
  var failSave = false;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('alnoor_hifz_controller_');
    files = HifzRecordingFiles(directoryProvider: () async => root);
    recorder = _Recorder();
    playback = _Playback();
    saved = [];
    deleted = [];
    ids = 0;
    failSave = false;
    controller = HifzRecordingController(
      recorder: recorder,
      files: files,
      playback: playback,
      addRecording: (recording) async {
        if (failSave) throw StateError('save failed');
        saved.add(recording);
        return recording;
      },
      deleteRecording: (id) async => deleted.add(id),
      idFactory: () => 'id-${ids++}',
      clock: () => DateTime.utc(2026, 11, 29, 12),
    );
  });

  tearDown(() async {
    await controller.dispose();
    await root.delete(recursive: true);
  });

  test('does not record without an explicit range', () async {
    await controller.start();
    expect(recorder.starts, 0);
    expect(controller.error, 'hifzSelectRangeFirst');
  });

  test('surfaces microphone denial without allocating audio', () async {
    recorder.permission = false;
    await controller.selectRange(
      const QuranRange(
        start: QuranRef(surah: 1, ayah: 1),
        end: QuranRef(surah: 1, ayah: 1),
      ),
    );
    await controller.start();
    expect(controller.state, HifzRecorderState.permissionDenied);
    expect(recorder.starts, 0);
  });

  test(
    'stops, persists metadata, and reuses the private file identifier',
    () async {
      await controller.selectRange(
        const QuranRange(
          start: QuranRef(surah: 2, ayah: 3),
          end: QuranRef(surah: 2, ayah: 4),
        ),
      );
      await controller.start();
      await controller.stop();

      expect(recorder.stops, 1);
      expect(saved, hasLength(1));
      expect(saved.single.id, 'id-0');
      expect(saved.single.relativePath, 'id-0.m4a');
      expect(saved.single.durationMs, 9000);
      expect(saved.single.surah, 2);
      expect(saved.single.startAyah, 3);
      expect(saved.single.endAyah, 4);
      expect(controller.currentRecording, saved.single);
      expect(controller.state, HifzRecorderState.ready);
    },
  );

  test('pauses and resumes recording without saving until stopped', () async {
    await controller.selectRange(
      const QuranRange(
        start: QuranRef(surah: 1, ayah: 1),
        end: QuranRef(surah: 1, ayah: 1),
      ),
    );
    await controller.start();
    await controller.pause();
    expect(recorder.pauses, 1);
    await controller.resume();
    expect(recorder.resumes, 1);
    expect(saved, isEmpty);
    await controller.stop();
    expect(saved, hasLength(1));
  });

  test('save failure preserves the audio file and reports failure', () async {
    failSave = true;
    await controller.selectRange(
      const QuranRange(
        start: QuranRef(surah: 1, ayah: 1),
        end: QuranRef(surah: 1, ayah: 1),
      ),
    );
    await controller.start();
    await controller.stop();

    expect(controller.error, 'hifzRecordSaveFailed');
    expect(controller.state, HifzRecorderState.error);
    expect(
      await File('${root.path}/hifz_recordings/id-0.m4a').exists(),
      isTrue,
    );
  });

  test('private playback and deletion use the stored relative path', () async {
    final file = await files.allocate('stored');
    await file.writeAsBytes([1, 2, 3]);
    saved.add(
      RecitationRecording(
        id: 'stored',
        surah: 1,
        startAyah: 1,
        endAyah: 1,
        durationMs: 1000,
        createdAt: DateTime.utc(2026, 11, 29),
        relativePath: 'stored.m4a',
        evaluationStatus: HifzRecognitionStatus.unavailable,
      ),
    );
    await controller.openRecording(saved.single);

    await controller.playCurrent();
    expect(playback.loadedPath, file.path);
    expect(playback.playing, isTrue);
    await controller.deleteCurrent();
    expect(deleted, ['stored']);
    expect(await file.exists(), isFalse);
  });

  test(
    'reset clears transient state and leaves the controller reusable',
    () async {
      await controller.selectRange(
        const QuranRange(
          start: QuranRef(surah: 2, ayah: 3),
          end: QuranRef(surah: 2, ayah: 4),
        ),
      );
      await controller.start();
      recorder.amplitudes.add(
        const RecordingAmplitude(current: 0.5, max: 0.75),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(
        controller.elapsed,
        greaterThanOrEqualTo(const Duration(seconds: 1)),
      );
      expect(controller.waveform, isNotEmpty);
      await controller.stop();
      expect(controller.currentRecording, isNotNull);

      playback.positions.add(const Duration(seconds: 4));
      playback.durations.add(const Duration(seconds: 9));
      await Future<void>.delayed(Duration.zero);
      await controller.playCurrent();
      expect(controller.playbackState, HifzPlaybackState.playing);
      playback.failLoad = true;
      await controller.playCurrent();
      expect(controller.error, 'hifzPlaybackFailed');

      await controller.reset();

      expect(controller.state, HifzRecorderState.idle);
      expect(controller.selectedRange, isNull);
      expect(controller.currentRecording, isNull);
      expect(controller.hasPendingRecording, isFalse);
      expect(controller.elapsed, Duration.zero);
      expect(controller.amplitude.current, 0);
      expect(controller.amplitude.max, 0);
      expect(controller.waveform, isEmpty);
      expect(controller.playbackState, HifzPlaybackState.idle);
      expect(controller.playbackPosition, Duration.zero);
      expect(controller.playbackDuration, isNull);
      expect(controller.error, isNull);
      expect(playback.stopCalls, greaterThan(0));

      await controller.selectRange(
        const QuranRange(
          start: QuranRef(surah: 112, ayah: 1),
          end: QuranRef(surah: 112, ayah: 1),
        ),
      );
      await controller.start();
      await controller.stop();
      expect(saved, hasLength(2));
    },
  );

  test(
    'reset refuses an active recording without stopping or discarding it',
    () async {
      const range = QuranRange(
        start: QuranRef(surah: 1, ayah: 1),
        end: QuranRef(surah: 1, ayah: 1),
      );
      await controller.selectRange(range);
      await controller.start();

      await expectLater(controller.reset(), throwsStateError);
      expect(controller.state, HifzRecorderState.recording);
      expect(controller.selectedRange, range);
      expect(recorder.stops, 0);
      await controller.stop();
    },
  );

  test('reset refuses a paused recording without discarding it', () async {
    const range = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 1),
    );
    await controller.selectRange(range);
    await controller.start();
    await controller.pause();

    await expectLater(controller.reset(), throwsStateError);
    expect(controller.state, HifzRecorderState.paused);
    expect(controller.selectedRange, range);
    expect(recorder.stops, 0);
    await controller.stop();
  });

  test('reset refuses while a recording is stopping', () async {
    const range = QuranRange(
      start: QuranRef(surah: 1, ayah: 1),
      end: QuranRef(surah: 1, ayah: 1),
    );
    await controller.selectRange(range);
    await controller.start();
    recorder.stopCompleter = Completer<Duration>();
    final stopping = controller.stop();
    expect(controller.state, HifzRecorderState.stopping);

    await expectLater(controller.reset(), throwsStateError);
    expect(controller.state, HifzRecorderState.stopping);
    expect(controller.selectedRange, range);
    expect(recorder.stops, 1);

    recorder.stopCompleter!.complete(const Duration(seconds: 2));
    await stopping;
  });
}

class _Recorder implements HifzRecorderService {
  bool permission = true;
  int starts = 0;
  int stops = 0;
  int pauses = 0;
  int resumes = 0;
  Completer<Duration>? stopCompleter;
  final amplitudes = StreamController<RecordingAmplitude>.broadcast();

  @override
  Future<bool> hasPermission() async => permission;
  @override
  Future<void> start(String path) async {
    starts++;
    await File(path).writeAsBytes([1, 2, 3]);
  }

  @override
  Future<void> pause() async => pauses++;
  @override
  Future<void> resume() async => resumes++;
  @override
  Future<Duration> stop() async {
    stops++;
    return stopCompleter == null
        ? const Duration(seconds: 9)
        : await stopCompleter!.future;
  }

  @override
  Stream<RecordingAmplitude> get amplitudeStream => amplitudes.stream;
  @override
  Future<void> dispose() async {
    await amplitudes.close();
  }
}

class _Playback implements HifzRecordingPlaybackService {
  String? loadedPath;
  bool playing = false;
  bool failLoad = false;
  int stopCalls = 0;
  final positions = StreamController<Duration>.broadcast();
  final durations = StreamController<Duration?>.broadcast();

  @override
  Future<void> load(File file) async {
    if (failLoad) throw StateError('load failed');
    loadedPath = file.path;
  }

  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> stop() async {
    stopCalls++;
    playing = false;
  }

  @override
  Stream<Duration> get positionStream => positions.stream;
  @override
  Stream<Duration?> get durationStream => durations.stream;
  @override
  Future<void> dispose() async {
    await positions.close();
    await durations.close();
  }
}
