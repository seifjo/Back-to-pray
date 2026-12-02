import 'dart:async';
import 'dart:math' as math;

import 'package:record/record.dart';

import 'hifz_recorder_service.dart';

/// A [HifzRecorderService] adapter that records 16 kHz mono PCM16 WAV.
///
/// This matches the Tilawi FastConformer model input exactly (16 kHz mono), so
/// no decoder or resampler is needed for recognition. The original WAV file is
/// the user's private recording and is never modified by preprocessing.
class Pcm16WavRecorderService implements HifzRecorderService {
  Pcm16WavRecorderService({HifzRecorderAdapter? adapter})
    : _adapter = adapter ?? _WavRecorderAdapter();

  final HifzRecorderAdapter _adapter;

  @override
  Future<bool> hasPermission() => _adapter.hasPermission();

  @override
  Future<void> start(String path) => _adapter.start(path);

  @override
  Future<void> pause() => _adapter.pause();

  @override
  Future<void> resume() => _adapter.resume();

  @override
  Future<Duration> stop() => _adapter.stop();

  @override
  Stream<RecordingAmplitude> get amplitudeStream =>
      _adapter.amplitudeStream.map((sample) {
        double level(double db) => db.isFinite
            ? math.pow(10, db / 20).toDouble().clamp(0.0, 1.0)
            : 0.0;
        return RecordingAmplitude(
          current: level(sample.current),
          max: level(sample.max),
        );
      }).handleError((Object _) {
        // Amplitude is cosmetic; lifecycle errors are surfaced separately.
      });

  @override
  Future<void> dispose() => _adapter.dispose();
}

/// The concrete `record` package adapter configured for 16 kHz mono WAV.
class _WavRecorderAdapter implements HifzRecorderAdapter {
  _WavRecorderAdapter() : _recorder = AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) => _recorder.start(
    const RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: 16000,
      numChannels: 1,
      bitRate: 256000,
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
  Stream<Amplitude> get amplitudeStream =>
      _recorder.onAmplitudeChanged(const Duration(milliseconds: 120));

  @override
  Future<void> dispose() => _recorder.dispose();
}