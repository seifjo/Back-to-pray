import '../domain/quran_text_normalizer.dart';
import '../models/asr_output.dart';
import '../models/recited_word.dart';

/// One canonical word with its normalized comparison form and display text.
class _ExpectedToken {
  const _ExpectedToken(this.display, this.normalized);

  final String display;
  final String normalized;
}

enum _Op { match, substitute, omitted, added }

class _Edit {
  const _Edit(this.op, this.expectedIndex, this.recognizedIndex);

  final _Op op;
  final int? expectedIndex;
  final int? recognizedIndex;
}

final RegExp _displayTokenPattern = RegExp(
  r"""[^\s.,!?;:،؛؟…\-—–_()\[\]{}"'«»﴿﴾\u061C\u200B-\u200F\u202A-\u202E\u2066-\u2069]+""",
);

List<_ExpectedToken> _tokenize(String input) {
  final tokens = <_ExpectedToken>[];
  for (final match in _displayTokenPattern.allMatches(input)) {
    final display = match.group(0)!;
    final normalized = normalizeQuranForComparison(display);
    if (normalized.isEmpty) continue;
    tokens.add(_ExpectedToken(display, normalized));
  }
  return tokens;
}

/// Conservative word-level alignment between canonical text and real ASR output.
///
/// This engine turns the real [AsrOutput] tokens plus the canonical passage into
/// a per-canonical-word verdict. It is deliberately conservative:
///
/// - Low-confidence recognized tokens never become confirmed mistakes.
/// - Silence / no-speech / failed recognition yields [RecitedWordStatus.notEvaluated]
///   for every word (never a mistake).
/// - Uncertain alignment yields [RecitedWordStatus.uncertain].
/// - Only strong acoustic evidence yields correct / confirmedMismatch / missing.
///
/// It never fabricates transcripts or timing.
class WordAlignmentEngine {
  const WordAlignmentEngine({
    this.confirmedConfidence = 0.60,
    this.possibleConfidence = 0.35,
  });

  /// Minimum uncalibrated acoustic confidence to confirm a correct word or a
  /// confirmed mismatch. Conservative by default; tuned against real data.
  final double confirmedConfidence;

  /// Minimum confidence for a recognized token to be considered at all below
  /// the confirmed threshold (possible mistake band).
  final double possibleConfidence;

  /// Aligns [output] against [canonicalText] (the verbatim Uthmani passage).
  ///
  /// Returns one [RecitedWord] per canonical word, in canonical order.
  List<RecitedWord> align({
    required String canonicalText,
    required AsrOutput output,
  }) {
    final expected = _tokenize(canonicalText);
    if (expected.isEmpty) return const <RecitedWord>[];

    // No usable recognition: every word is not evaluated, never a mistake.
    if (!output.succeeded) {
      return <RecitedWord>[
        for (var i = 0; i < expected.length; i++)
          RecitedWord(
            index: i,
            canonicalWord: expected[i].display,
            status: RecitedWordStatus.notEvaluated,
          ),
      ];
    }

    // If any recognized token carries no Arabic word content after
    // normalization, the transcript is not trustworthy word evidence. Treat the
    // whole attempt as not evaluated rather than risk a false omission/mismatch.
    final hasEmptyToken = output.tokens.any(
      (token) => normalizeQuranForComparison(token.text).isEmpty,
    );
    if (hasEmptyToken) {
      return <RecitedWord>[
        for (var i = 0; i < expected.length; i++)
          RecitedWord(
            index: i,
            canonicalWord: expected[i].display,
            status: RecitedWordStatus.notEvaluated,
          ),
      ];
    }

    final recognized = <_ExpectedToken>[
      for (final token in output.tokens)
        _ExpectedToken(
          token.text,
          normalizeQuranForComparison(token.text),
        ),
    ];

    // Recognized nothing usable after normalization: not evaluated.
    if (recognized.isEmpty) {
      return <RecitedWord>[
        for (var i = 0; i < expected.length; i++)
          RecitedWord(
            index: i,
            canonicalWord: expected[i].display,
            status: RecitedWordStatus.notEvaluated,
          ),
      ];
    }

    final ops = _editScript(expected, recognized);
    return _classify(expected, recognized, ops, output.tokens);
  }

