import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';

const _unset = Object();
const _invalidRange = QuranRange(
  start: QuranRef(surah: 0, ayah: 0),
  end: QuranRef(surah: 0, ayah: 0),
);
final _epoch = DateTime.utc(1970, 1, 1);

T _enumOr<T extends Enum>(Iterable<T> values, Object? rawValue, T fallback) {
  if (rawValue is! String) return fallback;
  for (final value in values) {
    if (value.name == rawValue) return value;
  }
  return fallback;
}

T? _optionalEnumOr<T extends Enum>(
  Iterable<T> values,
  Object? rawValue,
  T fallback,
) {
  if (rawValue == null) return null;
  return _enumOr(values, rawValue, fallback);
}

int _intOr(Object? value, int fallback) => value is int ? value : fallback;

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

/// An immutable, versioned daily memorization plan.
class HifzPlan {
  HifzPlan({
    required this.id,
    required this.version,
    required DateTime generatedAt,
    required DateTime startDate,
    required this.dailyMinutes,
    HifzPreferences preferencesSnapshot = const HifzPreferences(),
    List<HifzDailyTask> tasks = const [],
    this.adjustmentReason,
  }) : generatedAt = generatedAt.toUtc(),
       startDate = startDate.toUtc(),
       preferencesSnapshot = preferencesSnapshot.copyWith(),
       _tasks = List<HifzDailyTask>.unmodifiable(tasks);

  final String id;
  final int version;
  final DateTime generatedAt;
  final DateTime startDate;
  final int dailyMinutes;
  final HifzPreferences preferencesSnapshot;
  final List<HifzDailyTask> _tasks;
  final String? adjustmentReason;

  /// Tasks in plan order; the returned list cannot be modified.
  List<HifzDailyTask> get tasks => _tasks;

  HifzPlan copyWith({
    String? id,
    int? version,
    DateTime? generatedAt,
    DateTime? startDate,
    int? dailyMinutes,
    HifzPreferences? preferencesSnapshot,
    List<HifzDailyTask>? tasks,
    Object? adjustmentReason = _unset,
  }) {
    return HifzPlan(
      id: id ?? this.id,
      version: version ?? this.version,
      generatedAt: generatedAt ?? this.generatedAt,
      startDate: startDate ?? this.startDate,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      preferencesSnapshot: preferencesSnapshot ?? this.preferencesSnapshot,
      tasks: tasks ?? this.tasks,
      adjustmentReason: identical(adjustmentReason, _unset)
          ? this.adjustmentReason
          : adjustmentReason as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'version': version,
      'generatedAt': generatedAt.toIso8601String(),
      'startDate': startDate.toIso8601String(),
      'dailyMinutes': dailyMinutes,
      'preferencesSnapshot': preferencesSnapshot.toJson(),
      'tasks': tasks.map((task) => task.toJson()).toList(),
      'adjustmentReason': adjustmentReason,
    };
  }

