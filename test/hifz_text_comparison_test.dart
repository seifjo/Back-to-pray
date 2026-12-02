import 'package:back_to_prayer/features/hifz/domain/quran_text_comparator.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const canonical = 'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ';

  test(
    'normalization removes diacritics, pause marks, tatweel, and punctuation',
    () {
      expect(
        normalizeQuranForComparison('  قُلْ هُوَ،\n اللَّهُ ﴿أَحَدٌ﴿ ــ  '),
        'قل هو الله احد',
      );
      expect(normalizeQuranForComparison('مَوْلَىٰ'), 'مولى');
    },
  );

  test(
    'documented hamza variants normalize without losing standalone hamza or ta-marbuta',
    () {
      expect(normalizeQuranForComparison('ء أ إ آ ٱ ؤ ئ ة'), 'ء ا ا ا ا و ي ة');
      expect(normalizeQuranForComparison('مؤمن'), 'مومن');
      expect(normalizeQuranForComparison('مدرسة'), 'مدرسة');
    },
  );

  test('tokenization uses collapsed whitespace and handles blank input', () {
    expect(tokenizeNormalizedQuran('  قل   هو\n الله '), ['قل', 'هو', 'الله']);
    expect(tokenizeNormalizedQuran(''), isEmpty);
    expect(tokenizeNormalizedQuran(' \n\t '), isEmpty);
  });

  test('exact normalized match preserves the original display strings', () {
    const transcript = 'قل هو الله أحد الله الصمد';
    final result = compareQuranText(
      canonicalText: canonical,
      transcript: transcript,
    );

    expect(result.hasPossibleDifferences, isFalse);
    expect(result.differences, isEmpty);
    expect(result.originalText, canonical);
    expect(result.transcript, transcript);
    expect(result.uncertainTokenIndexes, isEmpty);
  });

  test('detects an omitted word with its original index and display word', () {
    final result = compareQuranText(
      canonicalText: 'قُلْ هُوَ اللَّهُ',
      transcript: 'قل الله',
    );

    final difference = result.differences.single;
    expect(difference.type, WordDifferenceType.omitted);
    expect(difference.expectedIndex, 1);
    expect(difference.recognizedIndex, isNull);
    expect(difference.expectedWord, 'هُوَ');
    expect(difference.recognizedWord, isNull);
  });

  test('detects an added word with its recognized index', () {
    final result = compareQuranText(
      canonicalText: 'قل هو',
      transcript: 'قل هو الآن',
    );

    final difference = result.differences.single;
    expect(difference.type, WordDifferenceType.added);
    expect(difference.expectedIndex, isNull);
    expect(difference.recognizedIndex, 2);
    expect(difference.expectedWord, isNull);
    expect(difference.recognizedWord, 'الآن');
  });

  test('detects a substituted word', () {
    final result = compareQuranText(
      canonicalText: canonical,
      transcript: canonical.replaceFirst('أَحَدٌ', 'وَاحِدٌ'),
    );

    final difference = result.differences.single;
    expect(difference.type, WordDifferenceType.substituted);
    expect(difference.expectedIndex, 3);
    expect(difference.recognizedIndex, 3);
    expect(difference.expectedWord, 'أَحَدٌ');
    expect(difference.recognizedWord, 'وَاحِدٌ');
  });

  test(
    'detects a recognized duplicate as repeated rather than merely added',
    () {
      final result = compareQuranText(
        canonicalText: 'الله أكبر',
        transcript: 'الله الله أكبر',
      );

      final difference = result.differences.single;
      expect(difference.type, WordDifferenceType.repeated);
      expect(difference.expectedIndex, 0);
      expect(difference.recognizedIndex, 1);
      expect(difference.expectedWord, 'الله');
      expect(difference.recognizedWord, 'الله');
    },
  );

  test('marks an adjacent reversal as one possible order difference', () {
    final result = compareQuranText(
      canonicalText: 'الله أكبر',
      transcript: 'أكبر الله',
    );

    final difference = result.differences.single;
    expect(difference.type, WordDifferenceType.order);
    expect(difference.expectedIndex, 0);
    expect(difference.recognizedIndex, 0);
    expect(difference.expectedWord, 'الله');
    expect(difference.recognizedWord, 'أكبر');
  });

  test(
    'classifies a substitution from a nearby expected token as possible order',
    () {
      final result = compareQuranText(
        canonicalText: 'ألف باء جيم',
        transcript: 'ألف جيم جيم',
      );

      final difference = result.differences.single;
      expect(difference.type, WordDifferenceType.order);
      expect(difference.expectedIndex, 1);
      expect(difference.recognizedIndex, 1);
    },
  );

  test('uncertain tokens remain separate and do not become mistakes', () {
    final result = compareQuranText(
      canonicalText: 'قل هو',
      transcript: 'قل ذلك',
      uncertainTokenIndexes: [1],
    );

    expect(result.uncertainTokenIndexes, [1]);
    expect(result.differences, isEmpty);
    expect(result.hasPossibleDifferences, isFalse);
  });

  test('invalid uncertainty indexes are ignored conservatively', () {
    final result = compareQuranText(
      canonicalText: 'قل هو',
      transcript: 'قل ذلك',
      uncertainTokenIndexes: [-1, 1, 99, 1],
    );

    expect(result.uncertainTokenIndexes, [1]);
    expect(result.differences, isEmpty);
  });

  test('blank or punctuation-only input never proves a recitation mistake', () {
    for (final entry in <(String, String)>[
      ('', 'قل هو'),
      ('قل هو', ''),
      ('قل هو', ' \n\t '),
      ('قل هو', '، ... !؟'),
      ('؟', 'قل هو'),
    ]) {
      final result = compareQuranText(
        canonicalText: entry.$1,
        transcript: entry.$2,
      );
      expect(result.differences, isEmpty, reason: '${entry.$1} / ${entry.$2}');
      expect(result.hasPossibleDifferences, isFalse);
    }
  });

  test('meaningful orthographic differences are not normalized away', () {
    final taMarbuta = compareQuranText(
      canonicalText: 'مدرسة',
      transcript: 'مدره',
    );
    expect(taMarbuta.differences.single.type, WordDifferenceType.substituted);

    final standaloneHamza = compareQuranText(
      canonicalText: 'قل ء',
      transcript: 'قل',
    );
    expect(standaloneHamza.differences.single.type, WordDifferenceType.omitted);
    expect(standaloneHamza.differences.single.expectedWord, 'ء');
  });

  test('comparison result lists cannot be mutated by callers', () {
    final result = compareQuranText(
      canonicalText: 'قل هو',
      transcript: 'قل',
      uncertainTokenIndexes: [0],
    );

    expect(
      () => result.differences.add(
        const WordDifference(
          recognizedIndex: 1,
          type: WordDifferenceType.added,
          recognizedWord: 'هو',
        ),
      ),
      throwsUnsupportedError,
    );
    expect(() => result.uncertainTokenIndexes.add(1), throwsUnsupportedError);
  });
}
