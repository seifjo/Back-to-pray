import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../models/asr_output.dart';

/// A greedy CTC decoder for the Tilawi FastConformer Quran model.
///
/// The model emits log-probabilities `[1, T, vocab]` over a SentencePiece
/// vocabulary of 1025 pieces (blank id 1024). This decoder performs greedy
/// frame-wise argmax, collapses repeated frames and blanks, detokenizes the
/// pieces into Arabic words, and derives an *uncalibrated* acoustic confidence
/// and CTC frame-span timing for each word.
///
/// It never fabricates timing: when the model does not expose reliable spans the
/// caller passes [frameStrideMs] and the decoder reports frame-derived timing,
/// otherwise null. Confidence is a posterior proxy, not a calibrated probability.
class CtcDecoder {
  const CtcDecoder();

  /// Decodes [logProbs] (shape `[T, vocab]`, row-major) into recognized tokens.
  ///
  /// [vocab] maps a piece id to its SentencePiece piece string. [blankId] is the
  /// CTC blank index. [frameStrideMs] is the time per emitted frame (the model's
  /// subsampling factor times the hop), used only to derive timing.
  AsrOutput decode({
    required Float32List logProbs,
    required int timeSteps,
    required int vocabSize,
    required Map<int, String> vocab,
    required int blankId,
    required String engineVersion,
    required String modelVersion,
    required int audioDurationMs,
    int frameStrideMs = 0,
  }) {
    if (timeSteps <= 0 || vocabSize <= 0) {
      return AsrOutput(
        tokens: const [],
        engineVersion: engineVersion,
        modelVersion: modelVersion,
        audioDurationMs: audioDurationMs,
        failure: RecognitionFailureKind.noSpeech,
      );
    }

    // Greedy argmax per frame with posterior mass of the winning token.
    final bestId = List<int>.filled(timeSteps, blankId);
    final bestLogProb = Float32List(timeSteps);
    for (var t = 0; t < timeSteps; t++) {
      var maxId = blankId;
      var maxVal = double.negativeInfinity;
      final rowStart = t * vocabSize;
      for (var v = 0; v < vocabSize; v++) {
        final value = logProbs[rowStart + v];
        if (value > maxVal) {
          maxVal = value;
          maxId = v;
        }
      }
      bestId[t] = maxId;
      bestLogProb[t] = maxVal;
    }

    // Collapse repeats and blanks into emitted pieces with frame spans.
    final pieces = <_Piece>[];
    for (var t = 0; t < timeSteps; t++) {
      final id = bestId[t];
      if (id == blankId) continue;
      if (t > 0 && bestId[t - 1] == id) {
        // Extend the span of the previous piece.
        pieces.last.endFrame = t;
        continue;
      }
      pieces.add(_Piece(id, t, t, bestLogProb[t]));
    }

    if (pieces.isEmpty) {
      return AsrOutput(
        tokens: const [],
        engineVersion: engineVersion,
        modelVersion: modelVersion,
        audioDurationMs: audioDurationMs,
        failure: RecognitionFailureKind.noSpeech,
      );
    }

    // Detokenize pieces into words. SentencePiece uses "▁" (U+2581) as the word
    // boundary marker; a piece starting with it begins a new word.
    final tokens = <RecognizedToken>[];
    final buffer = StringBuffer();
    double confidenceSum = 0;
    int? wordStartFrame;
    int? wordEndFrame;
    var wordPieceCount = 0;

    void flushWord() {
      if (buffer.isEmpty) return;
      final text = buffer.toString().trim();
      buffer.clear();
      if (text.isEmpty) return;
      final confidence = wordPieceCount == 0
          ? 0.0
          : (confidenceSum / wordPieceCount).clamp(0.0, 1.0);
      final startMs = (wordStartFrame != null && frameStrideMs > 0)
          ? wordStartFrame! * frameStrideMs
          : null;
      final endMs = (wordEndFrame != null && frameStrideMs > 0)
          ? (wordEndFrame! + 1) * frameStrideMs
          : null;
      tokens.add(
        RecognizedToken(
          text: text,
          confidence: confidence.toDouble(),
          startMs: startMs,
          endMs: endMs,
        ),
      );
      confidenceSum = 0;
      wordPieceCount = 0;
      wordStartFrame = null;
      wordEndFrame = null;
    }

    for (final piece in pieces) {
      final raw = vocab[piece.id] ?? '';
      final isBoundary = raw.startsWith('\u2581');
      if (isBoundary && buffer.isNotEmpty) {
        flushWord();
      }
      final cleaned = isBoundary ? raw.substring(1) : raw;
      buffer.write(cleaned);
      // Posterior of the winning frame as an uncalibrated confidence proxy.
      confidenceSum += _expLogProb(piece.maxLogProb);
      wordPieceCount++;
      wordStartFrame ??= piece.startFrame;
      wordEndFrame = piece.endFrame;
    }
    flushWord();

    if (tokens.isEmpty) {
      return AsrOutput(
        tokens: const [],
        engineVersion: engineVersion,
        modelVersion: modelVersion,
        audioDurationMs: audioDurationMs,
        failure: RecognitionFailureKind.noSpeech,
      );
    }

    return AsrOutput(
      tokens: tokens,
      engineVersion: engineVersion,
      modelVersion: modelVersion,
      audioDurationMs: audioDurationMs,
    );
  }

  double _expLogProb(double logProb) {
    try {
      return math.exp(logProb).clamp(0.0, 1.0).toDouble();
    } catch (_) {
      return 0.0;
    }
  }
}

class _Piece {
  _Piece(this.id, this.startFrame, this.endFrame, this.maxLogProb);

  final int id;
  int startFrame;
  int endFrame;
  final double maxLogProb;
}

/// Parses the model's `vocab.json` (id -> piece) into a decoder map.
Map<int, String> parseVocab(String jsonText) {
  final decoded = json.decode(jsonText);
  if (decoded is! Map<String, dynamic>) return const {};
  final result = <int, String>{};
  for (final entry in decoded.entries) {
    final id = int.tryParse(entry.key);
    final piece = entry.value;
    if (id != null && piece is String) result[id] = piece;
  }
  return result;
}