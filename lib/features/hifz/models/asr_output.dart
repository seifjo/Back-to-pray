/// A single recognized token produced by the real ASR engine.
///
/// [text] is the engine's Arabic surface piece joined into a word. [confidence]
/// is an uncalibrated acoustic proxy derived from CTC posteriors (not a
/// calibrated probability). [startMs]/[endMs] come from CTC frame spans and are
/// null when the engine could not produce reliable timing.
class RecognizedToken {
  const RecognizedToken({
    required this.text,
    required this.confidence,
    this.startMs,
    this.endMs,
  });

  final String text;
  final double confidence;
  final int? startMs;
  final int? endMs;

  Map<String, dynamic> toJson() => {
    'text': text,
    'confidence': confidence,
    'startMs': startMs,
    'endMs': endMs,
  };

  factory RecognizedToken.fromJson(Map<String, dynamic> json) =>
      RecognizedToken(
        text: json['text'] is String ? json['text'] as String : '',
        confidence: json['confidence'] is num
            ? (json['confidence'] as num).toDouble()
            : 0.0,
        startMs: json['startMs'] is int ? json['startMs'] as int : null,
        endMs: json['endMs'] is int ? json['endMs'] as int : null,
      );
}

/// Why a recognition attempt produced no usable transcript.
enum RecognitionFailureKind {
  /// The model is not installed or failed to initialize.
  modelUnavailable,

  /// The recording format is not supported for recognition (e.g. legacy AAC).
  unsupportedAudio,

  /// The engine ran but the audio contained no detectable speech.
  noSpeech,

  /// The engine ran but confidence was too low everywhere to trust any word.
  lowConfidence,

  /// A cancellation was requested.
  cancelled,

  /// An unexpected engine or IO error.
  engineError,
}

/// The raw, real output of one recognition pass over a recording.
///
/// This is produced only by the real on-device model. It is never synthesized.
/// [tokens] is empty for every failure/no-speech case, and [failure] explains
/// why. The canonical Quran text is never present here.
class AsrOutput {
  const AsrOutput({
    required this.tokens,
    required this.engineVersion,
    required this.modelVersion,
    required this.audioDurationMs,
    this.failure,
    this.inferenceMs,
  });

  final List<RecognizedToken> tokens;
  final String engineVersion;
  final String modelVersion;
  final int audioDurationMs;
  final RecognitionFailureKind? failure;
  final int? inferenceMs;

  bool get succeeded => failure == null && tokens.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'tokens': tokens.map((token) => token.toJson()).toList(),
    'engineVersion': engineVersion,
    'modelVersion': modelVersion,
    'audioDurationMs': audioDurationMs,
    'failure': failure?.name,
    'inferenceMs': inferenceMs,
  };
}