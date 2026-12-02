import 'package:back_to_prayer/features/hifz/domain/quran_text_normalizer.dart';

/// A reviewable possible word-level difference, never a correctness verdict.
enum WordDifferenceType { omitted, added, substituted, repeated, order }

/// One aligned difference with indexes and display words from the input text.
class WordDifference {
  const WordDifference({
    required this.type,
    this.expectedIndex,
    this.recognizedIndex,
    this.expectedWord,
    this.recognizedWord,
  });

  final int? expectedIndex;
  final int? recognizedIndex;
  final WordDifferenceType type;
  final String? expectedWord;
  final String? recognizedWord;
}

/// The immutable result of comparing canonical text with a supplied transcript.
class QuranTextComparison {
  QuranTextComparison({
    required this.originalText,
    required this.transcript,
    required List<WordDifference> differences,
    required List<int> uncertainTokenIndexes,
  }) : differences = List<WordDifference>.unmodifiable(differences),
       uncertainTokenIndexes = List<int>.unmodifiable(uncertainTokenIndexes);

  final String originalText;
  final String transcript;
  final List<WordDifference> differences;
  final List<int> uncertainTokenIndexes;

  bool get hasPossibleDifferences => differences.isNotEmpty;
}

class _Token {
  const _Token(this.normalized, this.display);

  final String normalized;
  final String display;
}

enum _OperationType { match, substitute, omitted, added }

class _Operation {
  const _Operation(this.type, this.expectedIndex, this.recognizedIndex);

  final _OperationType type;
  final int? expectedIndex;
  final int? recognizedIndex;
}

// Punctuation and formatting controls delimit display tokens in the same way
// as the normalizer. Keeping the display token lets differences show the
// original vocalized word even though alignment uses normalized text.
final RegExp _displayTokenPattern = RegExp(
  r"""[^\s.,!?;:،؛؟…\-—–_()\[\]{}"'«»﴿﴾\u061C\u200B-\u200F\u202A-\u202E\u2066-\u2069]+""",
);

List<_Token> _tokenizeWithDisplayText(String input) {
  final tokens = <_Token>[];
  for (final match in _displayTokenPattern.allMatches(input)) {
    final display = match.group(0)!;
    final normalized = normalizeQuranForComparison(display);
    if (normalized.isEmpty) continue;
    tokens.add(_Token(normalized, display));
  }
  return tokens;
}

List<List<int>> _buildDistanceTable(
  List<_Token> expected,
  List<_Token> recognized,
) {
  final distances = List<List<int>>.generate(
    expected.length + 1,
    (index) => List<int>.filled(recognized.length + 1, 0),
    growable: false,
  );

  for (var i = 0; i <= expected.length; i++) {
    distances[i][0] = i;
  }
  for (var j = 0; j <= recognized.length; j++) {
    distances[0][j] = j;
  }

  for (var i = 1; i <= expected.length; i++) {
    for (var j = 1; j <= recognized.length; j++) {
      final substitutionCost =
          expected[i - 1].normalized == recognized[j - 1].normalized ? 0 : 1;
      distances[i][j] = [
        distances[i - 1][j - 1] + substitutionCost,
        distances[i - 1][j] + 1,
        distances[i][j - 1] + 1,
      ].reduce((left, right) => left < right ? left : right);
    }
  }
  return distances;
}

