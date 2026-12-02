import 'dart:async';
import 'dart:io';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recording_playback_service.dart';
import 'package:flutter/foundation.dart';

class HifzTestRecorder implements HifzRecorderService {
  final _amplitudes = StreamController<RecordingAmplitude>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );

  bool permission = true;
  int starts = 0;
  int stops = 0;
  int pauses = 0;
  int resumes = 0;
  int disposeCalls = 0;
  Completer<Duration>? stopCompleter;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start(String path) async => starts++;

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<Duration> stop() async {
    stops++;
    return stopCompleter == null
        ? const Duration(seconds: 3)
        : await stopCompleter!.future;
  }

  @override
  Stream<RecordingAmplitude> get amplitudeStream => _amplitudes.stream;

  @override
  Future<void> dispose() async => disposeCalls++;
}

class HifzTestPlayback implements HifzRecordingPlaybackService {
  final _positions = StreamController<Duration>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );
  final _durations = StreamController<Duration?>(
    sync: true,
    onCancel: () => SynchronousFuture<void>(null),
  );

  int stopCalls = 0;
  int disposeCalls = 0;
  bool playing = false;

  @override
  Future<void> load(File file) async {}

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
  Stream<Duration> get positionStream => _positions.stream;

  @override
  Stream<Duration?> get durationStream => _durations.stream;

  @override
  Future<void> dispose() async => disposeCalls++;
}

class HifzTestFiles extends HifzRecordingFiles {
  HifzTestFiles() : super(directoryProvider: () async => Directory.systemTemp);

  int deleteAllCalls = 0;

  @override
  Future<File> allocate(String recordingId) async => File('$recordingId.m4a');

  @override
  Future<File> resolve(String relativePath) async => File(relativePath);

  @override
  Future<void> delete(String relativePath) async {}

  @override
  Future<void> deleteAll() async => deleteAllCalls++;
}

HifzRecordingController createHifzTestController(
  HifzProvider provider, {
  HifzRecorderService? recorder,
  HifzRecordingFiles? files,
  HifzRecordingPlaybackService? playback,
  String Function()? idFactory,
}) {
  return HifzRecordingController(
    recorder: recorder ?? HifzTestRecorder(),
    files: files ?? HifzTestFiles(),
    playback: playback ?? HifzTestPlayback(),
    addRecording: provider.addRecording,
    deleteRecording: provider.deleteRecording,
    idFactory: idFactory ?? (() => 'test-recording'),
  );
}
