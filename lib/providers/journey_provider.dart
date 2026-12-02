import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/active_journey.dart';
import '../models/journey.dart';
import '../data/journey_content.dart';
import '../core/services/recovery_reminder_notifications.dart';
import './gamification_provider.dart';

/// Journey Provider
/// Manages active journey tracking and progress
class JourneyProvider extends ChangeNotifier {
  JourneyProvider({
    RecoveryReminderNotifications? notifications,
    DateTime Function()? clock,
  })  : _notifications =
            notifications ?? NotificationRecoveryReminders(),
        _clock = clock ?? DateTime.now {
    _loadActiveJourney();
  }

  final RecoveryReminderNotifications _notifications;
  final DateTime Function() _clock;

  ActiveJourney? _activeJourney;
  GamificationProvider? _gamificationProvider;
  bool _permissionPrompted = false;

  ActiveJourney? get activeJourney => _activeJourney;
  bool get hasActiveJourney => _activeJourney != null;
  String? get activeJourneyId => _activeJourney?.journeyId;

  /// Inject gamification provider for coordination
  void setGamificationProvider(GamificationProvider provider) {
    _gamificationProvider = provider;
  }

  /// Load active journey from storage
  Future<void> _loadActiveJourney() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final journeyJson = prefs.getString('active_journey');