List<_Operation> _align(List<_Token> expected, List<_Token> recognized) {
  final distances = _buildDistanceTable(expected, recognized);
  final reversed = <_Operation>[];
  var i = expected.length;
  var j = recognized.length;

  while (i > 0 || j > 0) {
    if (i > 0 &&
        j > 0 &&
        expected[i - 1].normalized == recognized[j - 1].normalized &&
        distances[i][j] == distances[i - 1][j - 1] &&
        distances[i][j] != distances[i][j - 1] + 1) {
      reversed.add(_Operation(_OperationType.match, i - 1, j - 1));
      i--;
      j--;
    } else if (i > 0 &&
        j > 0 &&
        distances[i][j] == distances[i - 1][j - 1] + 1) {
      // Prefer a substitution over equally costly gaps so adjacent reversals
      // remain visible to the order-classification pass.
      reversed.add(_Operation(_OperationType.substitute, i - 1, j - 1));
      i--;
      j--;
    } else if (i > 0 && distances[i][j] == distances[i - 1][j] + 1) {
      reversed.add(_Operation(_OperationType.omitted, i - 1, null));
      i--;
    } else {
      reversed.add(_Operation(_OperationType.added, null, j - 1));
      j--;
    }
  }

  return reversed.reversed.toList(growable: false);
}

bool _isAdjacentReversal(
  List<_Token> expected,
  List<_Token> recognized,
  _Operation first,
  _Operation second,
) {
  final firstExpected = first.expectedIndex;
  final firstRecognized = first.recognizedIndex;
  final secondExpected = second.expectedIndex;
  final secondRecognized = second.recognizedIndex;
  if (firstExpected == null ||
      firstRecognized == null ||
      secondExpected == null ||
      secondRecognized == null) {
    return false;
  }
  return secondExpected == firstExpected + 1 &&
      secondRecognized == firstRecognized + 1 &&
      expected[firstExpected].normalized ==
          recognized[secondRecognized].normalized &&
      expected[secondExpected].normalized ==
          recognized[firstRecognized].normalized;
}

bool _appearsWithinThreeExpectedTokens(
  List<_Token> expected,
  int expectedIndex,
  String normalizedRecognized,
) {
  final start = expectedIndex - 3 < 0 ? 0 : expectedIndex - 3;
  final end = expectedIndex + 3 >= expected.length
      ? expected.length - 1
      : expectedIndex + 3;
  for (var index = start; index <= end; index++) {
    if (index != expectedIndex &&
        expected[index].normalized == normalizedRecognized) {
      return true;
    }
  }
  return false;
}

bool _isMatchingGapPair(
  List<_Token> expected,
  List<_Token> recognized,
  _Operation gap,
  _Operation candidate,
) {
  final expectedIndex = gap.expectedIndex ?? candidate.expectedIndex;
  final recognizedIndex = gap.recognizedIndex ?? candidate.recognizedIndex;
  if (expectedIndex == null || recognizedIndex == null) return false;
  return (expectedIndex - recognizedIndex).abs() <= 3 &&
      expected[expectedIndex].normalized ==
          recognized[recognizedIndex].normalized;
}

WordDifference _difference({
  required WordDifferenceType type,
  required List<_Token> expected,
  required List<_Token> recognized,
  int? expectedIndex,
  int? recognizedIndex,
}) => WordDifference(
  type: type,
  expectedIndex: expectedIndex,
  recognizedIndex: recognizedIndex,
  expectedWord: expectedIndex == null ? null : expected[expectedIndex].display,
  recognizedWord: recognizedIndex == null
      ? null
      : recognized[recognizedIndex].display,
);

