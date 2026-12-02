import '../domain/quran_reference.dart';

/// The conservative per-word verdict for a single canonical word.
///
/// This is a word-memorization classification only. It is never a Tajweed,
/// melody, or pronunciation-quality judgement.
enum RecitedWordStatus {
  /// The word was recognized and matches the canonical word.
  correct,

  /// The word was recognized with enough acoustic evidence to confirm it does
  /// not match the canonical word (a confirmed substitution).
  confirmedMismatch,

  /// The word looks wrong but the acoustic evidence is below the confirmed
  /// threshold. Shown as a possible mistake, never as a definite error.
  possibleMistake,

  /// The word could not be decided reliably (low confidence, ambiguous
  /// alignment, or boundary). Never treated as a mistake.
  uncertain,

  /// The reciter appears to have skipped this canonical word and the evidence
  /// is strong enough to report it as missing.
  missing,

  /// No audio or no reliable recognition covered this word. It was not
  /// evaluated and must not affect mastery.
  notEvaluated,
}

/// One canonical word paired with its conservative recognition verdict.
class RecitedWord {
  const RecitedWord({
    required this.index,
    required this.canonicalWord,
    required this.status,
    this.recognizedWord,
    this.ayah,
    this.startMs,
    this.endMs,
  });

  /// Zero-based index within the evaluated canonical passage.
  final int index;

  /// The canonical Uthmani display word, copied verbatim from QuranService.
  final String canonicalWord;

  final RecitedWordStatus status;

  /// The recognized display word, when one was aligned to this position.
  final String? recognizedWord;

  /// The canonical ayah this word belongs to, when known.
  final QuranRef? ayah;

  /// Optional word-level timing derived from CTC frame spans. Null when the
  /// engine could not produce reliable timing; never fabricated.
  final int? startMs;
  final int? endMs;

  bool get isCorrect => status == RecitedWordStatus.correct;

  /// True only for verdicts backed by enough evidence to be surfaced as a
  /// mistake. Uncertain and not-evaluated words are never mistakes.
  bool get isMistake =>
      status == RecitedWordStatus.confirmedMismatch ||
      status == RecitedWordStatus.possibleMistake ||
      status == RecitedWordStatus.missing;

  Map<String, dynamic> toJson() => {
    'index': index,
    'canonicalWord': canonicalWord,
    'status': status.name,
    'recognizedWord': recognizedWord,
    'ayah': ayah?.toJson(),
    'startMs': startMs,
    'endMs': endMs,
  };

  factory RecitedWord.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    final status = RecitedWordStatus.values.firstWhere(
      (value) => value.name == rawStatus,
      orElse: () => RecitedWordStatus.notEvaluated,
    );
    final rawAyah = json['ayah'];
    return RecitedWord(
      index: json['index'] is int ? json['index'] as int : 0,
      canonicalWord: json['canonicalWord'] is String
          ? json['canonicalWord'] as String
          : '',
      status: status,
      recognizedWord: json['recognizedWord'] is String
          ? json['recognizedWord'] as String
          : null,
      ayah: rawAyah is Map<String, dynamic>
          ? QuranRef.fromJson(rawAyah)
          : null,
      startMs: json['startMs'] is int ? json['startMs'] as int : null,
      endMs: json['endMs'] is int ? json['endMs'] as int : null,
    );
  }
}