  List<_Edit> _editScript(List<_ExpectedToken> a, List<_ExpectedToken> b) {
    final n = a.length;
    final m = b.length;
    final dp = List<List<int>>.generate(
      n + 1,
      (_) => List<int>.filled(m + 1, 0),
      growable: false,
    );
    for (var i = 0; i <= n; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= m; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final cost = a[i - 1].normalized == b[j - 1].normalized ? 0 : 1;
        var best = dp[i - 1][j - 1] + cost;
        final delete = dp[i - 1][j] + 1;
        final insert = dp[i][j - 1] + 1;
        if (delete < best) best = delete;
        if (insert < best) best = insert;
        dp[i][j] = best;
      }
    }
    final reversed = <_Edit>[];
    var i = n;
    var j = m;
    while (i > 0 || j > 0) {
      if (i > 0 &&
          j > 0 &&
          a[i - 1].normalized == b[j - 1].normalized &&
          dp[i][j] == dp[i - 1][j - 1]) {
        reversed.add(_Edit(_Op.match, i - 1, j - 1));
        i--;
        j--;
      } else if (i > 0 && j > 0 && dp[i][j] == dp[i - 1][j - 1] + 1) {
        reversed.add(_Edit(_Op.substitute, i - 1, j - 1));
        i--;
        j--;
      } else if (i > 0 && dp[i][j] == dp[i - 1][j] + 1) {
        reversed.add(_Edit(_Op.omitted, i - 1, null));
        i--;
      } else {
        reversed.add(_Edit(_Op.added, null, j - 1));
        j--;
      }
    }
    return reversed.reversed.toList(growable: false);
  }

  List<RecitedWord> _classify(
    List<_ExpectedToken> expected,
    List<_ExpectedToken> recognized,
    List<_Edit> ops,
    List<RecognizedToken> rawTokens,
  ) {
    // Map a recognized-token index to its raw acoustic confidence and timing.
    // The recognized list skips blank/empty tokens, so rebuild the same filter
    // to keep indices aligned with the edit script.
    final rawKept = <RecognizedToken>[];
    for (final token in rawTokens) {
      if (token.text.trim().isEmpty) continue;
      if (normalizeQuranForComparison(token.text).isEmpty) continue;
      rawKept.add(token);
    }
    final confidences = <double>[for (final token in rawKept) token.confidence];

    final verdict = <RecitedWordStatus>[
      for (var i = 0; i < expected.length; i++)
        RecitedWordStatus.notEvaluated,
    ];
    final recognizedFor = <String?>[for (var i = 0; i < expected.length; i++) null];
    final startMsFor = <int?>[for (var i = 0; i < expected.length; i++) null];
    final endMsFor = <int?>[for (var i = 0; i < expected.length; i++) null];

    double confidenceAt(int? recognizedIndex) {
      if (recognizedIndex == null ||
          recognizedIndex < 0 ||
          recognizedIndex >= confidences.length) {
        return 0.0;
      }
      return confidences[recognizedIndex];
    }

    for (final edit in ops) {
      final recognizedIndex = edit.recognizedIndex;
      switch (edit.op) {
        case _Op.match:
          final ei = edit.expectedIndex!;
          final confidence = confidenceAt(recognizedIndex);
          verdict[ei] = confidence >= confirmedConfidence
              ? RecitedWordStatus.correct
              : RecitedWordStatus.uncertain;
          if (recognizedIndex != null) {
            recognizedFor[ei] = recognized[recognizedIndex].display;
            if (recognizedIndex < rawKept.length) {
              startMsFor[ei] = rawKept[recognizedIndex].startMs;
              endMsFor[ei] = rawKept[recognizedIndex].endMs;
            }
          }
        case _Op.substitute:
          final ei = edit.expectedIndex!;
          final confidence = confidenceAt(recognizedIndex);
          if (recognizedIndex != null) {
            recognizedFor[ei] = recognized[recognizedIndex].display;
          }
          if (confidence >= confirmedConfidence) {
            verdict[ei] = RecitedWordStatus.confirmedMismatch;
          } else if (confidence >= possibleConfidence) {
            verdict[ei] = RecitedWordStatus.possibleMistake;
          } else {
            verdict[ei] = RecitedWordStatus.uncertain;
          }
        case _Op.omitted:
          // A skipped canonical word is only reported as missing when the
          // surrounding recognized words are confident enough that the gap is
          // real audio, not a recognition dropout.
          final ei = edit.expectedIndex!;
          verdict[ei] = _gapIsReliable(ops, edit, confidences, expected.length)
              ? RecitedWordStatus.missing
              : RecitedWordStatus.uncertain;
        case _Op.added:
          // Extra recognized words do not map to a canonical position; they are
          // surfaced separately by the summary, not as a per-word verdict.
          break;
      }
    }

    return <RecitedWord>[
      for (var i = 0; i < expected.length; i++)
        RecitedWord(
          index: i,
          canonicalWord: expected[i].display,
          status: verdict[i],
          recognizedWord: recognizedFor[i],
          startMs: startMsFor[i],
          endMs: endMsFor[i],
        ),
    ];
  }

  bool _gapIsReliable(
    List<_Edit> ops,
    _Edit gap,
    List<double> confidences,
    int expectedCount,
  ) {
    // A skipped word is only reported as a confirmed omission when recognition
    // is dense enough across the passage that the gap is real audio, not a
    // recognition dropout. If most of the passage was not recognized, stay
    // uncertain rather than accusing the reciter of skipping a word.
    final recognizedCount = confidences.length;
    if (recognizedCount * 2 < expectedCount) return false;

    // Require at least one confidently recognized neighbor around the gap.
    var sawConfidentNeighbor = false;
    final gapPos = ops.indexOf(gap);
    for (var offset = 1; offset <= 2; offset++) {
      final before = gapPos - offset;
      final after = gapPos + offset;
      if (before >= 0 && ops[before].recognizedIndex != null) {
        if (_confidenceAt(confidences, ops[before].recognizedIndex!) >=
            confirmedConfidence) {
          sawConfidentNeighbor = true;
        }
      }
      if (after < ops.length && ops[after].recognizedIndex != null) {
        if (_confidenceAt(confidences, ops[after].recognizedIndex!) >=
            confirmedConfidence) {
          sawConfidentNeighbor = true;
        }
      }
    }
    return sawConfidentNeighbor;
  }

  double _confidenceAt(List<double> confidences, int index) {
    if (index < 0 || index >= confidences.length) return 0.0;
    return confidences[index];
  }
}