List<WordDifference> _classifyDifferences(
  List<_Token> expected,
  List<_Token> recognized,
  Set<int> uncertainIndexes,
) {
  final operations = _align(expected, recognized);
  final differences = <WordDifference>[];

  for (var index = 0; index < operations.length; index++) {
    final operation = operations[index];
    final expectedIndex = operation.expectedIndex;
    final recognizedIndex = operation.recognizedIndex;
    final uncertain =
        recognizedIndex != null && uncertainIndexes.contains(recognizedIndex);

    switch (operation.type) {
      case _OperationType.match:
        continue;
      case _OperationType.omitted:
        final next = index + 1 < operations.length
            ? operations[index + 1]
            : null;
        if (next != null &&
            next.type == _OperationType.added &&
            _isMatchingGapPair(expected, recognized, operation, next)) {
          final nextUncertain = uncertainIndexes.contains(
            next.recognizedIndex!,
          );
          if (!uncertain && !nextUncertain) {
            differences.add(
              _difference(
                type: WordDifferenceType.order,
                expected: expected,
                recognized: recognized,
                expectedIndex: operation.expectedIndex,
                recognizedIndex: next.recognizedIndex,
              ),
            );
          }
          index++;
          continue;
        }
        differences.add(
          _difference(
            type: WordDifferenceType.omitted,
            expected: expected,
            recognized: recognized,
            expectedIndex: operation.expectedIndex,
          ),
        );
      case _OperationType.added:
        final previous = index > 0 ? operations[index - 1] : null;
        final duplicatesPreviousMatch =
            previous != null &&
            previous.type == _OperationType.match &&
            previous.expectedIndex != null &&
            expected[previous.expectedIndex!].normalized ==
                recognized[recognizedIndex!].normalized;
        if (duplicatesPreviousMatch) {
          if (!uncertain) {
            differences.add(
              _difference(
                type: WordDifferenceType.repeated,
                expected: expected,
                recognized: recognized,
                expectedIndex: previous.expectedIndex,
                recognizedIndex: recognizedIndex,
              ),
            );
          }
          continue;
        }
        if (!uncertain) {
          differences.add(
            _difference(
              type: WordDifferenceType.added,
              expected: expected,
              recognized: recognized,
              recognizedIndex: recognizedIndex,
            ),
          );
        }
      case _OperationType.substitute:
        final next = index + 1 < operations.length
            ? operations[index + 1]
            : null;
        if (next != null &&
            next.type == _OperationType.substitute &&
            _isAdjacentReversal(expected, recognized, operation, next)) {
          final nextUncertain = uncertainIndexes.contains(
            next.recognizedIndex!,
          );
          if (!uncertain && !nextUncertain) {
            differences.add(
              _difference(
                type: WordDifferenceType.order,
                expected: expected,
                recognized: recognized,
                expectedIndex: operation.expectedIndex,
                recognizedIndex: operation.recognizedIndex,
              ),
            );
          }
          index++;
          continue;
        }
        if (uncertain) continue;
        final nearbyExpectedToken = _appearsWithinThreeExpectedTokens(
          expected,
          expectedIndex!,
          recognized[recognizedIndex!].normalized,
        );
        differences.add(
          _difference(
            type: nearbyExpectedToken
                ? WordDifferenceType.order
                : WordDifferenceType.substituted,
            expected: expected,
            recognized: recognized,
            expectedIndex: expectedIndex,
            recognizedIndex: recognizedIndex,
          ),
        );
    }
  }

  return differences;
}

List<int> _validUncertainIndexes(
  List<int> uncertainTokenIndexes,
  int recognizedTokenCount,
) {
  final seen = <int>{};
  final valid = <int>[];
  for (final index in uncertainTokenIndexes) {
    if (index >= 0 && index < recognizedTokenCount && seen.add(index)) {
      valid.add(index);
    }
  }
  return valid;
}

/// Compares canonical Quran text with a real or fixture-supplied transcript.
///
/// Blank input is treated conservatively as unavailable comparison evidence.
/// Uncertain recognized tokens are copied separately and never emitted as
/// mistakes. Every returned difference is only a possibility for human review.
QuranTextComparison compareQuranText({
  required String canonicalText,
  required String transcript,
  List<int> uncertainTokenIndexes = const [],
}) {
  final expected = _tokenizeWithDisplayText(canonicalText);
  final recognized = _tokenizeWithDisplayText(transcript);
  final validUncertainIndexes = _validUncertainIndexes(
    uncertainTokenIndexes,
    recognized.length,
  );

  final differences = expected.isEmpty || recognized.isEmpty
      ? <WordDifference>[]
      : _classifyDifferences(
          expected,
          recognized,
          validUncertainIndexes.toSet(),
        );

  return QuranTextComparison(
    originalText: canonicalText,
    transcript: transcript,
    differences: differences,
    uncertainTokenIndexes: validUncertainIndexes,
  );
}
