import 'package:back_to_prayer/data/quran_reciters_catalog.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';

const _unset = Object();
const _defaultStudyDays = <int>[1, 2, 3, 4, 5];

T _tryParseEnum<T extends Enum>(
  Iterable<T> values,
  Object? rawValue,
  T fallback,
) {
  if (rawValue is! String) return fallback;
  for (final value in values) {
    if (value.name == rawValue) return value;
  }
  return fallback;
}

int _clampInt(int value, int lowerLimit, int upperLimit) {
  if (value < lowerLimit) return lowerLimit;
  if (value > upperLimit) return upperLimit;
  return value;
}

int _intOr(Object? value, int fallback) => value is int ? value : fallback;

bool _boolOr(Object? value, bool fallback) => value is bool ? value : fallback;

String _stringOr(Object? value, String fallback) =>
    value is String ? value : fallback;

bool _orderedListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

DateTime? _dateFromJson(Object? rawValue) {
  return rawValue is String ? DateTime.tryParse(rawValue) : null;
}

class HifzProfile {
  const HifzProfile({
    this.displayName,
    this.level = HifzMemorizationLevel.beginner,
    this.onboardingCompleted = false,
  });

  final String? displayName;
  final HifzMemorizationLevel level;
  final bool onboardingCompleted;

  HifzProfile copyWith({
    Object? displayName = _unset,
    HifzMemorizationLevel? level,
    bool? onboardingCompleted,
  }) {
    return HifzProfile(
      displayName: identical(displayName, _unset)
          ? this.displayName
          : displayName as String?,
      level: level ?? this.level,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'displayName': displayName,
      'level': level.name,
      'onboardingCompleted': onboardingCompleted,
    };
  }

