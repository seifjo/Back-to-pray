import 'dart:async';
import 'dart:math' as math;

import 'package:record/record.dart';

enum HifzRecorderState {
  idle,
  ready,
  recording,
  paused,
  stopping,
  permissionDenied,
  error,
}

class RecordingAmplitude {
  const RecordingAmplitude({required this.current, required this.max});

  final double current;
  final double max;
}

class HifzRecorderException implements Exception {
  const HifzRecorderException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'HifzRecorderException: $message';
}

abstract class HifzRecorderService {
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<void> pause();
  Future<void> resume();
  Future<Duration> stop();
  Stream<RecordingAmplitude> get amplitudeStream;
  Future<void> dispose();
}

abstract class HifzRecorderAdapter {
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<void> pause();
  Future<void> resume();
  Future<Duration> stop();
  Stream<Amplitude> get amplitudeStream;
  Future<void> dispose();
}

class PackageRecorderAdapter implements HifzRecorderAdapter {
  PackageRecorderAdapter() : _recorder = AudioRecorder();
  final AudioRecorder _recorder;
  late final Stream<Amplitude> _amplitude = _recorder.onAmplitudeChanged(
    const Duration(milliseconds: 120),
  );

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) => _recorder.start(
    const RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 96000,
      sampleRate: 44100,
      numChannels: 1,
      noiseSuppress: false,
      audioInterruption: AudioInterruptionMode.pause,
    ),
    path: path,
  );

  @override
  Future<void> pause() => _recorder.pause();

  @override
  Future<void> resume() => _recorder.resume();

  @override
  Future<Duration> stop() => _recorder.stop().then((_) => Duration.zero);

  @override
  Stream<Amplitude> get amplitudeStream => _amplitude;

  @override
  Future<void> dispose() => _recorder.dispose();
}

class RecordHifzRecorderService implements HifzRecorderService {
  RecordHifzRecorderService({
    HifzRecorderAdapter? adapter,
    DateTime Function()? clock,
  }) : _adapter = adapter ?? PackageRecorderAdapter(),
       _clock = clock ?? DateTime.now;

  final HifzRecorderAdapter _adapter;
  final DateTime Function() _clock;
  Duration _recorded = Duration.zero;
  DateTime? _segmentStartedAt;

  Duration get _activeDuration {
    final startedAt = _segmentStartedAt;
    return _recorded +
        (startedAt == null ? Duration.zero : _clock().difference(startedAt));
  }

  @override
  Future<bool> hasPermission() async {
    try {
      return await _adapter.hasPermission();
    } catch (error) {
      throw HifzRecorderException(
        'Unable to check microphone permission.',
        cause: error,
      );
    }
  }

  @override
  Future<void> start(String path) async {
    if (path.trim().isEmpty) {
      throw const HifzRecorderException(
        'A private recording path is required.',
      );
    }
    try {
      await _adapter.start(path);
      _recorded = Duration.zero;
      _segmentStartedAt = _clock();
    } catch (error) {
      throw HifzRecorderException('Unable to start recording.', cause: error);
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _adapter.pause();
      _recorded = _activeDuration;
      _segmentStartedAt = null;
    } catch (error) {
      throw HifzRecorderException('Unable to pause recording.', cause: error);
    }
  }

  @override
  Future<void> resume() async {
    try {
      await _adapter.resume();
      _segmentStartedAt = _clock();
    } catch (error) {
      throw HifzRecorderException('Unable to resume recording.', cause: error);
    }
  }

  @override
  Future<Duration> stop() async {
    try {
      final duration = _activeDuration;
      await _adapter.stop();
      _segmentStartedAt = null;
      _recorded = Duration.zero;
      return duration;
    } catch (error) {
      throw HifzRecorderException('Unable to stop recording.', cause: error);
    }
  }

  @override
  Stream<RecordingAmplitude> get amplitudeStream => _adapter.amplitudeStream
      .map((sample) {
        double level(double db) =>
            db.isFinite ? math.pow(10, db / 20).toDouble().clamp(0.0, 1.0) : 0;
        return RecordingAmplitude(
          current: level(sample.current),
          max: level(sample.max),
        );
      })
      .handleError((Object _) {
        // Amplitude is cosmetic; recorder lifecycle errors are surfaced separately.
      });

  @override
  Future<void> dispose() async {
    try {
      await _adapter.dispose();
    } catch (error) {
      throw HifzRecorderException('Unable to release recorder.', cause: error);
    }
  }
}
