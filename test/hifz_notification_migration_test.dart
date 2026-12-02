import 'package:back_to_prayer/core/services/notification_service.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_reminder_scheduler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    NotificationService().resetForTest();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('readiness waiters retain their own attempt outcome', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    var failCancellation = true;

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'cancel':
          final id = (call.arguments as Map)['id'] as int;
          if (failCancellation && id == 4700) {
            throw PlatformException(code: 'cancel_failed');
          }
          return null;
        default:
          throw StateError('Unexpected notification call: ${call.method}');
      }
    });

    final service = NotificationService();
    final firstWaiter = service.ensureReady();
    final secondWaiter = service.ensureReady();

    final firstResult = await firstWaiter;
    expect(firstResult.succeeded, isFalse);
    expect(firstResult.error, contains('cancel_failed'));

    failCancellation = false;
    final retryResult = await service.ensureReady();
    final secondResult = await secondWaiter;

    expect(retryResult.succeeded, isTrue);
    expect(retryResult.error, isNull);
    expect(secondResult.succeeded, isFalse);
    expect(secondResult.error, contains('cancel_failed'));
  });

  test(
    'failed legacy cancellation is reported and retried on next initialize',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      SharedPreferences.setMockInitialValues({});
      final cancellations = <int>[];
      final scheduled = <int>[];
      var failCancellation = true;

      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'requestNotificationsPermission':
          case 'requestExactAlarmsPermission':
            return true;
          case 'cancel':
            final id = (call.arguments as Map)['id'] as int;
            cancellations.add(id);
            if (failCancellation && id == 4700) {
              throw PlatformException(code: 'cancel_failed');
            }
            return null;
          case 'zonedSchedule':
            scheduled.add((call.arguments as Map)['id'] as int);
            return null;
          default:
            throw StateError('Unexpected notification call: ${call.method}');
        }
      });

      final service = NotificationService();
      await service.initialize();
      final storedPreferences = await SharedPreferences.getInstance();

      expect(service.initializationError, contains('cancel_failed'));
      expect(
        storedPreferences.getBool('worship_reminder_collision_migration_v1'),
        isNull,
      );
      expect(cancellations, List<int>.generate(16, (index) => 4700 + index));

      final scheduler = HifzReminderScheduler(
        gateway: NotificationServiceHifzReminderGateway(service: service),
      );
      const preferences = HifzReminderPreferences(
        memorizationEnabled: true,
        activeDays: [1, 2, 3, 4, 5, 6, 7],
        quietStartMinutes: 0,
        quietEndMinutes: 0,
      );
      final blocked = await scheduler.sync(preferences);

      expect(blocked.permissionGranted, isFalse);
      expect(blocked.scheduledCount, 0);
      expect(blocked.error, contains('cancel_failed'));
      expect(scheduled, isEmpty);
      expect(cancellations, [
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(16, (index) => 4700 + index),
      ]);

      failCancellation = false;
      await service.initialize();

      expect(service.initializationError, isNull);
      expect(
        storedPreferences.getBool('worship_reminder_collision_migration_v1'),
        isTrue,
      );
      expect(cancellations, [
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(16, (index) => 4700 + index),
      ]);

      final synchronized = await scheduler.sync(preferences);

      expect(synchronized.permissionGranted, isTrue);
      expect(synchronized.scheduledCount, greaterThan(0));
      expect(synchronized.error, isNull);
      expect(scheduled, isNotEmpty);
      expect(cancellations, [
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(16, (index) => 4700 + index),
        ...List<int>.generate(14, (index) => 4700 + index),
      ]);
    },
  );
}
