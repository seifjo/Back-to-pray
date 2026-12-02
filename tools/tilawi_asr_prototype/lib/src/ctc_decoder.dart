import 'dart:math' as math;
import 'dart:typed_data';

class DecodedToken {
  const DecodedToken({
    required this.id,
    required this.piece,
    required this.startFrame,
    required this.endFrame,
    required this.meanMargin,
  });

  final int id;
  final String piece;
  final int startFrame;
  final int endFrame;
  final double meanMargin;
}

class DecodedWord {
  const DecodedWord({
    required this.text,
    required this.tokenIndexes,
    required this.tokenIds,
    required this.startFrame,
    required this.endFrame,
    required this.meanMargin,
    required this.uncertain,
  });

  final String text;
  final List<int> tokenIndexes;
  final List<int> tokenIds;
  final int startFrame;
  final int endFrame;
  final double meanMargin;
  final bool uncertain;
}

class CtcDecodeResult {
  const CtcDecodeResult({
    required this.transcript,
    required this.tokens,
    required this.words,
    required this.meanFrameMargin,
  });

  final String transcript;
  final List<DecodedToken> tokens;
  final List<DecodedWord> words;
  final double meanFrameMargin;
}

class CtcDecoder {
  CtcDecoder(Map<String, dynamic> vocabJson, {int? blankId})
    : _vocab = {
        for (final entry in vocabJson.entries)
          int.parse(entry.key): entry.value.toString(),
      },
      _blankId = blankId ?? _maxId(vocabJson);

  final Map<int, String> _vocab;
  final int _blankId;

  static int _maxId(Map<String, dynamic> vocabJson) =>
      vocabJson.keys.map(int.parse).reduce(math.max);

  CtcDecodeResult decode(
    Float32List logProbs, {
    required int timeSteps,
    required int vocabSize,
  }) {
    if (timeSteps <= 0 || vocabSize <= 0) {
      throw ArgumentError('timeSteps and vocabSize must be positive');
    }
    if (logProbs.length < timeSteps * vocabSize) {
      throw ArgumentError('logProbs is shorter than its declared shape');
    }

    final tokens = <DecodedToken>[];
    final frameMargins = <double>[];
    int? previousId;

    for (var t = 0; t < timeSteps; t++) {
      final offset = t * vocabSize;
      var bestId = 0;
      var bestValue = logProbs[offset];
      var secondValue = double.negativeInfinity;
      for (var v = 1; v < vocabSize; v++) {
        final value = logProbs[offset + v];
        if (value > bestValue) {
          secondValue = bestValue;
          bestValue = value;
          bestId = v;
        } else if (value > secondValue) {
          secondValue = value;
        }
      }
      final margin = secondValue.isFinite ? bestValue - secondValue : 0.0;
      frameMargins.add(margin);

      if (bestId == _blankId) {
        previousId = bestId;
        continue;
      }

      if (bestId == previousId && tokens.isNotEmpty) {
        final previous = tokens.last;
        final combinedMargin =
            (previous.meanMargin *
                    (previous.endFrame - previous.startFrame + 1) +
                margin) /
            (previous.endFrame - previous.startFrame + 2);
        tokens[tokens.length - 1] = DecodedToken(
          id: previous.id,
          piece: previous.piece,
          startFrame: previous.startFrame,
          endFrame: t,
          meanMargin: combinedMargin,
        );
      } else {
        tokens.add(
          DecodedToken(
            id: bestId,
            piece: _vocab[bestId] ?? '⟨unk:$bestId⟩',
            startFrame: t,
            endFrame: t,
            meanMargin: margin,
          ),
        );
      }
      previousId = bestId;
    }

    final words = _groupWords(tokens);
    return CtcDecodeResult(
      transcript: words.map((word) => word.text).join(' '),
      tokens: List.unmodifiable(tokens),
      words: List.unmodifiable(words),
      meanFrameMargin: frameMargins.isEmpty
          ? 0
          : frameMargins.reduce((a, b) => a + b) / frameMargins.length,
    );
  }

  List<DecodedWord> _groupWords(List<DecodedToken> tokens) {
    final words = <DecodedWord>[];
    var buffer = StringBuffer();
    final tokenIndexes = <int>[];
    final tokenIds = <int>[];
    var startFrame = 0;
    var endFrame = 0;
    var marginTotal = 0.0;
    var uncertain = false;

    void finishWord() {
      if (tokenIndexes.isEmpty) return;
      words.add(
        DecodedWord(
          text: buffer.toString(),
          tokenIndexes: List.unmodifiable(tokenIndexes),
          tokenIds: List.unmodifiable(tokenIds),
          startFrame: startFrame,
          endFrame: endFrame,
          meanMargin: marginTotal / tokenIndexes.length,
          uncertain: uncertain,
        ),
      );
      buffer = StringBuffer();
      tokenIndexes.clear();
      tokenIds.clear();
      marginTotal = 0;
      uncertain = false;
    }

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final isWordStart = token.piece.startsWith('▁');
      if (isWordStart) finishWord();

      var piece = token.piece.replaceFirst(RegExp(r'^▁+'), '');
      if (piece == '<unk>' || piece == '<blank>') {
        piece = '⟨unk⟩';
        uncertain = true;
      }
      if (piece.isEmpty) continue;

      if (tokenIndexes.isEmpty) startFrame = token.startFrame;
      endFrame = token.endFrame;
      tokenIndexes.add(i);
      tokenIds.add(token.id);
      marginTotal += token.meanMargin;
      uncertain =
          uncertain || token.meanMargin <= 0 || piece.startsWith('⟨unk');
      buffer.write(piece);
    }
    finishWord();
    return words;
  }
}
