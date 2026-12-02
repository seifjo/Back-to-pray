import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../models/asr_output.dart';
import 'ctc_decoder.dart';
import 'onnx_asr_bridge.dart';
import 'quran_asr_model_spec.dart';

/// The result of preparing the recognition engine.
enum AsrEngineState {
  /// The model has not been checked yet.
  unknown,

  /// The model files are present and verified; recognition is available offline.
  ready,

  /// The model is not installed; the user must download it first.
  notInstalled,

  /// The model files exist but failed integrity verification.
  integrityFailed,

  /// The native runtime failed to load the model.
  loadFailed,

  /// The current platform has no native bridge implementation.
  unsupported,
}

/// High-level Quran recitation recognition service.
///
/// This is the real recognizer: it loads the verified Tilawi FastConformer model
/// through the native [OnnxAsrBridge], runs actual CPU inference over 16 kHz mono
/// float32 PCM, and CTC-decodes the log-probabilities into Arabic word tokens
/// with uncalibrated acoustic confidence and frame-derived timing.
///
/// It never fabricates a transcript or confidence. On any failure it returns an
/// [AsrOutput] with an explicit [RecognitionFailureKind] and no tokens.
class QuranAsrService {
  QuranAsrService({
    required OnnxAsrBridge bridge,
    required Future<String> vocabProvider,
    this.decoder = const CtcDecoder(),
    this.frameStrideMs = 80,
  }) : _bridge = bridge,
       _vocabProvider = vocabProvider;

  final OnnxAsrBridge _bridge;
  final Future<String> _vocabProvider;
  final CtcDecoder decoder;

  /// Time per emitted CTC frame in milliseconds. The FastConformer export uses a
  /// 0.08 s frame stride (80 ms) after subsampling; used only for timing.
  final int frameStrideMs;

  AsrEngineState _state = AsrEngineState.unknown;
  Map<int, String>? _vocab;
  String? _lastError;

  AsrEngineState get state => _state;
  String? get lastError => _lastError;
  bool get isReady => _state == AsrEngineState.ready;

  /// Verifies the model file is present and loads it through the native bridge.
  ///
  /// [modelPath] is the absolute app-private path to the verified `.onnx` file.
  /// Returns the resulting [AsrEngineState]. Never throws for expected states;
  /// unexpected native errors become [AsrEngineState.loadFailed].
  Future<AsrEngineState> initialize(String modelPath) async {
    _lastError = null;
    try {
      final ok = await _bridge.loadModel(modelPath);
      if (!ok) {
        _state = AsrEngineState.loadFailed;
        _lastError = 'Native bridge reported the model could not be loaded.';
        return _state;
      }
      final vocabText = await _vocabProvider;
      _vocab = parseVocab(vocabText);
      if (_vocab == null || _vocab!.isEmpty) {
        _state = AsrEngineState.integrityFailed;
        _lastError = 'Vocabulary could not be parsed.';
        return _state;
      }
      _state = AsrEngineState.ready;
      return _state;
    } on MissingPluginException {
      _state = AsrEngineState.unsupported;
      _lastError = 'No native ONNX bridge is available on this platform.';
      return _state;
    } catch (error) {
      _state = AsrEngineState.loadFailed;
      _lastError = error.toString();
      return _state;
    }
  }

  /// Marks the engine as not installed (e.g. after a failed download check).
  void markNotInstalled([String? reason]) {
    _state = AsrEngineState.notInstalled;
    _lastError = reason;
  }

  /// Runs real recognition over [samples] (16 kHz mono float32 in [-1, 1]).
  ///
  /// Returns a real [AsrOutput]. Never fabricates tokens or confidence.
  Future<AsrOutput> recognize(Float32List samples, int sampleCount) async {
    if (_state != AsrEngineState.ready || _vocab == null) {
      return _failure(RecognitionFailureKind.modelUnavailable);
    }
    if (sampleCount <= 0 || samples.length < sampleCount) {
      return _failure(RecognitionFailureKind.noSpeech);
    }

    final stopwatch = Stopwatch()..start();
    final OnnxRawResult? raw;
    try {
      raw = await _bridge.run(samples, sampleCount);
    } catch (error) {
      _lastError = error.toString();
      return _failure(RecognitionFailureKind.engineError);
    }
    stopwatch.stop();

    if (raw == null) {
      return _failure(RecognitionFailureKind.modelUnavailable);
    }

    final output = decoder.decode(
      logProbs: raw.logProbs,
      timeSteps: raw.timeSteps,
      vocabSize: raw.vocabSize,
      vocab: _vocab!,
      blankId: QuranAsrModelSpec.blankId,
      engineVersion: _bridge.runtimeVersion,
      modelVersion: QuranAsrModelSpec.version,
      audioDurationMs: (sampleCount * 1000) ~/ QuranAsrModelSpec.sampleRate,
      frameStrideMs: frameStrideMs,
    );

    if (!output.succeeded) {
      // Decoder found no speech; preserve the no-speech/low-confidence reason.
      return output;
    }
    return AsrOutput(
      tokens: output.tokens,
      engineVersion: output.engineVersion,
      modelVersion: output.modelVersion,
      audioDurationMs: output.audioDurationMs,
      inferenceMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<void> close() => _bridge.close();

  AsrOutput _failure(RecognitionFailureKind kind) => AsrOutput(
    tokens: const [],
    engineVersion: _bridge.runtimeVersion,
    modelVersion: QuranAsrModelSpec.version,
    audioDurationMs: 0,
    failure: kind,
  );
}