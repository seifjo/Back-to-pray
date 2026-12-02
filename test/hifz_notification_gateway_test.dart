import 'package:back_to_prayer/core/services/notification_service.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_reminder_scheduler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

  test('legacy worship collision IDs are cancelled only once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    final cancellations = <int>[];

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'requestNotificationsPermission':
        case 'requestExactAlarmsPermission':
          return true;
        case 'cancel':
          cancellations.add((call.arguments as Map)['id'] as int);
          return null;
        default:
          throw StateError('Unexpected notification call: ${call.method}');
      }
    });

    final service = NotificationService();
    await service.initialize();
    await service.initialize();

    expect(cancellations, List<int>.generate(16, (index) => 4700 + index));
    expect(
      (await SharedPreferences.getInstance()).getBool(
        'worship_reminder_collision_migration_v1',
      ),
      isTrue,
    );
  });

  test('initialize requests permissions only once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({
      'worship_reminder_collision_migration_v1': true,
    });
    var permissionRequests = 0;

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'requestNotificationsPermission':
        case 'requestExactAlarmsPermission':
          permissionRequests++;
          return true;
        default:
          throw StateError('Unexpected notification call: ${call.method}');
      }
    });

    final service = NotificationService();
    await Future.wait([
      service.initialize(),
      service.initialize(),
      service.initialize(),
    ]);
    await service.initialize();

    expect(permissionRequests, 2);
  });

  test('disabled Hifz sync does not request notification permission', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({
      'worship_reminder_collision_migration_v1': true,
    });
    var permissionRequests = 0;
    final cancellations = <int>[];

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'requestNotificationsPermission':
        case 'requestExactAlarmsPermission':
          permissionRequests++;
          return true;
        case 'cancel':
          cancellations.add((call.arguments as Map)['id'] as int);
          return null;
        default:
          throw StateError('Unexpected notification call: ${call.method}');
      }
    });

    final scheduler = HifzReminderScheduler(
      gateway: NotificationServiceHifzReminderGateway(),
    );
    final result = await scheduler.sync(const HifzReminderPreferences());

    expect(result.permissionGranted, isTrue);
    expect(result.scheduledCount, 0);
    expect(result.error, isNull);
    expect(permissionRequests, 0);
    expect(cancellations, List<int>.generate(14, (index) => 4700 + index));
  });

  test('Hifz readiness waiters retain their own attempt outcome', () async {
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

    final gateway = NotificationServiceHifzReminderGateway();
    final firstWaiter = gateway.ensureReady();
    final secondWaiter = gateway.ensureReady();
    final secondExpectation = expectLater(
      secondWaiter,
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('cancel_failed'),
        ),
      ),
    );

    await expectLater(
      firstWaiter,
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('cancel_failed'),
        ),
      ),
    );

    failCancellation = false;
    await gateway.ensureReady();
    await secondExpectation;
  });

  test('Hifz Android channel metadata follows the app locale', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    for (final language in ['en', 'ar']) {
      SharedPreferences.setMockInitialValues({
        'app_locale': language,
        'worship_reminder_collision_migration_v1': true,
      });
      Map<String, Object?>? arguments;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
          case 'requestNotificationsPermission':
          case 'requestExactAlarmsPermission':
            return true;
          case 'zonedSchedule':
            arguments = Map<String, Object?>.from(call.arguments as Map);
            return null;
          default:
            throw StateError('Unexpected notification call: ${call.method}');
        }
      });

      await NotificationServiceHifzReminderGateway().schedule(
        HifzReminderOccurrence(
          id: 4700,
          kind: HifzReminderKind.memorization,
          when: DateTime(2026, 12, 7, 8),
          payload: 'hifz_memorization',
        ),
        title: 'Reminder',
        body: 'Body',
      );

      final specifics = arguments?['platformSpecifics'] as Map;
      expect(
        specifics['channelName'],
        language == 'en'
            ? 'Quran memorization and revision'
            : 'حفظ القرآن ومراجعته',
      );
      expect(
        specifics['channelDescription'],
        language == 'en'
            ? 'Optional memorization and revision reminders'
            : 'تذكيرات اختيارية للحفظ والمراجعة',
      );
    }
  });

  test(
    'exact zoned scheduling returns true and forwards reminder details',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      Map<String, Object?>? arguments;

      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'zonedSchedule');
        arguments = Map<String, Object?>.from(call.arguments as Map);
        return null;
      });

      final exact = await NotificationService().scheduleZonedReminder(
        id: 4706,
        title: 'Quran memorization reminder',
        body: 'A short, focused session.',
        when: DateTime.now().add(const Duration(days: 1)),
        channelId: 'hifz_reminders',
        channelName: 'Quran memorization',
        channelDescription: 'Optional memorization reminders',
        payload: 'hifz_memorization',
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );

      expect(exact, isTrue);
      expect(arguments?['id'], 4706);
      expect(arguments?['payload'], 'hifz_memorization');
      expect(
        arguments?['matchDateTimeComponents'],
        DateTimeComponents.dayOfWeekAndTime.index,
      );
      expect(
        (arguments?['platformSpecifics'] as Map)['scheduleMode'],
        AndroidScheduleMode.exactAllowWhileIdle.name,
      );
      expect(
        (arguments?['platformSpecifics'] as Map)['channelId'],
        'hifz_reminders',
      );
    },
  );

  test(
    'inexact fallback returns false after an exact scheduling failure',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final modes = <String>[];

      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'zonedSchedule');
        final arguments = Map<String, Object?>.from(call.arguments as Map);
        final specifics = arguments['platformSpecifics'] as Map;
        final mode = specifics['scheduleMode'] as String;
        modes.add(mode);
        if (mode == AndroidScheduleMode.exactAllowWhileIdle.name) {
          throw PlatformException(code: 'exact_alarm_not_permitted');
        }
        return null;
      });

      final exact = await NotificationService().scheduleZonedReminder(
        id: 4713,
        title: 'Quran revision reminder',
        body: 'Review at a comfortable pace.',
        when: DateTime.now().add(const Duration(days: 1)),
        channelId: 'hifz_reminders',
        channelName: 'Quran memorization',
        channelDescription: 'Optional revision reminders',
      );

      expect(exact, isFalse);
      expect(modes, [
        AndroidScheduleMode.exactAllowWhileIdle.name,
        AndroidScheduleMode.inexactAllowWhileIdle.name,
      ]);
    },
  );

  test(
    'zoned scheduling rethrows when exact and inexact attempts fail',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final modes = <String>[];

      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'zonedSchedule');
        final arguments = Map<String, Object?>.from(call.arguments as Map);
        final specifics = arguments['platformSpecifics'] as Map;
        final mode = specifics['scheduleMode'] as String;
        modes.add(mode);
        throw PlatformException(code: 'schedule_failed');
      });

      await expectLater(
        NotificationService().scheduleZonedReminder(
          id: 4700,
          title: 'Reminder',
          body: 'Body',
          when: DateTime.now().add(const Duration(days: 1)),
          channelId: 'hifz_reminders',
          channelName: 'Quran memorization',
          channelDescription: 'Optional memorization reminders',
        ),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'schedule_failed',
          ),
        ),
      );
      expect(modes, [
        AndroidScheduleMode.exactAllowWhileIdle.name,
        AndroidScheduleMode.inexactAllowWhileIdle.name,
      ]);
    },
  );
}