  /// Missing or wrongly typed scalars use safe defaults: empty strings,
  /// version 1, the UTC epoch, daily minutes 20, default preferences, and an
  /// empty task list. Malformed task entries without a map are skipped;
  /// invalid ranges inside task maps still throw [FormatException].
  factory HifzPlan.fromJson(Map<String, dynamic> json) {
    final rawTasks = json['tasks'];
    final rawPreferences = json['preferencesSnapshot'];
    final rawAdjustmentReason = json['adjustmentReason'];
    return HifzPlan(
      id: _stringOr(json['id'], ''),
      version: _intOr(json['version'], 1),
      generatedAt: _requiredDateOr(json['generatedAt']),
      startDate: _requiredDateOr(json['startDate']),
      dailyMinutes: _intOr(json['dailyMinutes'], 20),
      preferencesSnapshot: rawPreferences is Map<String, dynamic>
          ? HifzPreferences.fromJson(rawPreferences)
          : const HifzPreferences(),
      tasks: rawTasks is List
          ? rawTasks
                .whereType<Map<String, dynamic>>()
                .map(HifzDailyTask.fromJson)
                .toList()
          : const [],
      adjustmentReason: rawAdjustmentReason is String
          ? rawAdjustmentReason
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzPlan &&
      other.id == id &&
      other.version == version &&
      other.generatedAt == generatedAt &&
      other.startDate == startDate &&
      other.dailyMinutes == dailyMinutes &&
      other.preferencesSnapshot == preferencesSnapshot &&
      _orderedListsEqual(other.tasks, tasks) &&
      other.adjustmentReason == adjustmentReason;

  @override
  int get hashCode => Object.hash(
    id,
    version,
    generatedAt,
    startDate,
    dailyMinutes,
    preferencesSnapshot,
    Object.hashAll(tasks),
    adjustmentReason,
  );
}

/// An immutable activity in a [HifzPlan].
class HifzDailyTask {
  HifzDailyTask({
    required this.id,
    required this.planId,
    required DateTime date,
    required this.type,
    required this.range,
    required this.estimatedSeconds,
    required this.status,
    DateTime? completedAt,
    this.adjustmentReason,
  }) : date = date.toUtc(),
       completedAt = completedAt?.toUtc() {
    if (!range.isValid) {
      throw const FormatException('HifzDailyTask range must be valid.');
    }
  }

  final String id;
  final String planId;
  final DateTime date;
  final HifzTaskType type;
  final QuranRange range;
  final int estimatedSeconds;
  final HifzTaskStatus status;
  final DateTime? completedAt;
  final String? adjustmentReason;

  HifzDailyTask copyWith({
    String? id,
    String? planId,
    DateTime? date,
    HifzTaskType? type,
    QuranRange? range,
    int? estimatedSeconds,
    HifzTaskStatus? status,
    Object? completedAt = _unset,
    Object? adjustmentReason = _unset,
  }) {
    return HifzDailyTask(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      date: date ?? this.date,
      type: type ?? this.type,
      range: range ?? this.range,
      estimatedSeconds: estimatedSeconds ?? this.estimatedSeconds,
      status: status ?? this.status,
      completedAt: identical(completedAt, _unset)
          ? this.completedAt
          : completedAt as DateTime?,
      adjustmentReason: identical(adjustmentReason, _unset)
          ? this.adjustmentReason
          : adjustmentReason as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'planId': planId,
      'date': date.toIso8601String(),
      'type': type.name,
      'range': range.toJson(),
      'estimatedSeconds': estimatedSeconds,
      'status': status.name,
      'completedAt': completedAt?.toIso8601String(),
      'adjustmentReason': adjustmentReason,
    };
  }

  /// Wrongly typed scalars default to empty strings, zero seconds, the UTC
  /// epoch, [HifzTaskType.newMemorization], and [HifzTaskStatus.pending].
  /// Invalid or missing optional dates and reasons become null. A missing or
  /// invalid range always throws [FormatException].
  factory HifzDailyTask.fromJson(Map<String, dynamic> json) {
    return HifzDailyTask(
      id: _stringOr(json['id'], ''),
      planId: _stringOr(json['planId'], ''),
      date: _requiredDateOr(json['date']),
      type: _enumOr(
        HifzTaskType.values,
        json['type'],
        HifzTaskType.newMemorization,
      ),
      range: _rangeOrInvalid(json['range']),
      estimatedSeconds: _intOr(json['estimatedSeconds'], 0),
      status: _enumOr(
        HifzTaskStatus.values,
        json['status'],
        HifzTaskStatus.pending,
      ),
      completedAt: _optionalDateOr(json['completedAt']),
      adjustmentReason: json['adjustmentReason'] is String
          ? json['adjustmentReason'] as String
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzDailyTask &&
      other.id == id &&
      other.planId == planId &&
      other.date == date &&
      other.type == type &&
      other.range == range &&
      other.estimatedSeconds == estimatedSeconds &&
      other.status == status &&
      other.completedAt == completedAt &&
      other.adjustmentReason == adjustmentReason;

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    date,
    type,
    range,
    estimatedSeconds,
    status,
    completedAt,
    adjustmentReason,
  );
}

/// An immutable portion of Quran memorization and its current mastery status.
class MemorizationSegment {
  MemorizationSegment({
    required this.id,
    required this.range,
    required this.status,
    required DateTime createdAt,
    required this.source,
  }) : createdAt = createdAt.toUtc();

  final String id;
  final QuranRange range;
  final HifzMasteryLevel status;
  final DateTime createdAt;
  final String source;

  MemorizationSegment copyWith({
    String? id,
    QuranRange? range,
    HifzMasteryLevel? status,
    DateTime? createdAt,
    String? source,
  }) {
    return MemorizationSegment(
      id: id ?? this.id,
      range: range ?? this.range,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'range': range.toJson(),
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'source': source,
    };
  }

  /// Malformed ranges remain invalid references; other wrongly typed scalars
  /// default to empty strings, the UTC epoch, and
  /// [HifzMasteryLevel.notAssessed].
  factory MemorizationSegment.fromJson(Map<String, dynamic> json) {
    return MemorizationSegment(
      id: _stringOr(json['id'], ''),
      range: _rangeOrInvalid(json['range']),
      status: _enumOr(
        HifzMasteryLevel.values,
        json['status'],
        HifzMasteryLevel.notAssessed,
      ),
      createdAt: _requiredDateOr(json['createdAt']),
      source: _stringOr(json['source'], ''),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MemorizationSegment &&
      other.id == id &&
      other.range == range &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.source == source;

  @override
  int get hashCode => Object.hash(id, range, status, createdAt, source);
}

/// Immutable practice and evaluation state for one canonical Quran reference.
class VerseMastery {
  VerseMastery({
    required this.ref,
    this.level = HifzMasteryLevel.notAssessed,
    int successfulAttempts = 0,
    int revisionAttempts = 0,
    DateTime? lastPracticeDate,
    this.lastEvaluation,
    DateTime? nextRevisionDate,
    this.notes = '',
  }) : successfulAttempts = successfulAttempts < 0 ? 0 : successfulAttempts,
       revisionAttempts = revisionAttempts < 0 ? 0 : revisionAttempts,
       lastPracticeDate = lastPracticeDate?.toUtc(),
       nextRevisionDate = nextRevisionDate?.toUtc();

  final QuranRef ref;
  final HifzMasteryLevel level;
  final int successfulAttempts;
  final int revisionAttempts;
  final DateTime? lastPracticeDate;
  final HifzEvaluation? lastEvaluation;
  final DateTime? nextRevisionDate;
  final String notes;

  VerseMastery copyWith({
    QuranRef? ref,
    HifzMasteryLevel? level,
    int? successfulAttempts,
    int? revisionAttempts,
    Object? lastPracticeDate = _unset,
    Object? lastEvaluation = _unset,
    Object? nextRevisionDate = _unset,
    String? notes,
  }) {
    return VerseMastery(
      ref: ref ?? this.ref,
      level: level ?? this.level,
      successfulAttempts: successfulAttempts ?? this.successfulAttempts,
      revisionAttempts: revisionAttempts ?? this.revisionAttempts,
      lastPracticeDate: identical(lastPracticeDate, _unset)
          ? this.lastPracticeDate
          : lastPracticeDate as DateTime?,
      lastEvaluation: identical(lastEvaluation, _unset)
          ? this.lastEvaluation
          : lastEvaluation as HifzEvaluation?,
      nextRevisionDate: identical(nextRevisionDate, _unset)
          ? this.nextRevisionDate
          : nextRevisionDate as DateTime?,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ref': ref.toJson(),
      'level': level.name,
      'successfulAttempts': successfulAttempts,
      'revisionAttempts': revisionAttempts,
      'lastPracticeDate': lastPracticeDate?.toIso8601String(),
      'lastEvaluation': lastEvaluation?.name,
      'nextRevisionDate': nextRevisionDate?.toIso8601String(),
      'notes': notes,
    };
  }

  /// Malformed references become `0:0`, counters default to zero and clamp
  /// negatives to zero, and other wrongly typed scalars use safe defaults.
  /// Missing optional dates and evaluation remain null; an unknown evaluation
  /// name falls back to [HifzEvaluation.notTested].
  factory VerseMastery.fromJson(Map<String, dynamic> json) {
    final rawRef = json['ref'];
    return VerseMastery(
      ref: rawRef is Map<String, dynamic>
          ? QuranRef.fromJson(rawRef)
          : const QuranRef(surah: 0, ayah: 0),
      level: _enumOr(
        HifzMasteryLevel.values,
        json['level'],
        HifzMasteryLevel.notAssessed,
      ),
      successfulAttempts: _intOr(json['successfulAttempts'], 0),
      revisionAttempts: _intOr(json['revisionAttempts'], 0),
      lastPracticeDate: _optionalDateOr(json['lastPracticeDate']),
      lastEvaluation: _optionalEnumOr(
        HifzEvaluation.values,
        json['lastEvaluation'],
        HifzEvaluation.notTested,
      ),
      nextRevisionDate: _optionalDateOr(json['nextRevisionDate']),
      notes: _stringOr(json['notes'], ''),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is VerseMastery &&
      other.ref == ref &&
      other.level == level &&
      other.successfulAttempts == successfulAttempts &&
      other.revisionAttempts == revisionAttempts &&
      other.lastPracticeDate == lastPracticeDate &&
      other.lastEvaluation == lastEvaluation &&
      other.nextRevisionDate == nextRevisionDate &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(
    ref,
    level,
    successfulAttempts,
    revisionAttempts,
    lastPracticeDate,
    lastEvaluation,
    nextRevisionDate,
    notes,
  );
}
