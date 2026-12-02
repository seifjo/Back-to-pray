import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawi_asr_prototype/src/ctc_decoder.dart';
import 'package:tilawi_asr_prototype/src/quran_text_comparator.dart';

Float32List frames(List<int> ids, {int vocabSize = 1025}) {
  final output = Float32List(ids.length * vocabSize);
  for (var t = 0; t < ids.length; t++) {
    output[t * vocabSize + ids[t]] = 0;
    for (var v = 0; v < vocabSize; v++) {
      if (v != ids[t]) output[t * vocabSize + v] = -10;
    }
  }
  return output;
}

void main() {
  test('CTC decoder collapses repeats, drops blanks, and groups words', () {
    final decoder = CtcDecoder({
      '0': '<unk>',
      '1': '▁ق',
      '2': 'ل',
      '3': '▁ه',
      '4': 'و',
      '5': '▁ا',
      '6': 'ح',
      '7': 'د',
      '1024': '<blank>',
    });

    final result = decoder.decode(
      frames([1, 1, 2, 1024, 3, 4, 1024, 5, 6, 7]),
      timeSteps: 10,
      vocabSize: 1025,
    );

    expect(result.transcript, 'قل هو احد');
    expect(result.words.map((word) => word.text), ['قل', 'هو', 'احد']);
    expect(result.tokens.map((token) => token.id), [1, 2, 3, 4, 5, 6, 7]);
    expect(result.tokens.first.startFrame, 0);
    expect(result.tokens.first.endFrame, 1);
    expect(result.tokens.first.meanMargin, closeTo(10, 0.0001));
    expect(result.words.first.tokenIndexes, [0, 1]);
  });

  test('CTC decoder preserves unknown tokens as uncertain evidence', () {
    final decoder = CtcDecoder({'0': '<unk>', '1024': '<blank>'});
    final result = decoder.decode(
      frames([0, 0, 1024]),
      timeSteps: 3,
      vocabSize: 1025,
    );

    expect(result.transcript, '⟨unk⟩');
    expect(result.words.single.uncertain, isTrue);
  });

  test(
    'CTC decoder preserves missing vocabulary ids as uncertain evidence',
    () {
      final decoder = CtcDecoder({'0': '▁ق', '2': '<blank>'});
      final result = decoder.decode(
        frames([1], vocabSize: 3),
        timeSteps: 1,
        vocabSize: 3,
      );

      expect(result.transcript, '⟨unk:1⟩');
      expect(result.words.single.uncertain, isTrue);
    },
  );

  test('CTC decoder marks exact argmax ties as uncertain', () {
    final decoder = CtcDecoder({'0': '▁ق', '1': 'ل', '2': '<blank>'});
    final result = decoder.decode(
      Float32List.fromList([0, 0, -10]),
      timeSteps: 1,
      vocabSize: 3,
    );

    expect(result.transcript, 'ق');
    expect(result.words.single.uncertain, isTrue);
  });

  test('blank-only audio decodes to no words', () {
    final decoder = CtcDecoder({'1024': '<blank>'});
    final result = decoder.decode(
      frames([1024, 1024]),
      timeSteps: 2,
      vocabSize: 1025,
    );

    expect(result.transcript, isEmpty);
    expect(result.words, isEmpty);
  });

  test('comparison uses AlNoor normalization and preserves ta-marbuta', () {
    final exact = compareQuranText(
      canonicalText: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      transcript: 'قل هو الله احد',
    );
    expect(exact.differences, isEmpty);

    final taMarbuta = compareQuranText(
      canonicalText: 'مَرْيَة',
      transcript: 'مريه',
    );
    expect(taMarbuta.differences.single.type, WordDifferenceType.substituted);
  });

  test('uncertain recognized tokens are not emitted as mistakes', () {
    final result = compareQuranText(
      canonicalText: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      transcript: 'قل هو الله احدzz',
      uncertainTokenIndexes: [3],
    );

    expect(result.uncertainTokenIndexes, [3]);
    expect(result.differences, isEmpty);
  });
}
