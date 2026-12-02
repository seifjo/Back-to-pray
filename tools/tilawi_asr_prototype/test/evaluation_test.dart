import 'package:flutter_test/flutter_test.dart';
import 'package:tilawi_asr_prototype/src/evaluation.dart';
import 'package:tilawi_asr_prototype/src/quran_text_comparator.dart';

void main() {
  test('exact recitation has zero word error rate', () {
    final result = evaluateTranscript(
      canonicalText: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      transcript: 'قل هو الله احد',
    );

    expect(result.wordErrorRate, 0);
    expect(result.expectedWordCount, 4);
    expect(result.recognizedWordCount, 4);
    expect(result.differences, isEmpty);
  });

  test('omission, substitution, and insertion are counted separately', () {
    final omission = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: 'قل هو الله',
    );
    expect(omission.wordErrorRate, closeTo(0.25, 0.0001));
    expect(omission.omissions, 1);

    final substitution = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: 'قل هو الله ااحد',
    );
    expect(substitution.wordErrorRate, closeTo(0.25, 0.0001));
    expect(substitution.substitutions, 1);

    final insertion = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: 'قل هو الله أحد زيد',
    );
    expect(insertion.wordErrorRate, closeTo(0.25, 0.0001));
    expect(insertion.insertions, 1);
  });

  test('uncertain words stay visible but are not review differences', () {
    final result = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: 'قل هو الله احدzz',
      uncertainWordIndexes: [3],
    );

    expect(result.uncertainWordIndexes, [3]);
    expect(result.differences, isEmpty);
    expect(result.nonUncertainDifferenceCount, 0);
    expect(result.rawEditDistance, 1);
    expect(result.wordErrorRate, closeTo(0.25, 0.0001));
  });

  test('empty transcript is inconclusive rather than a clean match', () {
    final result = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: '',
    );

    expect(result.hasNoTranscript, isTrue);
    expect(result.differences, isEmpty);
    expect(result.wordErrorRate, 1);
  });

  test('difference type counts use the shared comparator categories', () {
    final result = evaluateTranscript(
      canonicalText: 'قل هو الله أحد',
      transcript: 'قل هو الله أحد أحد',
    );

    expect(result.differences.single.type, WordDifferenceType.repeated);
    expect(result.repetitions, 1);
  });
}
