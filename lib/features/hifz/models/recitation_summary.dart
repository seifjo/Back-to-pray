import 'recited_word.dart';

/// The conservative summary of one recognition attempt.
///
/// Accuracy is only reported when enough words were reliably evaluated. The
/// summary distinguishes word accuracy from Tajweed/pronunciation quality, which
/// this feature never evaluates.
class RecitationSummary {
  const RecitationSummary({
    required this.words,
    required this.totalExpected,
    required this.reliablyEvaluated,
    required this.correct,
    required this.confirmedMismatch,
    required this.possibleMistake,
    required this.missing,
    required this.uncertain,
    required this.notEvaluated,
    required this.extraWords,
    required this.repeatedWords,
    this.inferenceMs,
    this.engineVersion,
    this.modelVersion,
  });

  final List<RecitedWord> words;
  final int totalExpected;
  final int reliablyEvaluated;
  final int correct;
  final int confirmedMismatch;
  final int possibleMistake;
  final int missing;
  final int uncertain;
  final int notEvaluated;
  final int extraWords;
  final int repeatedWords;
  final int? inferenceMs;
  final String? engineVersion;
  final String? modelVersion;

  /// Fraction of expected words that were reliably evaluated, in [0, 1].
  double get evaluatedFraction =>
      totalExpected <= 0 ? 0 : reliablyEvaluated / totalExpected;

  /// True when enough of the passage was reliably evaluated to report an
  /// accuracy figure. Conservative: requires at least 80% coverage.
  bool get canReportAccuracy => totalExpected > 0 && evaluatedFraction >= 0.8;

  /// Evaluated word accuracy in [0, 1], only meaningful when [canReportAccuracy].
  double? get evaluatedAccuracy {
    if (!canReportAccuracy || reliablyEvaluated <= 0) return null;
    return correct / reliablyEvaluated;
  }

  /// Total confirmed mistakes (confirmed mismatches + missing). Possible
  /// mistakes are tracked separately and never counted as confirmed.
  int get confirmedMistakes => confirmedMismatch + missing;

  /// Builds a summary from aligned words and extra-word/repeat counts.
  factory RecitationSummary.fromWords({
    required List<RecitedWord> words,
    required int extraWords,
    required int repeatedWords,
    int? inferenceMs,
    String? engineVersion,
    String? modelVersion,
  }) {
    var correct = 0;
    var confirmedMismatch = 0;
    var possibleMistake = 0;
    var missing = 0;
    var uncertain = 0;
    var notEvaluated = 0;
    for (final word in words) {
      switch (word.status) {
        case RecitedWordStatus.correct:
          correct++;
        case RecitedWordStatus.confirmedMismatch:
          confirmedMismatch++;
        case RecitedWordStatus.possibleMistake:
          possibleMistake++;
        case RecitedWordStatus.missing:
          missing++;
        case RecitedWordStatus.uncertain:
          uncertain++;
        case RecitedWordStatus.notEvaluated:
          notEvaluated++;
      }
    }
    final reliablyEvaluated = correct + confirmedMismatch + missing;
    return RecitationSummary(
      words: words,
      totalExpected: words.length,
      reliablyEvaluated: reliablyEvaluated,
      correct: correct,
      confirmedMismatch: confirmedMismatch,
      possibleMistake: possibleMistake,
      missing: missing,
      uncertain: uncertain,
      notEvaluated: notEvaluated,
      extraWords: extraWords,
      repeatedWords: repeatedWords,
      inferenceMs: inferenceMs,
      engineVersion: engineVersion,
      modelVersion: modelVersion,
    );
  }

  Map<String, dynamic> toJson() => {
    'totalExpected': totalExpected,
    'reliablyEvaluated': reliablyEvaluated,
    'correct': correct,
    'confirmedMismatch': confirmedMismatch,
    'possibleMistake': possibleMistake,
    'missing': missing,
    'uncertain': uncertain,
    'notEvaluated': notEvaluated,
    'extraWords': extraWords,
    'repeatedWords': repeatedWords,
    'inferenceMs': inferenceMs,
    'engineVersion': engineVersion,
    'modelVersion': modelVersion,
  };
}