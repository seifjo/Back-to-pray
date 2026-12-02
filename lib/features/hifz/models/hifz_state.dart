import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_practice.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';

const _unset = Object();

bool _orderedListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

Map<String, dynamic>? _jsonMap(Object? value) {
  return value is Map<String, dynamic> ? value : null;
}

T? _optionalRecord<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parser,
) {
  final json = _jsonMap(value);
  if (json == null) return null;
  try {
    return parser(json);
  } on FormatException {
    return null;
  }
}

T _recordOrDefault<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parser,
  T fallback,
) {
  final json = _jsonMap(value);
  if (json == null) return fallback;
  try {
    return parser(json);
  } on FormatException {
    return fallback;
  }
}

List<T> _recordsFromJson<T>(
  Object? value,
  T Function(Map<String, dynamic> json) parser,
) {
  if (value is! List) return <T>[];
  final records = <T>[];
  for (final entry in value) {
    final json = _jsonMap(entry);
    if (json == null) continue;
    try {
      records.add(parser(json));
    } on FormatException {
      // A malformed optional record must not discard valid siblings.
    }
  }
  return records;
}

HifzPlan _planFromJson(Map<String, dynamic> json) {
  final tasks = _recordsFromJson(json['tasks'], HifzDailyTask.fromJson);
  final planJson = Map<String, dynamic>.from(json)
    ..['tasks'] = const <Map<String, dynamic>>[];
  return HifzPlan.fromJson(planJson).copyWith(tasks: tasks);
}

/// Immutable aggregate of all persisted Hifz data.
class HifzState {
  static const int currentSchemaVersion = 3;

  HifzState({
    this.schemaVersion = currentSchemaVersion,
    this.profile,
    HifzGoal? goal,
    HifzPreferences preferences = const HifzPreferences(),
    MemorizationSelections selections = const MemorizationSelections(),
    List<HifzPlan> plans = const [],
    List<HifzDailyTask> tasks = const [],
    List<MemorizationSegment> segments = const [],
    List<VerseMastery> mastery = const [],
    List<RecitationRecording> recordings = const [],
    List<SpeechRecognitionResult> recognitionResults = const [],
    List<MemorizationEvaluation> evaluations = const [],
    List<RevisionSchedule> revisionSchedules = const [],
    List<RevisionSession> revisionSessions = const [],
    List<HifzPracticeSession> practiceSessions = const [],
    HifzReminderPreferences reminders = const HifzReminderPreferences(),
  }) : goal = goal?.copyWith(),
       preferences = preferences.copyWith(),
       selections = selections.copyWith(),
       reminders = reminders.copyWith(),
       _plans = List<HifzPlan>.unmodifiable(plans),
       _tasks = List<HifzDailyTask>.unmodifiable(tasks),
       _segments = List<MemorizationSegment>.unmodifiable(segments),
       _mastery = List<VerseMastery>.unmodifiable(mastery),
       _recordings = List<RecitationRecording>.unmodifiable(recordings),
       _recognitionResults = List<SpeechRecognitionResult>.unmodifiable(
         recognitionResults,
       ),
       _evaluations = List<MemorizationEvaluation>.unmodifiable(evaluations),
       _revisionSchedules = List<RevisionSchedule>.unmodifiable(
         revisionSchedules,
       ),
       _revisionSessions = List<RevisionSession>.unmodifiable(revisionSessions),
       _practiceSessions = List<HifzPracticeSession>.unmodifiable(
         practiceSessions,
       );

  final int schemaVersion;
  final HifzProfile? profile;
  final HifzGoal? goal;
  final HifzPreferences preferences;
  final MemorizationSelections selections;
  final List<HifzPlan> _plans;
  final List<HifzDailyTask> _tasks;
  final List<MemorizationSegment> _segments;
  final List<VerseMastery> _mastery;
  final List<RecitationRecording> _recordings;
  final List<SpeechRecognitionResult> _recognitionResults;
  final List<MemorizationEvaluation> _evaluations;
  final List<RevisionSchedule> _revisionSchedules;
  final List<RevisionSession> _revisionSessions;
  final List<HifzPracticeSession> _practiceSessions;
  final HifzReminderPreferences reminders;

  List<HifzPlan> get plans => _plans;
  List<HifzDailyTask> get tasks => _tasks;
  List<MemorizationSegment> get segments => _segments;
  List<VerseMastery> get mastery => _mastery;
  List<RecitationRecording> get recordings => _recordings;
  List<SpeechRecognitionResult> get recognitionResults => _recognitionResults;
  List<MemorizationEvaluation> get evaluations => _evaluations;
  List<RevisionSchedule> get revisionSchedules => _revisionSchedules;
  List<RevisionSession> get revisionSessions => _revisionSessions;
  List<HifzPracticeSession> get practiceSessions => _practiceSessions;

