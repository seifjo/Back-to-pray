/// Active Journey Model
/// Tracks user's current recovery journey
class ActiveJourney {
  final String journeyId;
  final DateTime startDate;
  final int currentStreak;
  final int totalDays;
  final DateTime? lastCheckIn;
  final List<JourneyCheckIn> checkIns;
  final JourneyStatus status;

  final bool motivationRemindersEnabled;
  final int motivationIntervalHours;
  final int motivationStartHour;
  final int motivationStartMinute;
  final int motivationEndHour;
  final int motivationEndMinute;

  final bool dailyCheckInEnabled;
  final int dailyCheckInHour;
  final int dailyCheckInMinute;

  final int quietHoursStartHour;
  final int quietHoursEndHour;

  const ActiveJourney({
    required this.journeyId,
    required this.startDate,
    this.currentStreak = 0,
    this.totalDays = 0,
    this.lastCheckIn,
    this.checkIns = const [],
    this.status = JourneyStatus.active,
    this.motivationRemindersEnabled = false,
    this.motivationIntervalHours = 3,
    this.motivationStartHour = 9,
    this.motivationStartMinute = 0,
    this.motivationEndHour = 21,
    this.motivationEndMinute = 0,
    this.dailyCheckInEnabled = false,
    this.dailyCheckInHour = 20,
    this.dailyCheckInMinute = 0,
    this.quietHoursStartHour = 22,
    this.quietHoursEndHour = 7,
  });

  /// Create a copy with modified fields
  ActiveJourney copyWith({
    String? journeyId,
    DateTime? startDate,
    int? currentStreak,
    int? totalDays,
    DateTime? lastCheckIn,
    List<JourneyCheckIn>? checkIns,
    JourneyStatus? status,
    bool? motivationRemindersEnabled,
    int? motivationIntervalHours,
    int? motivationStartHour,
    int? motivationStartMinute,
    int? motivationEndHour,
    int? motivationEndMinute,
    bool? dailyCheckInEnabled,
    int? dailyCheckInHour,
    int? dailyCheckInMinute,
    int? quietHoursStartHour,
    int? quietHoursEndHour,
  }) {
    return ActiveJourney(
      journeyId: journeyId ?? this.journeyId,
      startDate: startDate ?? this.startDate,
      currentStreak: currentStreak ?? this.currentStreak,
      totalDays: totalDays ?? this.totalDays,
      lastCheckIn: lastCheckIn ?? this.lastCheckIn,
      checkIns: checkIns ?? this.checkIns,
      status: status ?? this.status,
      motivationRemindersEnabled:
          motivationRemindersEnabled ?? this.motivationRemindersEnabled,
      motivationIntervalHours:
          motivationIntervalHours ?? this.motivationIntervalHours,
      motivationStartHour: motivationStartHour ?? this.motivationStartHour,
      motivationStartMinute:
          motivationStartMinute ?? this.motivationStartMinute,
      motivationEndHour: motivationEndHour ?? this.motivationEndHour,
      motivationEndMinute: motivationEndMinute ?? this.motivationEndMinute,
      dailyCheckInEnabled: dailyCheckInEnabled ?? this.dailyCheckInEnabled,
      dailyCheckInHour: dailyCheckInHour ?? this.dailyCheckInHour,
      dailyCheckInMinute: dailyCheckInMinute ?? this.dailyCheckInMinute,
      quietHoursStartHour: quietHoursStartHour ?? this.quietHoursStartHour,
      quietHoursEndHour: quietHoursEndHour ?? this.quietHoursEndHour,
    );
  }

  /// Convert to JSON for persistence
  Map<String, dynamic> toJson() {
    return {
      'journeyId': journeyId,
      'startDate': startDate.toIso8601String(),
      'currentStreak': currentStreak,
      'totalDays': totalDays,
      'lastCheckIn': lastCheckIn?.toIso8601String(),
      'checkIns': checkIns.map((e) => e.toJson()).toList(),
      'status': status.toString(),
      'motivationRemindersEnabled': motivationRemindersEnabled,
      'motivationIntervalHours': motivationIntervalHours,
      'motivationStartHour': motivationStartHour,
      'motivationStartMinute': motivationStartMinute,
      'motivationEndHour': motivationEndHour,
      'motivationEndMinute': motivationEndMinute,
      'dailyCheckInEnabled': dailyCheckInEnabled,
      'dailyCheckInHour': dailyCheckInHour,
      'dailyCheckInMinute': dailyCheckInMinute,
      'quietHoursStartHour': quietHoursStartHour,
      'quietHoursEndHour': quietHoursEndHour,
    };
  }

