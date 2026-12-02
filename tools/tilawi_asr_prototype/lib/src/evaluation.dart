import 'quran_text_comparator.dart';
import 'quran_text_normalizer.dart';

class TranscriptEvaluation {
  const TranscriptEvaluation({
    required this.comparison,
    required this.expectedWordCount,
    required this.recognizedWordCount,
    required this.rawEditDistance,
    required this.wordErrorRate,
    required this.uncertainWordIndexes,
    required this.omissions,
    required this.substitutions,
    required this.insertions,
    required this.repetitions,
    required this.orderDifferences,
  });

  final QuranTextComparison comparison;
  final int expectedWordCount;
  final int recognizedWordCount;
  final int rawEditDistance;
  final double wordErrorRate;
  final List<int> uncertainWordIndexes;
  final int omissions;
  final int substitutions;
  final int insertions;
  final int repetitions;
  final int orderDifferences;

  int get nonUncertainDifferenceCount => comparison.differences.length;
  bool get hasNoTranscript => recognizedWordCount == 0;
  List<WordDifference> get differences => comparison.differences;
}

List<String> _normalizedWords(String text) {
  final normalized = normalizeQuranForComparison(text);
  return normalized.isEmpty ? const [] : normalized.split(' ');
}

int _levenshteinDistance(List<String> expected, List<String> recognized) {
  final previous = List<int>.generate(recognized.length + 1, (index) => index);
  for (var i = 1; i <= expected.length; i++) {
    final current = List<int>.filled(recognized.length + 1, 0);
    current[0] = i;
    for (var j = 1; j <= recognized.length; j++) {
      final substitution = expected[i - 1] == recognized[j - 1] ? 0 : 1;
      current[j] = [
        previous[j - 1] + substitution,
        previous[j] + 1,
        current[j - 1] + 1,
      ].reduce((a, b) => a < b ? a : b);
    }
    previous.setRange(0, previous.length, current);
  }
  return previous.last;
}

TranscriptEvaluation evaluateTranscript({
  required String canonicalText,
  required String transcript,
  List<int> uncertainWordIndexes = const [],
}) {
  final expected = _normalizedWords(canonicalText);
  final recognized = _normalizedWords(transcript);
  final distance = _levenshteinDistance(expected, recognized);
  final comparison = compareQuranText(
    canonicalText: canonicalText,
    transcript: transcript,
    uncertainTokenIndexes: uncertainWordIndexes,
  );

  int count(WordDifferenceType type) => comparison.differences
      .where((difference) => difference.type == type)
      .length;

  return TranscriptEvaluation(
    comparison: comparison,
    expectedWordCount: expected.length,
    recognizedWordCount: recognized.length,
    rawEditDistance: distance,
    wordErrorRate: expected.isEmpty
        ? (recognized.isEmpty ? 0 : 1)
        : distance / expected.length,
    uncertainWordIndexes: List.unmodifiable(uncertainWordIndexes),
    omissions: count(WordDifferenceType.omitted),
    substitutions: count(WordDifferenceType.substituted),
    insertions: count(WordDifferenceType.added),
    repetitions: count(WordDifferenceType.repeated),
    orderDifferences: count(WordDifferenceType.order),
  );
}