  HifzState copyWith({
    int? schemaVersion,
    Object? profile = _unset,
    Object? goal = _unset,
    HifzPreferences? preferences,
    MemorizationSelections? selections,
    List<HifzPlan>? plans,
    List<HifzDailyTask>? tasks,
    List<MemorizationSegment>? segments,
    List<VerseMastery>? mastery,
    List<RecitationRecording>? recordings,
    List<SpeechRecognitionResult>? recognitionResults,
    List<MemorizationEvaluation>? evaluations,
    List<RevisionSchedule>? revisionSchedules,
    List<RevisionSession>? revisionSessions,
    List<HifzPracticeSession>? practiceSessions,
    HifzReminderPreferences? reminders,
  }) {
    return HifzState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      profile: identical(profile, _unset)
          ? this.profile
          : profile as HifzProfile?,
      goal: identical(goal, _unset) ? this.goal : goal as HifzGoal?,
      preferences: preferences ?? this.preferences,
      selections: selections ?? this.selections,
      plans: plans ?? this.plans,
      tasks: tasks ?? this.tasks,
      segments: segments ?? this.segments,
      mastery: mastery ?? this.mastery,
      recordings: recordings ?? this.recordings,
      recognitionResults: recognitionResults ?? this.recognitionResults,
      evaluations: evaluations ?? this.evaluations,
      revisionSchedules: revisionSchedules ?? this.revisionSchedules,
      revisionSessions: revisionSessions ?? this.revisionSessions,
      practiceSessions: practiceSessions ?? this.practiceSessions,
      reminders: reminders ?? this.reminders,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'profile': profile?.toJson(),
      'goal': goal?.toJson(),
      'preferences': preferences.toJson(),
      'selections': selections.toJson(),
      'plans': plans.map((plan) => plan.toJson()).toList(),
      'tasks': tasks.map((task) => task.toJson()).toList(),
      'segments': segments.map((segment) => segment.toJson()).toList(),
      'mastery': mastery.map((record) => record.toJson()).toList(),
      'recordings': recordings.map((record) => record.toJson()).toList(),
      'recognitionResults': recognitionResults
          .map((record) => record.toJson())
          .toList(),
      'evaluations': evaluations.map((record) => record.toJson()).toList(),
      'revisionSchedules': revisionSchedules
          .map((record) => record.toJson())
          .toList(),
      'revisionSessions': revisionSessions
          .map((record) => record.toJson())
          .toList(),
      'practiceSessions': practiceSessions
          .map((record) => record.toJson())
          .toList(),
      'reminders': reminders.toJson(),
    };
  }

  /// Migrates a decoded JSON document to the current schema.
  ///
  /// Missing or wrongly typed versions use the current version. Unsupported
  /// versions, including documents written by a newer app, throw visibly.
  factory HifzState.migrate(Map<String, dynamic> json) {
    final rawVersion = json['schemaVersion'];
    final schemaVersion = rawVersion is int ? rawVersion : currentSchemaVersion;
    switch (schemaVersion) {
      case 1:
      case 2:
      case currentSchemaVersion:
        return HifzState._migrate(json);
      default:
        throw FormatException(
          'Unsupported Hifz state schema version $schemaVersion; '
          'current version is $currentSchemaVersion.',
        );
    }
  }

  factory HifzState._migrate(Map<String, dynamic> json) {
    return HifzState(
      schemaVersion: currentSchemaVersion,
      profile: _optionalRecord(json['profile'], HifzProfile.fromJson),
      goal: _optionalRecord(json['goal'], HifzGoal.fromJson),
      preferences: _recordOrDefault(
        json['preferences'],
        HifzPreferences.fromJson,
        const HifzPreferences(),
      ),
      selections: _recordOrDefault(
        json['selections'],
        MemorizationSelections.fromJson,
        const MemorizationSelections(),
      ),
      plans: _recordsFromJson(json['plans'], _planFromJson),
      tasks: _recordsFromJson(json['tasks'], HifzDailyTask.fromJson),
      segments: _recordsFromJson(
        json['segments'],
        MemorizationSegment.fromJson,
      ),
      mastery: _recordsFromJson(json['mastery'], VerseMastery.fromJson),
      recordings: _recordsFromJson(
        json['recordings'],
        RecitationRecording.fromJson,
      ),
      recognitionResults: _recordsFromJson(
        json['recognitionResults'],
        SpeechRecognitionResult.fromJson,
      ),
      evaluations: _recordsFromJson(
        json['evaluations'],
        MemorizationEvaluation.fromJson,
      ),
      revisionSchedules: _recordsFromJson(
        json['revisionSchedules'],
        RevisionSchedule.fromJson,
      ),
      revisionSessions: _recordsFromJson(
        json['revisionSessions'],
        RevisionSession.fromJson,
      ),
      practiceSessions: _recordsFromJson(
        json['practiceSessions'],
        HifzPracticeSession.fromJson,
      ),
      reminders: _recordOrDefault(
        json['reminders'],
        HifzReminderPreferences.fromJson,
        const HifzReminderPreferences(),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzState &&
      other.schemaVersion == schemaVersion &&
      other.profile == profile &&
      other.goal == goal &&
      other.preferences == preferences &&
      other.selections == selections &&
      _orderedListsEqual(other.plans, plans) &&
      _orderedListsEqual(other.tasks, tasks) &&
      _orderedListsEqual(other.segments, segments) &&
      _orderedListsEqual(other.mastery, mastery) &&
      _orderedListsEqual(other.recordings, recordings) &&
      _orderedListsEqual(other.recognitionResults, recognitionResults) &&
      _orderedListsEqual(other.evaluations, evaluations) &&
      _orderedListsEqual(other.revisionSchedules, revisionSchedules) &&
      _orderedListsEqual(other.revisionSessions, revisionSessions) &&
      _orderedListsEqual(other.practiceSessions, practiceSessions) &&
      other.reminders == reminders;

  @override
  int get hashCode => Object.hash(
    schemaVersion,
    profile,
    goal,
    preferences,
    selections,
    Object.hashAll(plans),
    Object.hashAll(tasks),
    Object.hashAll(segments),
    Object.hashAll(mastery),
    Object.hashAll(recordings),
    Object.hashAll(recognitionResults),
    Object.hashAll(evaluations),
    Object.hashAll(revisionSchedules),
    Object.hashAll(revisionSessions),
    Object.hashAll(practiceSessions),
    reminders,
  );
}