  /// Create from JSON
  factory ActiveJourney.fromJson(Map<String, dynamic> json) {
    return ActiveJourney(
      journeyId: json['journeyId'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      currentStreak: json['currentStreak'] as int? ?? 0,
      totalDays: json['totalDays'] as int? ?? 0,
      lastCheckIn: json['lastCheckIn'] != null
          ? DateTime.parse(json['lastCheckIn'] as String)
          : null,
      checkIns: (json['checkIns'] as List<dynamic>?)
              ?.map((e) => JourneyCheckIn.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      status: JourneyStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => JourneyStatus.active,
      ),
      motivationRemindersEnabled:
          json['motivationRemindersEnabled'] as bool? ?? false,
      motivationIntervalHours: json['motivationIntervalHours'] as int? ?? 3,
      motivationStartHour: json['motivationStartHour'] as int? ?? 9,
      motivationStartMinute: json['motivationStartMinute'] as int? ?? 0,
      motivationEndHour: json['motivationEndHour'] as int? ?? 21,
      motivationEndMinute: json['motivationEndMinute'] as int? ?? 0,
      dailyCheckInEnabled: json['dailyCheckInEnabled'] as bool? ?? false,
      dailyCheckInHour: json['dailyCheckInHour'] as int? ?? 20,
      dailyCheckInMinute: json['dailyCheckInMinute'] as int? ?? 0,
      quietHoursStartHour: json['quietHoursStartHour'] as int? ?? 22,
      quietHoursEndHour: json['quietHoursEndHour'] as int? ?? 7,
    );
  }

  /// Get days since start
  int getDaysSinceStart() {
    return DateTime.now().difference(startDate).inDays;
  }

  /// Check if today was logged
  bool isTodayLogged() {
    if (lastCheckIn == null) return false;
    final today = DateTime.now();
    return lastCheckIn!.year == today.year &&
        lastCheckIn!.month == today.month &&
        lastCheckIn!.day == today.day;
  }

  /// Recorded successful check-ins only (missing days are not failures).
  int get successfulDays =>
      checkIns.where((c) => c.wasSuccessful).length;

  /// Recorded difficult days (explicit relapse / unsuccessful log).
  int get difficultDays =>
      checkIns.where((c) => !c.wasSuccessful).length;

  /// Calendar days from journey start through today with no check-in entry.
  int unrecordedDays([DateTime? asOf]) {
    final moment = asOf ?? DateTime.now();
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final today = DateTime(moment.year, moment.month, moment.day);
    if (today.isBefore(start)) return 0;
    final calendarSpan = today.difference(start).inDays + 1;
    final recordedDays = {
      for (final c in checkIns)
        '${c.date.year}-${c.date.month}-${c.date.day}',
    }.length;
    final missing = calendarSpan - recordedDays;
    return missing < 0 ? 0 : missing;
  }

  /// Longest run of consecutive successful check-ins in history.
  int get bestStreak {
    if (checkIns.isEmpty) return currentStreak;
    final sorted = [...checkIns]..sort((a, b) => a.date.compareTo(b.date));
    var best = 0;
    var run = 0;
    for (final c in sorted) {
      if (c.wasSuccessful) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best > currentStreak ? best : currentStreak;
  }
}

/// Journey Check-In Record
class JourneyCheckIn {
  final DateTime date;
  final bool wasSuccessful;
  final String? note;
  final String? challenges;
  final String? triggers;

  const JourneyCheckIn({
    required this.date,
    required this.wasSuccessful,
    this.note,
    this.challenges,
    this.triggers,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'wasSuccessful': wasSuccessful,
      if (note != null) 'note': note,
      if (challenges != null) 'challenges': challenges,
      if (triggers != null) 'triggers': triggers,
    };
  }

  factory JourneyCheckIn.fromJson(Map<String, dynamic> json) {
    return JourneyCheckIn(
      date: DateTime.parse(json['date'] as String),
      wasSuccessful: json['wasSuccessful'] as bool,
      note: json['note'] as String?,
      challenges: json['challenges'] as String?,
      triggers: json['triggers'] as String?,
    );
  }
}

/// Journey Status
enum JourneyStatus {
  active,
  paused,
  completed,
  abandoned,
}