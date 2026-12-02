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
  late _Recorder recorder;
  late _Files files;
  late _Playback playback;
  late HifzRecordingController controller;
  late List<RecitationRecording> saved;
  late List<String> deletedMetadata;
  var failSave = false;
  var ids = 0;

  setUp(() {
    recorder = _Recorder();
    files = _Files();
    playback = _Playback();
    saved = [];
    deletedMetadata = [];
    failSave = false;
    ids = 0;
    controller = HifzRecordingController(
      recorder: recorder,
      files: files,
      playback: playback,
      addRecording: (recording) async {
        if (failSave) throw StateError('save failed');
        saved.add(recording);
        return recording;
      },
      deleteRecording: (id) async => deletedMetadata.add(id),
      idFactory: () => 'id-${ids++}',
      clock: () => DateTime.utc(2026, 11, 29, 12),
    );
  });

  tearDown(() async {
    await controller.dispose();
    await recorder.amplitudes.close();
    await playback.positions.close();
    await playback.durations.close();
  });

  test('stopping cancels the amplitude subscription', () async {
    await controller.selectRange(_range);
    await controller.start();
    recorder.amplitudes.add(const RecordingAmplitude(current: 0.5, max: 0.75));
    await Future<void>.delayed(Duration.zero);
    expect(controller.waveform, hasLength(1));

    await controller.stop();

    expect(recorder.amplitudeCancellations, 1);
    recorder.amplitudes.add(const RecordingAmplitude(current: 0.9, max: 1));
    await Future<void>.delayed(Duration.zero);
    expect(controller.waveform, hasLength(1));
  });

  test('selecting a range clears amplitude and playback progress', () async {
    await controller.selectRange(_range);
    await controller.start();
    recorder.amplitudes.add(const RecordingAmplitude(current: 0.5, max: 0.75));
    await Future<void>.delayed(Duration.zero);
    await controller.stop();
    await controller.playCurrent();
    playback.positions.add(const Duration(seconds: 4));
    playback.durations.add(const Duration(seconds: 9));
    await Future<void>.delayed(Duration.zero);
    expect(controller.playbackPosition, const Duration(seconds: 4));
    expect(controller.playbackDuration, const Duration(seconds: 9));

    await controller.selectRange(_otherRange);

    expect(controller.amplitude.current, 0);
    expect(controller.amplitude.max, 0);
    expect(controller.waveform, isEmpty);
    expect(controller.playbackPosition, Duration.zero);
    expect(controller.playbackDuration, isNull);
    expect(controller.playbackState, HifzPlaybackState.idle);
  });

  test(
    'opening a recording clears prior amplitude and playback progress',
    () async {
      await controller.selectRange(_range);
      await controller.start();
      recorder.amplitudes.add(
        const RecordingAmplitude(current: 0.5, max: 0.75),
      );
      await Future<void>.delayed(Duration.zero);
      await controller.stop();
      await controller.playCurrent();
      playback.positions.add(const Duration(seconds: 4));
      playback.durations.add(const Duration(seconds: 9));
      await Future<void>.delayed(Duration.zero);
      final other = RecitationRecording(
        id: 'other',
        surah: 112,
        startAyah: 2,
        endAyah: 2,
        durationMs: 2000,
        createdAt: DateTime.utc(2026, 11, 29),
        relativePath: 'other.m4a',
        evaluationStatus: HifzRecognitionStatus.unavailable,
      );

      await controller.openRecording(other);

      expect(controller.currentRecording, other);
      expect(controller.amplitude.current, 0);
      expect(controller.amplitude.max, 0);
      expect(controller.waveform, isEmpty);
      expect(controller.playbackPosition, Duration.zero);
      expect(controller.playbackDuration, isNull);
      expect(controller.playbackState, HifzPlaybackState.idle);
    },
  );

  test('starting a take clears prior playback progress', () async {
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    await controller.playCurrent();
    playback.positions.add(const Duration(seconds: 4));
    playback.durations.add(const Duration(seconds: 9));
    await Future<void>.delayed(Duration.zero);

    await controller.start();

    expect(controller.playbackPosition, Duration.zero);
    expect(controller.playbackDuration, isNull);
    expect(controller.playbackState, HifzPlaybackState.idle);
    await controller.stop();
  });

  test('seek failures are reported without escaping the controller', () async {
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    await controller.playCurrent();
    playback.failSeek = true;

    await controller.seek(const Duration(seconds: 3));

    expect(controller.error, 'hifzPlaybackFailed');
    expect(controller.playbackState, HifzPlaybackState.error);
  });

  test('file deletion failure preserves recording metadata', () async {
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    files.failDelete = true;

    await controller.deleteCurrent();

    expect(saved, hasLength(1));
    expect(deletedMetadata, isEmpty);
    expect(controller.currentRecording, saved.single);
    expect(controller.error, 'hifzDeleteFailed');
  });

  test('retry saves a pending recording after a storage failure', () async {
    failSave = true;
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    expect(controller.hasPendingRecording, isTrue);

    failSave = false;
    await controller.retrySave();

    expect(saved, hasLength(1));
    expect(controller.currentRecording, saved.single);
    expect(controller.hasPendingRecording, isFalse);
    expect(controller.error, isNull);
  });

  test('discard removes the private file without saving metadata', () async {
    failSave = true;
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();

    await controller.discardPending();

    expect(files.deletedPaths, ['id-0.m4a']);
    expect(saved, isEmpty);
    expect(deletedMetadata, isEmpty);
    expect(controller.currentRecording, isNull);
    expect(controller.hasPendingRecording, isFalse);
    expect(controller.state, HifzRecorderState.ready);
  });

  test('range changes preserve a pending save and its private file', () async {
    failSave = true;
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    expect(controller.hasPendingRecording, isTrue);

    await expectLater(controller.selectRange(_otherRange), throwsStateError);

    expect(controller.hasPendingRecording, isTrue);
    expect(controller.selectedRange, _range);
    expect(files.deletedPaths, isEmpty);
  });

  test('opening another recording preserves a pending save', () async {
    failSave = true;
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();
    final other = RecitationRecording(
      id: 'other',
      surah: 112,
      startAyah: 2,
      endAyah: 2,
      durationMs: 2000,
      createdAt: DateTime.utc(2026, 11, 29),
      relativePath: 'other.m4a',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    );

    await controller.openRecording(other);

    expect(controller.hasPendingRecording, isTrue);
    expect(controller.currentRecording, isNull);
    expect(controller.selectedRange, _range);
    expect(files.deletedPaths, isEmpty);
  });

  test('starting another take preserves a pending save', () async {
    failSave = true;
    await controller.selectRange(_range);
    await controller.start();
    await controller.stop();

    await controller.start();

    expect(recorder.starts, 1);
    expect(ids, 1);
    expect(controller.hasPendingRecording, isTrue);
    expect(controller.state, HifzRecorderState.error);
  });

  test('a failed stop keeps the take active and retryable', () async {
    await controller.selectRange(_range);
    await controller.start();
    recorder.failStop = true;

    await controller.stop();

    expect(controller.state, HifzRecorderState.recording);
    expect(controller.hasActiveTake, isTrue);
    expect(controller.error, 'hifzRecordStopFailed');
    expect(saved, isEmpty);
    expect(recorder.amplitudeCancellations, 0);
    recorder.amplitudes.add(const RecordingAmplitude(current: 0.6, max: 0.8));
    await Future<void>.delayed(Duration.zero);
    expect(controller.waveform, hasLength(1));
    recorder.failStop = false;
    await controller.stop();
    expect(saved, hasLength(1));
    expect(controller.state, HifzRecorderState.ready);
    expect(recorder.amplitudeCancellations, 1);
  });

  test('a failed stop while paused preserves the paused take', () async {
    await controller.selectRange(_range);
    await controller.start();
    await controller.pause();
    recorder.failStop = true;

    await controller.stop();

    expect(controller.state, HifzRecorderState.paused);
    expect(controller.hasActiveTake, isTrue);
    expect(controller.error, 'hifzRecordStopFailed');
    recorder.failStop = false;
    await controller.stop();
    expect(saved, hasLength(1));
  });

  test('pending actions are ignored while stopping', () async {
    await controller.selectRange(_range);
    await controller.start();
    recorder.stopCompleter = Completer<Duration>();
    final stopping = controller.stop();

    await controller.retrySave();
    await controller.discardPending();
    expect(files.deletedPaths, isEmpty);
    expect(saved, isEmpty);

    recorder.stopCompleter!.complete(const Duration(seconds: 3));
    await stopping;
    expect(saved, hasLength(1));
  });
}

