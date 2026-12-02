const _defaultActiveDays = <int>[1, 2, 3, 4, 5];

int _clampMinute(int value) {
  if (value < 0) return 0;
  if (value > 1439) return 1439;
  return value;
}

int _intOr(Object? value, int fallback) => value is int ? value : fallback;

bool _boolOr(Object? value, bool fallback) => value is bool ? value : fallback;

bool _orderedListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

/// Immutable local reminder preferences.
///
/// Times are minutes after midnight. The const constructor stores the supplied
/// active-day list and getters normalize it to unique sorted integers `1..7`.
class HifzReminderPreferences {
  const HifzReminderPreferences({
    bool memorizationEnabled = false,
    bool revisionEnabled = false,
    int memorizationTimeMinutes = 480,
    int revisionTimeMinutes = 480,
    List<int> activeDays = _defaultActiveDays,
    int quietStartMinutes = 1320,
    int quietEndMinutes = 420,
  }) : _memorizationEnabled = memorizationEnabled,
       _revisionEnabled = revisionEnabled,
       _memorizationTimeMinutes = memorizationTimeMinutes,
       _revisionTimeMinutes = revisionTimeMinutes,
       _activeDays = activeDays,
       _quietStartMinutes = quietStartMinutes,
       _quietEndMinutes = quietEndMinutes;

  final bool _memorizationEnabled;
  final bool _revisionEnabled;
  final int _memorizationTimeMinutes;
  final int _revisionTimeMinutes;
  final List<int> _activeDays;
  final int _quietStartMinutes;
  final int _quietEndMinutes;

  bool get memorizationEnabled => _memorizationEnabled;
  bool get revisionEnabled => _revisionEnabled;
  int get memorizationTimeMinutes => _clampMinute(_memorizationTimeMinutes);
  int get revisionTimeMinutes => _clampMinute(_revisionTimeMinutes);

  List<int> get activeDays {
    final days = <int>{
      for (final day in _activeDays)
        if (day >= 1 && day <= 7) day,
    }.toList()..sort();
    return List<int>.unmodifiable(days);
  }

  int get quietStartMinutes => _clampMinute(_quietStartMinutes);
  int get quietEndMinutes => _clampMinute(_quietEndMinutes);

  HifzReminderPreferences copyWith({
    bool? memorizationEnabled,
    bool? revisionEnabled,
    int? memorizationTimeMinutes,
    int? revisionTimeMinutes,
    List<int>? activeDays,
    int? quietStartMinutes,
    int? quietEndMinutes,
  }) {
    return HifzReminderPreferences(
      memorizationEnabled: memorizationEnabled ?? this.memorizationEnabled,
      revisionEnabled: revisionEnabled ?? this.revisionEnabled,
      memorizationTimeMinutes:
          memorizationTimeMinutes ?? this.memorizationTimeMinutes,
      revisionTimeMinutes: revisionTimeMinutes ?? this.revisionTimeMinutes,
      activeDays: activeDays ?? this.activeDays,
      quietStartMinutes: quietStartMinutes ?? this.quietStartMinutes,
      quietEndMinutes: quietEndMinutes ?? this.quietEndMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'memorizationEnabled': memorizationEnabled,
      'revisionEnabled': revisionEnabled,
      'memorizationTimeMinutes': memorizationTimeMinutes,
      'revisionTimeMinutes': revisionTimeMinutes,
      'activeDays': activeDays,
      'quietStartMinutes': quietStartMinutes,
      'quietEndMinutes': quietEndMinutes,
    };
  }

  /// Wrongly typed fields use the documented defaults. A present list keeps
  /// only integer days; getters then remove duplicates and sort the result.
  factory HifzReminderPreferences.fromJson(Map<String, dynamic> json) {
    final rawActiveDays = json['activeDays'];
    return HifzReminderPreferences(
      memorizationEnabled: _boolOr(json['memorizationEnabled'], false),
      revisionEnabled: _boolOr(json['revisionEnabled'], false),
      memorizationTimeMinutes: _intOr(json['memorizationTimeMinutes'], 480),
      revisionTimeMinutes: _intOr(json['revisionTimeMinutes'], 480),
      activeDays: rawActiveDays is List
          ? rawActiveDays.whereType<int>().toList()
          : _defaultActiveDays,
      quietStartMinutes: _intOr(json['quietStartMinutes'], 1320),
      quietEndMinutes: _intOr(json['quietEndMinutes'], 420),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzReminderPreferences &&
      other.memorizationEnabled == memorizationEnabled &&
      other.revisionEnabled == revisionEnabled &&
      other.memorizationTimeMinutes == memorizationTimeMinutes &&
      other.revisionTimeMinutes == revisionTimeMinutes &&
      _orderedListsEqual(other.activeDays, activeDays) &&
      other.quietStartMinutes == quietStartMinutes &&
      other.quietEndMinutes == quietEndMinutes;

  @override
  int get hashCode => Object.hash(
    memorizationEnabled,
    revisionEnabled,
    memorizationTimeMinutes,
    revisionTimeMinutes,
    Object.hashAll(activeDays),
    quietStartMinutes,
    quietEndMinutes,
  );
}
