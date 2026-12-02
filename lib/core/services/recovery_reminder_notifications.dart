import 'notification_service.dart';

/// Narrow surface for recovery journey reminders (mockable in tests).
abstract class RecoveryReminderNotifications {
  Future<bool> requestPermissions();
  Future<bool?> notificationsEnabled();
  Future<void> scheduleRecoveryDailyCheckIn({
    required int hour,
    required int minute,
  });
  Future<void> cancelRecoveryDailyCheckIn();
  Future<void> scheduleRecoveryMotivationSlots({
    required int intervalHours,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int quietStartHour,
    required int quietEndHour,
    DateTime? now,
  });
  Future<void> cancelRecoveryMotivationSlots();
  Future<void> cancelAllRecoveryReminders();
}

class NotificationRecoveryReminders implements RecoveryReminderNotifications {
  NotificationRecoveryReminders([NotificationService? service])
      : _service = service ?? NotificationService();

  final NotificationService _service;

  @override
  Future<bool> requestPermissions() => _service.requestPermissions();

  @override
  Future<bool?> notificationsEnabled() => _service.notificationsEnabled();

  @override
  Future<void> scheduleRecoveryDailyCheckIn({
    required int hour,
    required int minute,
  }) =>
      _service.scheduleRecoveryDailyCheckIn(hour: hour, minute: minute);

  @override
  Future<void> cancelRecoveryDailyCheckIn() =>
      _service.cancelRecoveryDailyCheckIn();

  @override
  Future<void> scheduleRecoveryMotivationSlots({
    required int intervalHours,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int quietStartHour,
    required int quietEndHour,
    DateTime? now,
  }) =>
      _service.scheduleRecoveryMotivationSlots(
        intervalHours: intervalHours,
        startHour: startHour,
        startMinute: startMinute,
        endHour: endHour,
        endMinute: endMinute,
        quietStartHour: quietStartHour,
        quietEndHour: quietEndHour,
        now: now,
      );

  @override
  Future<void> cancelRecoveryMotivationSlots() =>
      _service.cancelRecoveryMotivationSlots();

  @override
  Future<void> cancelAllRecoveryReminders() =>
      _service.cancelAllRecoveryReminders();
}