import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';

const _unset = Object();
final _epoch = DateTime.utc(1970, 1, 1);
final _windowsDrivePath = RegExp(r'^[A-Za-z]:');

T _enumOr<T extends Enum>(Iterable<T> values, Object? rawValue, T fallback) {
  if (rawValue is! String) return fallback;
  for (final value in values) {
    if (value.name == rawValue) return value;
  }
  return fallback;
}

int _intOr(Object? value, int fallback) => value is int ? value : fallback;

int _nonNegative(int value) => value < 0 ? 0 : value;

String _stringOr(Object? value, String fallback) =>
    value is String ? value : fallback;

DateTime _requiredDateOr(Object? value) {
  if (value is! String) return _epoch;
  return DateTime.tryParse(value)?.toUtc() ?? _epoch;
}

String _relativePathOrThrow(String value) {
  if (value.startsWith('/') ||
      value.startsWith(r'\') ||
      _windowsDrivePath.hasMatch(value)) {
    throw const FormatException(
      'RecitationRecording relativePath must be a relative path.',
    );
  }
  return value;
}

List<QuranRange> _rangesFromJson(Object? rawValue) {
  if (rawValue is! List) return const [];
  return rawValue
      .whereType<Map<String, dynamic>>()
      .map(QuranRange.fromJson)
      .where((range) => range.isValid)
      .toList();
}

bool _orderedListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

/// Immutable metadata for one private recitation file.
///
/// Audio bytes are deliberately absent. [relativePath] is retained verbatim
/// after string-only validation; this model never resolves it or accesses the
/// filesystem.
class RecitationRecording {
  RecitationRecording({
    required this.id,
    required this.surah,
    required this.startAyah,
    required this.endAyah,
    required int durationMs,
    required DateTime createdAt,
    required String relativePath,
    required this.evaluationStatus,
  }) : durationMs = _nonNegative(durationMs),
       createdAt = createdAt.toUtc(),
       relativePath = _relativePathOrThrow(relativePath);

  final String id;
  final int surah;
  final int startAyah;
  final int endAyah;
  final int durationMs;
  final DateTime createdAt;
  final String relativePath;
  final HifzRecognitionStatus evaluationStatus;

  RecitationRecording copyWith({
    String? id,
    int? surah,
    int? startAyah,
    int? endAyah,
    int? durationMs,
    DateTime? createdAt,
    String? relativePath,
    HifzRecognitionStatus? evaluationStatus,
  }) {
    return RecitationRecording(
      id: id ?? this.id,
      surah: surah ?? this.surah,
      startAyah: startAyah ?? this.startAyah,
      endAyah: endAyah ?? this.endAyah,
      durationMs: durationMs ?? this.durationMs,
      createdAt: createdAt ?? this.createdAt,
      relativePath: relativePath ?? this.relativePath,
      evaluationStatus: evaluationStatus ?? this.evaluationStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'surah': surah,
      'startAyah': startAyah,
      'endAyah': endAyah,
      'durationMs': durationMs,
      'createdAt': createdAt.toIso8601String(),
      'relativePath': relativePath,
      'evaluationStatus': evaluationStatus.name,
    };
  }

  /// Wrongly typed scalars use safe defaults and the UTC epoch. Absolute or
  /// rooted paths throw [FormatException] rather than being rewritten.
  factory RecitationRecording.fromJson(Map<String, dynamic> json) {
    return RecitationRecording(
      id: _stringOr(json['id'], ''),
      surah: _intOr(json['surah'], 0),
      startAyah: _intOr(json['startAyah'], 0),
      endAyah: _intOr(json['endAyah'], 0),
      durationMs: _intOr(json['durationMs'], 0),
      createdAt: _requiredDateOr(json['createdAt']),
      relativePath: _relativePathOrThrow(_stringOr(json['relativePath'], '')),
      evaluationStatus: _enumOr(
        HifzRecognitionStatus.values,
        json['evaluationStatus'],
        HifzRecognitionStatus.unavailable,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RecitationRecording &&
      other.id == id &&
      other.surah == surah &&
      other.startAyah == startAyah &&
      other.endAyah == endAyah &&
      other.durationMs == durationMs &&
      other.createdAt == createdAt &&
      other.relativePath == relativePath &&
      other.evaluationStatus == evaluationStatus;

  @override
  int get hashCode => Object.hash(
    id,
    surah,
    startAyah,
    endAyah,
    durationMs,
    createdAt,
    relativePath,
    evaluationStatus,
  );
}

/// Immutable optional speech-recognition output for a recording.
///
/// There is intentionally no confidence field. Unavailable recognition always
/// clears the engine, transcript, and uncertain ranges, including after JSON
/// parsing or [copyWith].
class SpeechRecognitionResult {
  SpeechRecognitionResult({
    required this.id,
    required this.recordingId,
    String? engine,
    required this.status,
    String? transcript,
    List<QuranRange> uncertainRanges = const [],
    List<int> uncertainTokenIndexes = const [],
    required DateTime createdAt,
  }) : createdAt = createdAt.toUtc(),
       engine = status == HifzRecognitionStatus.unavailable ? null : engine,
       transcript = status == HifzRecognitionStatus.unavailable
           ? null
           : transcript,
       _uncertainRanges = status == HifzRecognitionStatus.unavailable
           ? const <QuranRange>[]
           : List<QuranRange>.unmodifiable(uncertainRanges),
       _uncertainTokenIndexes = List<int>.unmodifiable(
         (status == HifzRecognitionStatus.unavailable
                 ? const <int>[]
                 : uncertainTokenIndexes)
             .where((index) => index >= 0)
             .toSet()
             .toList()
           ..sort(),
       );

  final String id;
  final String recordingId;
  final String? engine;
  final HifzRecognitionStatus status;
  final String? transcript;
  final List<QuranRange> _uncertainRanges;
  final List<int> _uncertainTokenIndexes;
  final DateTime createdAt;

  List<QuranRange> get uncertainRanges => _uncertainRanges;
  List<int> get uncertainTokenIndexes => _uncertainTokenIndexes;

  SpeechRecognitionResult copyWith({
    String? id,
    String? recordingId,
    Object? engine = _unset,
    HifzRecognitionStatus? status,
    Object? transcript = _unset,
    List<QuranRange>? uncertainRanges,
    List<int>? uncertainTokenIndexes,
    DateTime? createdAt,
  }) {
    return SpeechRecognitionResult(
      id: id ?? this.id,
      recordingId: recordingId ?? this.recordingId,
      engine: identical(engine, _unset) ? this.engine : engine as String?,
      status: status ?? this.status,
      transcript: identical(transcript, _unset)
          ? this.transcript
          : transcript as String?,
      uncertainRanges: uncertainRanges ?? this.uncertainRanges,
      uncertainTokenIndexes: uncertainTokenIndexes ?? this.uncertainTokenIndexes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recordingId': recordingId,
      'engine': engine,
      'status': status.name,
      'transcript': transcript,
      'uncertainRanges': uncertainRanges
          .map((range) => range.toJson())
          .toList(),
      'uncertainTokenIndexes': uncertainTokenIndexes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Unknown statuses fall back to unavailable, which also sanitizes any
  /// supplied recognition payload. Malformed uncertain ranges are skipped.
  factory SpeechRecognitionResult.fromJson(Map<String, dynamic> json) {
    return SpeechRecognitionResult(
      id: _stringOr(json['id'], ''),
      recordingId: _stringOr(json['recordingId'], ''),
      engine: json['engine'] is String ? json['engine'] as String : null,
      status: _enumOr(
        HifzRecognitionStatus.values,
        json['status'],
        HifzRecognitionStatus.unavailable,
      ),
      transcript: json['transcript'] is String
          ? json['transcript'] as String
          : null,
      uncertainRanges: _rangesFromJson(json['uncertainRanges']),
      uncertainTokenIndexes: json['uncertainTokenIndexes'] is List
          ? (json['uncertainTokenIndexes'] as List).whereType<int>().toList()
          : const [],
      createdAt: _requiredDateOr(json['createdAt']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SpeechRecognitionResult &&
      other.id == id &&
      other.recordingId == recordingId &&
      other.engine == engine &&
      other.status == status &&
      other.transcript == transcript &&
      _orderedListsEqual(other.uncertainRanges, uncertainRanges) &&
      _orderedListsEqual(other.uncertainTokenIndexes, uncertainTokenIndexes) &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    recordingId,
    engine,
    status,
    transcript,
    Object.hashAll(uncertainRanges),
    Object.hashAll(uncertainTokenIndexes),
    createdAt,
  );
}

/// Immutable user evaluation of one canonical recitation range.
class MemorizationEvaluation {
  MemorizationEvaluation({
    required this.id,
    this.recordingId,
    required this.range,
    this.automaticSummary,
    this.userEvaluation = HifzEvaluation.notTested,
    this.notes = '',
    required DateTime createdAt,
  }) : createdAt = createdAt.toUtc();

  final String id;
  final String? recordingId;
  final QuranRange range;
  final String? automaticSummary;
  final HifzEvaluation userEvaluation;
  final String notes;
  final DateTime createdAt;

  MemorizationEvaluation copyWith({
    String? id,
    Object? recordingId = _unset,
    QuranRange? range,
    Object? automaticSummary = _unset,
    HifzEvaluation? userEvaluation,
    String? notes,
    DateTime? createdAt,
  }) {
    return MemorizationEvaluation(
      id: id ?? this.id,
      recordingId: identical(recordingId, _unset)
          ? this.recordingId
          : recordingId as String?,
      range: range ?? this.range,
      automaticSummary: identical(automaticSummary, _unset)
          ? this.automaticSummary
          : automaticSummary as String?,
      userEvaluation: userEvaluation ?? this.userEvaluation,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recordingId': recordingId,
      'range': range.toJson(),
      'automaticSummary': automaticSummary,
      'userEvaluation': userEvaluation.name,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Malformed ranges use the shared invalid-reference sentinel. Unknown
  /// evaluation names fall back to not-tested, and wrongly typed optional
  /// strings become null.
  factory MemorizationEvaluation.fromJson(Map<String, dynamic> json) {
    final rawRange = json['range'];
    return MemorizationEvaluation(
      id: _stringOr(json['id'], ''),
      recordingId: json['recordingId'] is String
          ? json['recordingId'] as String
          : null,
      range: rawRange is Map<String, dynamic>
          ? QuranRange.fromJson(rawRange)
          : const QuranRange(
              start: QuranRef(surah: 0, ayah: 0),
              end: QuranRef(surah: 0, ayah: 0),
            ),
      automaticSummary: json['automaticSummary'] is String
          ? json['automaticSummary'] as String
          : null,
      userEvaluation: _enumOr(
        HifzEvaluation.values,
        json['userEvaluation'],
        HifzEvaluation.notTested,
      ),
      notes: _stringOr(json['notes'], ''),
      createdAt: _requiredDateOr(json['createdAt']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MemorizationEvaluation &&
      other.id == id &&
      other.recordingId == recordingId &&
      other.range == range &&
      other.automaticSummary == automaticSummary &&
      other.userEvaluation == userEvaluation &&
      other.notes == notes &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    recordingId,
    range,
    automaticSummary,
    userEvaluation,
    notes,
    createdAt,
  );
}