      if (journeyJson != null) {
        final json = jsonDecode(journeyJson) as Map<String, dynamic>;
        _activeJourney = ActiveJourney.fromJson(json);
        await _syncRecoveryReminders();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading active journey: $e');
    }
  }

  /// Save active journey to storage
  Future<void> _saveActiveJourney() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (_activeJourney != null) {
        final journeyJson = jsonEncode(_activeJourney!.toJson());
        await prefs.setString('active_journey', journeyJson);
      } else {
        await prefs.remove('active_journey');
      }
    } catch (e) {
      debugPrint('Error saving active journey: $e');
    }
  }

  Future<void> _persistAndSync() async {
    await _saveActiveJourney();
    await _syncRecoveryReminders();
    notifyListeners();
  }

  /// Start a new journey
  Future<void> startJourney(String journeyId) async {
    _activeJourney = ActiveJourney(
      journeyId: journeyId,
      startDate: _clock(),
      currentStreak: 0,
      totalDays: 0,
      status: JourneyStatus.active,
    );

    await _gamificationProvider?.startJourney(journeyId);

    await _persistAndSync();
  }

  /// Log daily commitment (clean day)
  Future<Map<String, dynamic>> logDailyCommitment() async {
    if (_activeJourney == null) {
      throw StateError('No active journey');
    }

    if (_activeJourney!.isTodayLogged()) {
      return {'alreadyLogged': true};
    }

    final checkIn = JourneyCheckIn(
      date: _clock(),
      wasSuccessful: true,
    );

    _activeJourney = _activeJourney!.copyWith(
      currentStreak: _activeJourney!.currentStreak + 1,
      totalDays: _activeJourney!.totalDays + 1,
      lastCheckIn: _clock(),
      checkIns: [..._activeJourney!.checkIns, checkIn],
    );

    final result = await _gamificationProvider?.completeCleanDay() ?? {};

    await _saveActiveJourney();
    notifyListeners();

    return {
      'success': true,
      'newStreak': _activeJourney!.currentStreak,
      'totalDays': _activeJourney!.totalDays,
      ...result,
    };
  }

  /// Log relapse (compassionate handling)
  Future<void> logRelapse({String? note}) async {
    if (_activeJourney == null) {
      throw StateError('No active journey');
    }

    final checkIn = JourneyCheckIn(
      date: _clock(),
      wasSuccessful: false,
      note: note,
    );

    _activeJourney = _activeJourney!.copyWith(
      currentStreak: 0,
      lastCheckIn: _clock(),
      checkIns: [..._activeJourney!.checkIns, checkIn],
    );

    await _gamificationProvider?.handleRelapse();

    await _saveActiveJourney();
    notifyListeners();
  }

  /// Get current journey definition
  Journey? getCurrentJourney() {
    if (_activeJourney == null) return null;

    return JourneyContent.allJourneys.firstWhere(
      (j) => j.id == _activeJourney!.journeyId,
      orElse: () => JourneyContent.allJourneys.first,
    );
  }

  /// Get current stage based on total days
  JourneyStage? getCurrentStage() {
    final journey = getCurrentJourney();
    if (journey == null || _activeJourney == null) return null;

    int daysSoFar = 0;
    for (final stage in journey.stages) {
      daysSoFar += stage.durationDays;
      if (_activeJourney!.totalDays < daysSoFar) {
        return stage;
      }
    }

    return journey.stages.isNotEmpty ? journey.stages.last : null;
  }

  /// Get current stage index (0-based)
  int getCurrentStageIndex() {
    final journey = getCurrentJourney();
    if (journey == null || _activeJourney == null) return 0;

    int daysSoFar = 0;
    for (int i = 0; i < journey.stages.length; i++) {
      daysSoFar += journey.stages[i].durationDays;
      if (_activeJourney!.totalDays < daysSoFar) {
        return i;
      }
    }

    return journey.stages.length - 1;
  }

  /// Calculate recovery progress (0-100%)
  double getRecoveryProgress() {
    final journey = getCurrentJourney();
    if (journey == null || _activeJourney == null) return 0.0;

    final totalDays = journey.recommendedDays;
    final progress =
        (_activeJourney!.totalDays / totalDays * 100).clamp(0.0, 100.0);
    return progress;
  }

  /// Get days in current stage
  int getDaysInCurrentStage() {
    final journey = getCurrentJourney();
    if (journey == null || _activeJourney == null) return 0;

    int stageStartDay = 0;

    for (int i = 0; i < getCurrentStageIndex(); i++) {
      stageStartDay += journey.stages[i].durationDays;
    }

    return _activeJourney!.totalDays - stageStartDay;
  }

  /// Pause journey
  Future<void> pauseJourney() async {
    if (_activeJourney == null) return;

    _activeJourney = _activeJourney!.copyWith(
      status: JourneyStatus.paused,
    );

    await _persistAndSync();
  }

  /// Resume journey
  Future<void> resumeJourney() async {
    if (_activeJourney == null) return;

    _activeJourney = _activeJourney!.copyWith(
      status: JourneyStatus.active,
    );

    await _persistAndSync();
  }

  /// Complete journey
  Future<void> completeJourney() async {
    if (_activeJourney == null) return;

    _activeJourney = _activeJourney!.copyWith(
      status: JourneyStatus.completed,
    );

    await _persistAndSync();
  }

  /// Start the same journey again from day one (keeps reminder preferences).
  Future<void> restartJourney() async {
    if (_activeJourney == null) return;
    final prefs = _activeJourney!;
    _activeJourney = ActiveJourney(
      journeyId: prefs.journeyId,
      startDate: _clock(),
      status: JourneyStatus.active,
      motivationRemindersEnabled: prefs.motivationRemindersEnabled,
      motivationIntervalHours: prefs.motivationIntervalHours,
      motivationStartHour: prefs.motivationStartHour,
      motivationStartMinute: prefs.motivationStartMinute,
      motivationEndHour: prefs.motivationEndHour,
      motivationEndMinute: prefs.motivationEndMinute,
      dailyCheckInEnabled: prefs.dailyCheckInEnabled,
      dailyCheckInHour: prefs.dailyCheckInHour,
      dailyCheckInMinute: prefs.dailyCheckInMinute,
      quietHoursStartHour: prefs.quietHoursStartHour,
      quietHoursEndHour: prefs.quietHoursEndHour,
    );
    await _persistAndSync();
  }

  /// Reset journey (for testing or user request)
  Future<void> resetJourney() async {
    _activeJourney = null;
    await _notifications.cancelAllRecoveryReminders();
    await _saveActiveJourney();
    notifyListeners();
  }

  int get bestStreak => _activeJourney?.bestStreak ?? 0;

  int get successfulDays => _activeJourney?.successfulDays ?? 0;

  int get difficultDays => _activeJourney?.difficultDays ?? 0;

  /// Days without a check-in are neither success nor failure.
  int get unrecordedDays => _activeJourney?.unrecordedDays(_clock()) ?? 0;

  /// Success among recorded days only — missing check-ins are excluded.
  double getSuccessRate() {
    final journey = _activeJourney;
    if (journey == null) return 0.0;
    final recorded = journey.successfulDays + journey.difficultDays;
    if (recorded == 0) return 0.0;
    return (journey.successfulDays / recorded * 100);
  }

  /// Update recovery reminder preferences and re-sync schedules.
  Future<bool> updateReminderSettings({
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
  }) async {
    if (_activeJourney == null) return false;
    var interval = motivationIntervalHours ?? _activeJourney!.motivationIntervalHours;
    if (interval != 2 && interval != 3) interval = 3;

    _activeJourney = _activeJourney!.copyWith(
      motivationRemindersEnabled: motivationRemindersEnabled,
      motivationIntervalHours: interval,
      motivationStartHour: motivationStartHour,
      motivationStartMinute: motivationStartMinute,
      motivationEndHour: motivationEndHour,
      motivationEndMinute: motivationEndMinute,
      dailyCheckInEnabled: dailyCheckInEnabled,
      dailyCheckInHour: dailyCheckInHour,
      dailyCheckInMinute: dailyCheckInMinute,
      quietHoursStartHour: quietHoursStartHour,
      quietHoursEndHour: quietHoursEndHour,
    );
    await _persistAndSync();
    final updated = _activeJourney!;
    final wants = updated.dailyCheckInEnabled || updated.motivationRemindersEnabled;
    if (!wants) return true;
    final enabled = await _notifications.notificationsEnabled();
    return enabled != false;
  }

  /// Re-schedule recovery reminders using the current app language.
  Future<void> resyncReminders() => _syncRecoveryReminders();

  Future<void> _syncRecoveryReminders() async {
    final journey = _activeJourney;
    if (journey == null || journey.status != JourneyStatus.active) {
      await _notifications.cancelAllRecoveryReminders();
      return;
    }

    final wantsAny =
        journey.dailyCheckInEnabled || journey.motivationRemindersEnabled;
    if (wantsAny && !_permissionPrompted) {
      final granted = await _notifications.requestPermissions();
      _permissionPrompted = true;
      if (!granted) {
        await _notifications.cancelAllRecoveryReminders();
        return;
      }
    }

    try {
      if (journey.dailyCheckInEnabled) {
        await _notifications.scheduleRecoveryDailyCheckIn(
          hour: journey.dailyCheckInHour,
          minute: journey.dailyCheckInMinute,
        );
      } else {
        await _notifications.cancelRecoveryDailyCheckIn();
      }

      if (journey.motivationRemindersEnabled) {
        await _notifications.scheduleRecoveryMotivationSlots(
          intervalHours: journey.motivationIntervalHours,
          startHour: journey.motivationStartHour,
          startMinute: journey.motivationStartMinute,
          endHour: journey.motivationEndHour,
          endMinute: journey.motivationEndMinute,
          quietStartHour: journey.quietHoursStartHour,
          quietEndHour: journey.quietHoursEndHour,
          now: _clock(),
        );
      } else {
        await _notifications.cancelRecoveryMotivationSlots();
      }
    } catch (e) {
      debugPrint('Recovery reminder sync failed: $e');
    }
  }
}