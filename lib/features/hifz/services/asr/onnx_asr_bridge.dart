import 'dart:typed_data';

/// The low-level contract with the native ONNX Runtime bridge.
///
/// A real implementation loads the versioned Tilawi FastConformer ONNX model
/// from app-private storage and runs actual inference. This interface is
/// deliberately small so the Dart side stays testable with a fake, while the
/// production implementation is a native Kotlin/Swift bridge over ONNX Runtime.
abstract class OnnxAsrBridge {
  /// Loads the model from [modelPath] (an absolute app-private file path).
  ///
  /// Returns true when the model initialized successfully. Throws on failure so
  /// the caller can surface a model-unavailable state instead of faking output.
  Future<bool> loadModel(String modelPath);

  /// Runs real inference over 16 kHz mono float32 PCM samples.
  ///
  /// Returns the raw log-probabilities `[T, vocab]` as a flat row-major float
  /// list plus the time-step count and vocabulary size. Returns null when the
  /// session is not loaded.
  Future<OnnxRawResult?> run(Float32List samples, int sampleCount);

  /// Releases native session resources deterministically.
  Future<void> close();

  /// The runtime/engine version string reported by the native layer.
  String get runtimeVersion;
}

/// The raw tensor output of one inference pass, before CTC decoding.
class OnnxRawResult {
  const OnnxRawResult({
    required this.logProbs,
    required this.timeSteps,
    required this.vocabSize,
  });

  /// Flat row-major log-probabilities of shape `[timeSteps * vocabSize]`.
  final Float32List logProbs;
  final int timeSteps;
  final int vocabSize;
}