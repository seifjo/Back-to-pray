import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';

const _unset = Object();
const _invalidRange = QuranRange(
  start: QuranRef(surah: 0, ayah: 0),
  end: QuranRef(surah: 0, ayah: 0),
);
final _epoch = DateTime.utc(1970, 1, 1);

int _intOr(Object? value, int fallback) => value is int ? value : fallback;

int _nonNegative(int value) => value < 0 ? 0 : value;

int _clampInt(int value, int lowerLimit, int upperLimit) {
  if (value < lowerLimit) return lowerLimit;
  if (value > upperLimit) return upperLimit;
  return value;
}

String _stringOr(Object? value, String fallback) =>
    value is String ? value : fallback;

DateTime _requiredDateOr(Object? value) {
  if (value is! String) return _epoch;
  return DateTime.tryParse(value)?.toUtc() ?? _epoch;
}

DateTime? _optionalDateOr(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value)?.toUtc();
}

QuranRange _rangeOrInvalid(Object? value) {
  return value is Map<String, dynamic>
      ? QuranRange.fromJson(value)
      : _invalidRange;
}

bool _orderedListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

/// Immutable spaced-revision schedule for one canonical range.
class RevisionSchedule {
  RevisionSchedule({
    required this.id,
    required this.range,
    required int intervalDays,
    required DateTime nextDueDate,
    DateTime? lastReviewedAt,
  }) : intervalDays = _nonNegative(intervalDays),
       nextDueDate = nextDueDate.toUtc(),
       lastReviewedAt = lastReviewedAt?.toUtc();

  final String id;
  final QuranRange range;
  final int intervalDays;
  final DateTime nextDueDate;
  final DateTime? lastReviewedAt;

  RevisionSchedule copyWith({
    String? id,
    QuranRange? range,
    int? intervalDays,
    DateTime? nextDueDate,
    Object? lastReviewedAt = _unset,
  }) {
    return RevisionSchedule(
      id: id ?? this.id,
      range: range ?? this.range,
      intervalDays: intervalDays ?? this.intervalDays,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastReviewedAt: identical(lastReviewedAt, _unset)
          ? this.lastReviewedAt
          : lastReviewedAt as DateTime?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'range': range.toJson(),
      'intervalDays': intervalDays,
      'nextDueDate': nextDueDate.toIso8601String(),
      'lastReviewedAt': lastReviewedAt?.toIso8601String(),
    };
  }

  /// Negative intervals clamp to zero. Missing required dates use the UTC
  /// epoch; invalid or missing optional review dates become null.
  factory RevisionSchedule.fromJson(Map<String, dynamic> json) {
    return RevisionSchedule(
      id: _stringOr(json['id'], ''),
      range: _rangeOrInvalid(json['range']),
      intervalDays: _intOr(json['intervalDays'], 0),
      nextDueDate: _requiredDateOr(json['nextDueDate']),
      lastReviewedAt: _optionalDateOr(json['lastReviewedAt']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RevisionSchedule &&
      other.id == id &&
      other.range == range &&
      other.intervalDays == intervalDays &&
      other.nextDueDate == nextDueDate &&
      other.lastReviewedAt == lastReviewedAt;

  @override
  int get hashCode =>
      Object.hash(id, range, intervalDays, nextDueDate, lastReviewedAt);
}

/// Immutable record of completed revision tasks in one session.
class RevisionSession {
  RevisionSession({
    required this.id,
    required DateTime date,
    required this.range,
    required int completed,
    required int total,
    List<String> completedTaskIds = const [],
  }) : date = date.toUtc(),
       total = _nonNegative(total),
       completed = _clampInt(completed, 0, _nonNegative(total)),
       _completedTaskIds = List<String>.unmodifiable(completedTaskIds);

  final String id;
  final DateTime date;
  final QuranRange range;
  final int completed;
  final int total;
  final List<String> _completedTaskIds;

  /// Task IDs retain their original order and cannot be modified.
  List<String> get completedTaskIds => _completedTaskIds;

  RevisionSession copyWith({
    String? id,
    DateTime? date,
    QuranRange? range,
    int? completed,
    int? total,
    List<String>? completedTaskIds,
  }) {
    return RevisionSession(
      id: id ?? this.id,
      date: date ?? this.date,
      range: range ?? this.range,
      completed: completed ?? this.completed,
      total: total ?? this.total,
      completedTaskIds: completedTaskIds ?? this.completedTaskIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'range': range.toJson(),
      'completed': completed,
      'total': total,
      'completedTaskIds': completedTaskIds,
    };
  }

  /// [total] is clamped at zero before [completed] is clamped to `0..total`.
  /// Non-string task IDs are skipped without reordering valid siblings.
  factory RevisionSession.fromJson(Map<String, dynamic> json) {
    final rawCompletedTaskIds = json['completedTaskIds'];
    return RevisionSession(
      id: _stringOr(json['id'], ''),
      date: _requiredDateOr(json['date']),
      range: _rangeOrInvalid(json['range']),
      completed: _intOr(json['completed'], 0),
      total: _intOr(json['total'], 0),
      completedTaskIds: rawCompletedTaskIds is List
          ? rawCompletedTaskIds.whereType<String>().toList()
          : const [],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RevisionSession &&
      other.id == id &&
      other.date == date &&
      other.range == range &&
      other.completed == completed &&
      other.total == total &&
      _orderedListsEqual(other.completedTaskIds, completedTaskIds);

  @override
  int get hashCode => Object.hash(
    id,
    date,
    range,
    completed,
    total,
    Object.hashAll(completedTaskIds),
  );
}
