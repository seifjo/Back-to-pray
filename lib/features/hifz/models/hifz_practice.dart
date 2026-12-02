DateTime _requiredDateOr(Object? value) {
  if (value is! String) {
    throw const FormatException('Practice timestamp must be a string.');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw const FormatException('Practice timestamp is invalid.');
  }
  return parsed.toUtc();
}

String _stringOr(Object? value) => value is String ? value : '';

/// Active foreground practice time; recording duration is never added here.
class HifzPracticeSession {
  HifzPracticeSession({
    required this.id,
    required DateTime startedAt,
    required DateTime endedAt,
    required int activeSeconds,
    this.taskId,
  }) : startedAt = startedAt.toUtc(),
       endedAt = endedAt.toUtc(),
       activeSeconds = activeSeconds < 0 ? 0 : activeSeconds;

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final int activeSeconds;
  final String? taskId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'activeSeconds': activeSeconds,
    'taskId': taskId,
  };

  factory HifzPracticeSession.fromJson(Map<String, dynamic> json) {
    final seconds = json['activeSeconds'];
    final taskId = json['taskId'];
    return HifzPracticeSession(
      id: _stringOr(json['id']),
      startedAt: _requiredDateOr(json['startedAt']),
      endedAt: _requiredDateOr(json['endedAt']),
      activeSeconds: seconds is int ? seconds : 0,
      taskId: taskId is String ? taskId : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzPracticeSession &&
      other.id == id &&
      other.startedAt == startedAt &&
      other.endedAt == endedAt &&
      other.activeSeconds == activeSeconds &&
      other.taskId == taskId;

  @override
  int get hashCode =>
      Object.hash(id, startedAt, endedAt, activeSeconds, taskId);
}