  factory HifzProfile.fromJson(Map<String, dynamic> json) {
    final displayName = json['displayName'];
    return HifzProfile(
      displayName: displayName is String ? displayName : null,
      level: _tryParseEnum(
        HifzMemorizationLevel.values,
        json['level'],
        HifzMemorizationLevel.beginner,
      ),
      onboardingCompleted: _boolOr(json['onboardingCompleted'], false),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzProfile &&
      other.displayName == displayName &&
      other.level == level &&
      other.onboardingCompleted == onboardingCompleted;

  @override
  int get hashCode => Object.hash(displayName, level, onboardingCompleted);
}

class HifzGoal {
  const HifzGoal({
    required String id,
    HifzGoalType type = HifzGoalType.surah,
    List<QuranRange> targetRanges = const [],
    DateTime? targetDate,
  }) : _id = id,
       _type = type,
       _targetRanges = targetRanges,
       _targetDate = targetDate;

  final String _id;
  final HifzGoalType _type;
  final List<QuranRange> _targetRanges;
  final DateTime? _targetDate;

  String get id => _id;
  HifzGoalType get type => _type;
  List<QuranRange> get targetRanges => List.unmodifiable(_targetRanges);
  DateTime? get targetDate => _targetDate;

  HifzGoal copyWith({
    String? id,
    HifzGoalType? type,
    List<QuranRange>? targetRanges,
    Object? targetDate = _unset,
  }) {
    return HifzGoal(
      id: id ?? this.id,
      type: type ?? this.type,
      targetRanges: targetRanges ?? this.targetRanges,
      targetDate: identical(targetDate, _unset)
          ? this.targetDate
          : targetDate as DateTime?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'targetRanges': targetRanges.map((range) => range.toJson()).toList(),
      'targetDate': targetDate?.toIso8601String(),
    };
  }

  factory HifzGoal.fromJson(Map<String, dynamic> json) {
    final rawTargetRanges = json['targetRanges'];
    return HifzGoal(
      id: _stringOr(json['id'], ''),
      type: _tryParseEnum(
        HifzGoalType.values,
        json['type'],
        HifzGoalType.surah,
      ),
      targetRanges: rawTargetRanges is List
          ? rawTargetRanges
                .whereType<Map<String, dynamic>>()
                .map(QuranRange.fromJson)
                .where((range) => range.isValid)
                .toList()
          : const [],
      targetDate: _dateFromJson(json['targetDate']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzGoal &&
      other.id == id &&
      other.type == type &&
      _orderedListsEqual(other.targetRanges, targetRanges) &&
      other.targetDate == targetDate;

  @override
  int get hashCode =>
      Object.hash(id, type, Object.hashAll(targetRanges), targetDate);
}

class HifzPreferences {
  const HifzPreferences({
    int dailyMinutes = 20,
    List<int> studyDays = _defaultStudyDays,
    int studyTimeMinutes = 480,
    bool separateSessions = false,
    HifzPortionMode portionMode = HifzPortionMode.ayah,
    int groupSize = 3,
    String reciterId = QuranRecitersCatalog.defaultReciterId,
    int repetitions = 3,
  }) : _dailyMinutes = dailyMinutes,
       _studyDays = studyDays,
       _studyTimeMinutes = studyTimeMinutes,
       _separateSessions = separateSessions,
       _portionMode = portionMode,
       _groupSize = groupSize,
       _reciterId = reciterId,
       _repetitions = repetitions;

  final int _dailyMinutes;
  final List<int> _studyDays;
  final int _studyTimeMinutes;
  final bool _separateSessions;
  final HifzPortionMode _portionMode;
  final int _groupSize;
  final String _reciterId;
  final int _repetitions;

  int get dailyMinutes => _clampInt(_dailyMinutes, 10, 180);
  List<int> get studyDays {
    final days = <int>{
      for (final day in _studyDays)
        if (day >= 1 && day <= 7) day,
    }.toList()..sort();
    return List.unmodifiable(days);
  }

  int get studyTimeMinutes => _clampInt(_studyTimeMinutes, 0, 1439);
  bool get separateSessions => _separateSessions;
  HifzPortionMode get portionMode => _portionMode;
  int get groupSize => _clampInt(_groupSize, 1, 20);
  String get reciterId => _reciterId.trim().isEmpty
      ? QuranRecitersCatalog.defaultReciterId
      : _reciterId;
  int get repetitions => _clampInt(_repetitions, 1, 20);

  HifzPreferences copyWith({
    int? dailyMinutes,
    List<int>? studyDays,
    int? studyTimeMinutes,
    bool? separateSessions,
    HifzPortionMode? portionMode,
    int? groupSize,
    String? reciterId,
    int? repetitions,
  }) {
    return HifzPreferences(
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      studyDays: studyDays ?? this.studyDays,
      studyTimeMinutes: studyTimeMinutes ?? this.studyTimeMinutes,
      separateSessions: separateSessions ?? this.separateSessions,
      portionMode: portionMode ?? this.portionMode,
      groupSize: groupSize ?? this.groupSize,
      reciterId: reciterId ?? this.reciterId,
      repetitions: repetitions ?? this.repetitions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyMinutes': dailyMinutes,
      'studyDays': studyDays,
      'studyTimeMinutes': studyTimeMinutes,
      'separateSessions': separateSessions,
      'portionMode': portionMode.name,
      'groupSize': groupSize,
      'reciterId': reciterId,
      'repetitions': repetitions,
    };
  }

  factory HifzPreferences.fromJson(Map<String, dynamic> json) {
    final rawStudyDays = json['studyDays'];
    return HifzPreferences(
      dailyMinutes: _intOr(json['dailyMinutes'], 20),
      studyDays: rawStudyDays is List
          ? rawStudyDays.whereType<int>().toList()
          : _defaultStudyDays,
      studyTimeMinutes: _intOr(json['studyTimeMinutes'], 480),
      separateSessions: _boolOr(json['separateSessions'], false),
      portionMode: _tryParseEnum(
        HifzPortionMode.values,
        json['portionMode'],
        HifzPortionMode.ayah,
      ),
      groupSize: _intOr(json['groupSize'], 3),
      reciterId: _stringOr(
        json['reciterId'],
        QuranRecitersCatalog.defaultReciterId,
      ),
      repetitions: _intOr(json['repetitions'], 3),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzPreferences &&
      other.dailyMinutes == dailyMinutes &&
      _orderedListsEqual(other.studyDays, studyDays) &&
      other.studyTimeMinutes == studyTimeMinutes &&
      other.separateSessions == separateSessions &&
      other.portionMode == portionMode &&
      other.groupSize == groupSize &&
      other.reciterId == reciterId &&
      other.repetitions == repetitions;

  @override
  int get hashCode => Object.hash(
    dailyMinutes,
    Object.hashAll(studyDays),
    studyTimeMinutes,
    separateSessions,
    portionMode,
    groupSize,
    reciterId,
    repetitions,
  );
}

class MemorizationSelections {
  const MemorizationSelections({
    List<QuranRange> memorized = const [],
    List<QuranRange> reviseFirst = const [],
  }) : _memorized = memorized,
       _reviseFirst = reviseFirst;

  final List<QuranRange> _memorized;
  final List<QuranRange> _reviseFirst;

  List<QuranRange> get memorized => List.unmodifiable(_memorized);
  List<QuranRange> get reviseFirst => List.unmodifiable(_reviseFirst);

  MemorizationSelections copyWith({
    List<QuranRange>? memorized,
    List<QuranRange>? reviseFirst,
  }) {
    return MemorizationSelections(
      memorized: memorized ?? this.memorized,
      reviseFirst: reviseFirst ?? this.reviseFirst,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'memorized': memorized.map((range) => range.toJson()).toList(),
      'reviseFirst': reviseFirst.map((range) => range.toJson()).toList(),
    };
  }

  factory MemorizationSelections.fromJson(Map<String, dynamic> json) {
    final rawMemorized = json['memorized'];
    final rawReviseFirst = json['reviseFirst'];
    return MemorizationSelections(
      memorized: rawMemorized is List
          ? rawMemorized
                .whereType<Map<String, dynamic>>()
                .map(QuranRange.fromJson)
                .where((range) => range.isValid)
                .toList()
          : const [],
      reviseFirst: rawReviseFirst is List
          ? rawReviseFirst
                .whereType<Map<String, dynamic>>()
                .map(QuranRange.fromJson)
                .where((range) => range.isValid)
                .toList()
          : const [],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MemorizationSelections &&
      _orderedListsEqual(other.memorized, memorized) &&
      _orderedListsEqual(other.reviseFirst, reviseFirst);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(memorized), Object.hashAll(reviseFirst));
}