const _range = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 1),
);
const _otherRange = QuranRange(
  start: QuranRef(surah: 112, ayah: 2),
  end: QuranRef(surah: 112, ayah: 2),
);

class _Recorder implements HifzRecorderService {
  _Recorder() {
    amplitudes = StreamController<RecordingAmplitude>.broadcast(
      onCancel: () => amplitudeCancellations++,
    );
  }

  late final StreamController<RecordingAmplitude> amplitudes;
  int amplitudeCancellations = 0;
  int starts = 0;
  bool failStop = false;
  Completer<Duration>? stopCompleter;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {
    starts++;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<Duration> stop() async {
    if (failStop) throw StateError('stop failed');
    return stopCompleter == null
        ? const Duration(seconds: 9)
        : stopCompleter!.future;
  }

  @override
  Stream<RecordingAmplitude> get amplitudeStream => amplitudes.stream;

  @override
  Future<void> dispose() async {}
}

class _Files extends HifzRecordingFiles {
  _Files() : super(directoryProvider: () async => Directory.systemTemp);

  bool failDelete = false;
  final deletedPaths = <String>[];

  @override
  Future<File> allocate(String recordingId) async => File('$recordingId.m4a');

  @override
  Future<File> resolve(String relativePath) async => File(relativePath);

  @override
  Future<void> delete(String relativePath) async {
    if (failDelete) throw StateError('delete failed');
    deletedPaths.add(relativePath);
  }
}

class _Playback implements HifzRecordingPlaybackService {
  bool failSeek = false;
  final positions = StreamController<Duration>.broadcast();
  final durations = StreamController<Duration?>.broadcast();

  @override
  Future<void> load(File file) async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> seek(Duration position) async {
    if (failSeek) throw StateError('seek failed');
  }

  @override
  Future<void> stop() async {}

  @override
  Stream<Duration> get positionStream => positions.stream;

  @override
  Stream<Duration?> get durationStream => durations.stream;

  @override
  Future<void> dispose() async {}
}
