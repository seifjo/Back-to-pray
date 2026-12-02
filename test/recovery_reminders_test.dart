import 'package:back_to_prayer/core/services/recovery_reminder_notifications.dart';
import 'package:back_to_prayer/core/services/recovery_reminder_planner.dart';
import 'package:back_to_prayer/models/active_journey.dart';
import 'package:back_to_prayer/providers/journey_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRecoveryNotifications implements RecoveryReminderNotifications {
  int dailyCheckInSchedules = 0;
  int motivationSchedules = 0;
  int cancelAllCount = 0;
  bool permissionGranted = true;

  @override
  Future<bool> requestPermissions() async => permissionGranted;

  @override
  Future<bool?> notificationsEnabled() async => permissionGranted;

  @override
  Future<void> scheduleRecoveryDailyCheckIn({
    required int hour,
    required int minute,
  }) async {
    dailyCheckInSchedules++;
  }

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
  }) async {
    motivationSchedules++;
  }

  @override
  Future<void> cancelAllRecoveryReminders() async {
    cancelAllCount++;
  }

  @override
  Future<void> cancelRecoveryDailyCheckIn() async {}

  @override
  Future<void> cancelRecoveryMotivationSlots() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RecoveryReminderPlanner', () {
    test('quiet hours span midnight', () {
      expect(
        RecoveryReminderPlanner.isInQuietHours(
          DateTime(2026, 3, 1, 23),
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isTrue,
      );
      expect(
        RecoveryReminderPlanner.isInQuietHours(
          DateTime(2026, 3, 1, 6),
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isTrue,
      );
      expect(
        RecoveryReminderPlanner.isInQuietHours(
          DateTime(2026, 3, 1, 12),
          quietStartHour: 22,
          quietEndHour: 7,
        ),
        isFalse,
      );
    });

    test('motivation slots respect interval and window', () {
      final now = DateTime(2026, 3, 1, 10, 0);
      final slots = RecoveryReminderPlanner.planMotivationSlots(
        now: now,
        intervalHours: 2,
        startHour: 9,
        startMinute: 0,
        endHour: 17,
        endMinute: 0,
        quietStartHour: 22,
        quietEndHour: 7,
        maxSlots: 4,
      );
      expect(slots.length, 4);
      expect(slots.first.isAfter(now), isTrue);
      for (final slot in slots) {
        expect(
          RecoveryReminderPlanner.isWithinActiveWindow(
            slot,
            startHour: 9,
            startMinute: 0,
            endHour: 17,
            endMinute: 0,
          ),
          isTrue,
        );
        expect(
          RecoveryReminderPlanner.isInQuietHours(
            slot,
            quietStartHour: 22,
            quietEndHour: 7,
          ),
          isFalse,
        );
      }
      for (var i = 1; i < slots.length; i++) {
        final gap = slots[i].difference(slots[i - 1]).inHours;
        expect(gap, greaterThanOrEqualTo(2));
      }
    });

    test('motivation notification ids stay in band', () {
      for (var i = 0; i < 20; i++) {
        final id = RecoveryReminderPlanner.motivationNotificationId(i);
        expect(id, inInclusiveRange(4200, 4299));
      }
    });
  });

  group('ActiveJourney stats', () {
    test('missing check-ins are not counted as failures', () {
      final journey = ActiveJourney(
        journeyId: 'test',
        startDate: DateTime(2026, 1, 1),
        checkIns: [
          JourneyCheckIn(
            date: DateTime(2026, 1, 1),
            wasSuccessful: true,
          ),
          JourneyCheckIn(
            date: DateTime(2026, 1, 3),
            wasSuccessful: false,
          ),
        ],
      );
      expect(journey.successfulDays, 1);
      expect(journey.difficultDays, 1);
      expect(
        journey.unrecordedDays(DateTime(2026, 1, 4)),
        2,
      );
      expect(journey.bestStreak, 1);
    });

    test('reminder prefs roundtrip in json', () {
      final original = ActiveJourney(
        journeyId: 'recovery_30',
        startDate: DateTime(2026, 2, 1),
        motivationRemindersEnabled: true,
        motivationIntervalHours: 2,
        dailyCheckInEnabled: true,
        dailyCheckInHour: 21,
        dailyCheckInMinute: 30,
        quietHoursStartHour: 23,
        quietHoursEndHour: 6,
      );
      final restored = ActiveJourney.fromJson(original.toJson());
      expect(restored.motivationRemindersEnabled, isTrue);
      expect(restored.motivationIntervalHours, 2);
      expect(restored.dailyCheckInHour, 21);
      expect(restored.quietHoursStartHour, 23);
    });

    test('legacy json without reminder fields uses defaults', () {
      final restored = ActiveJourney.fromJson({
        'journeyId': 'x',
        'startDate': '2026-01-01T00:00:00.000',
        'status': 'JourneyStatus.active',
        'checkIns': [],
      });
      expect(restored.motivationRemindersEnabled, isFalse);
      expect(restored.motivationIntervalHours, 3);
      expect(restored.quietHoursEndHour, 7);
    });

    test('check-in optional fields roundtrip', () {
      final checkIn = JourneyCheckIn(
        date: DateTime(2026, 1, 1),
        wasSuccessful: true,
        challenges: 'stress',
        triggers: 'late night',
      );
      final decoded = JourneyCheckIn.fromJson(checkIn.toJson());
      expect(decoded.challenges, 'stress');
      expect(decoded.triggers, 'late night');
    });
  });

  group('JourneyProvider reminders', () {
    test('pause cancels recovery reminders', () async {
      final notifications = _FakeRecoveryNotifications();
      final provider = JourneyProvider(
        notifications: notifications,
        clock: () => DateTime(2026, 4, 10, 12),
      );
      await Future<void>.delayed(Duration.zero);
      await provider.startJourney('recovery_30');
      await provider.updateReminderSettings(
        dailyCheckInEnabled: true,
        motivationRemindersEnabled: true,
      );
      expect(notifications.dailyCheckInSchedules, greaterThan(0));
      expect(notifications.motivationSchedules, greaterThan(0));

      await provider.pauseJourney();
      expect(notifications.cancelAllCount, greaterThan(0));
    });

    test('success rate ignores unrecorded days', () async {
      final provider = JourneyProvider(
        clock: () => DateTime(2026, 5, 5, 10),
      );
      await Future<void>.delayed(Duration.zero);
      await provider.startJourney('recovery_30');
      await provider.logDailyCommitment();
      await provider.logRelapse();
      expect(provider.getSuccessRate(), 50);
    });
  });
}