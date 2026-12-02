import 'dart:typed_data';

import 'package:back_to_prayer/features/hifz/models/asr_output.dart';
import 'package:back_to_prayer/features/hifz/services/asr/ctc_decoder.dart';
import 'package:back_to_prayer/features/hifz/services/asr/quran_asr_model_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a `[T, vocab]` log-prob buffer where each frame is a one-hot winner.
Float32List _oneHot(List<int> winners, int vocabSize) {
  final buf = Float32List(winners.length * vocabSize);
  for (var t = 0; t < winners.length; t++) {
    // Fill with a very low log-prob, then set the winner to 0 (log 1.0).
    buf.fillRange(t * vocabSize, (t + 1) * vocabSize, -10.0);
    buf[t * vocabSize + winners[t]] = 0.0;
  }
  return buf;
}

void main() {
  const decoder = CtcDecoder();
  const blank = QuranAsrModelSpec.blankId;
  const vocabSize = QuranAsrModelSpec.vocabSize;

  // A tiny vocab: id 0 -> "▁قل", id 1 -> "هو", id 2 -> "الله".
  final vocab = <int, String>{0: '▁قل', 1: 'هو', 2: 'الله'};

  test('decodes a simple greedy sequence into words', () {
    // frames: blank, 0(قل), 0(repeat collapsed), blank, 1(هو)
    final logProbs = _oneHot([blank, 0, 0, blank, 1], vocabSize);
    final out = decoder.decode(
      logProbs: logProbs,
      timeSteps: 5,
      vocabSize: vocabSize,
      vocab: vocab,
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 5000,
      frameStrideMs: 80,
    );
    expect(out.succeeded, isTrue);
    // "هو" is a single piece without a word-boundary marker, so it joins the
    // current word; the sequence yields one word "قلهو".
    expect(out.tokens.length, 1);
    expect(out.tokens[0].text, 'قلهو');
    // Confidence is derived from exp(0.0) = 1.0 (one-hot winner).
    expect(out.tokens[0].confidence, closeTo(1.0, 0.001));
  });

  test('a word-boundary piece starts a new word', () {
    // frames: 0(▁قل), blank, 1(▁هو) — the ▁ boundary starts a new word.
    final logProbs = _oneHot([0, blank, 1], vocabSize);
    final out = decoder.decode(
      logProbs: logProbs,
      timeSteps: 3,
      vocabSize: vocabSize,
      vocab: {0: '▁قل', 1: '▁هو'},
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 3000,
      frameStrideMs: 80,
    );
    expect(out.tokens.length, 2);
    expect(out.tokens[0].text, 'قل');
    expect(out.tokens[1].text, 'هو');
  });

  test('frame-derived timing is reported when stride is set', () {
    final logProbs = _oneHot([blank, 0, blank, 1], vocabSize);
    final out = decoder.decode(
      logProbs: logProbs,
      timeSteps: 4,
      vocabSize: vocabSize,
      vocab: {0: '▁قل', 1: '▁هو'},
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 4000,
      frameStrideMs: 80,
    );
    // "قل" at frame 1 -> start 80ms, end 160ms.
    expect(out.tokens[0].startMs, 80);
    expect(out.tokens[0].endMs, 160);
    // "هو" at frame 3 -> start 240ms.
    expect(out.tokens[1].startMs, 240);
  });

  test('timing is null when stride is zero (never fabricated)', () {
    final logProbs = _oneHot([blank, 0, blank, 1], vocabSize);
    final out = decoder.decode(
      logProbs: logProbs,
      timeSteps: 4,
      vocabSize: vocabSize,
      vocab: {0: '▁قل', 1: '▁هو'},
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 4000,
      frameStrideMs: 0,
    );
    expect(out.tokens[0].startMs, isNull);
    expect(out.tokens[0].endMs, isNull);
  });

  test('all-blank audio is no-speech', () {
    final logProbs = _oneHot([blank, blank, blank], vocabSize);
    final out = decoder.decode(
      logProbs: logProbs,
      timeSteps: 3,
      vocabSize: vocabSize,
      vocab: vocab,
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 3000,
    );
    expect(out.tokens, isEmpty);
    expect(out.failure, RecognitionFailureKind.noSpeech);
  });

  test('empty timeSteps is no-speech', () {
    final out = decoder.decode(
      logProbs: Float32List(0),
      timeSteps: 0,
      vocabSize: vocabSize,
      vocab: vocab,
      blankId: blank,
      engineVersion: 'test',
      modelVersion: 'test',
      audioDurationMs: 0,
    );
    expect(out.failure, RecognitionFailureKind.noSpeech);
  });

  test('parses a vocab.json map', () {
    final parsed = parseVocab('{"0":"▁قل","1":"هو","1024":"<blk>"}');
    expect(parsed[0], '▁قل');
    expect(parsed[1024], '<blk>');
  });
}