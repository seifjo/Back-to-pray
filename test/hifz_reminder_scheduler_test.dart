import 'dart:async';

import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_reminder_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeGateway implements HifzReminderGateway {
  final scheduled = <int>[];
  final occurrences = <HifzReminderOccurrence>[];
  final cancelled = <int>[];
  final titles = <String>[];
  final bodies = <String>[];
  final events = <String>[];
  bool granted = true;
  bool exactScheduling = true;
  int permissionRequests = 0;
  Set<int> failingSchedules = {};
  bool failCancellation = false;

  @override
  Future<void> ensureReady() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<bool> schedule(
    HifzReminderOccurrence occurrence, {
    required String title,
    required String body,
  }) async {
    events.add('schedule:${occurrence.id}');
    if (failingSchedules.contains(occurrence.id)) {
      throw StateError('schedule failed');
    }
    occurrences.add(occurrence);
    scheduled.add(occurrence.id);
    titles.add(title);
    bodies.add(body);
    return exactScheduling;
  }

  @override
  Future<void> cancel(int id) async {
    events.add('cancel:$id');
    if (failCancellation) throw StateError('cancel failed');
    cancelled.add(id);
  }
}

class _ControlledScheduler extends HifzReminderScheduler {
  _ControlledScheduler() : super(gateway: FakeGateway());

  final firstStarted = Completer<void>();
  final releaseFirst = Completer<void>();
  final completed = <int>[];
  int calls = 0;
  int active = 0;
  int maxActive = 0;

  @override
  Future<HifzReminderSyncResult> sync(
    HifzReminderPreferences preferences,
  ) async {
    final call = ++calls;
    active++;
    if (active > maxActive) maxActive = active;
    try {
      if (call == 1) {
        firstStarted.complete();
        await releaseFirst.future;
      }
      completed.add(call);
      return HifzReminderSyncResult(
        permissionGranted: true,
        scheduledCount: call,
        usedInexactAlarms: false,
      );
    } finally {
      active--;
    }
  }
}

class _FakeRecordingFiles extends HifzRecordingFiles {
  int deleteAllCalls = 0;

  @override
  Future<void> deleteAll() async {
    deleteAllCalls++;
  }
}

class _FailingSaveRepository extends HifzRepository {
  @override
  Future<void> save(HifzState state) async {
    throw const HifzStorageException('save failed');
  }
}

const _enabledMemorization = HifzReminderPreferences(
  memorizationEnabled: true,
  revisionEnabled: false,
  memorizationTimeMinutes: 120,
  revisionTimeMinutes: 180,
  activeDays: [7],
  quietStartMinutes: 1320,
  quietEndMinutes: 420,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'sync cancels all old Hifz IDs before scheduling replacements',
    () async {
      final gateway = FakeGateway();
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final result = await scheduler.sync(_enabledMemorization);

      expect(
        gateway.cancelled,
        List<int>.generate(14, (index) => 4700 + index),
      );
      expect(gateway.events.take(14), everyElement(startsWith('cancel:')));
      expect(gateway.events.skip(14), everyElement(startsWith('schedule:')));
      expect(gateway.scheduled, [4706]);
      expect(result.scheduledCount, 1);
      expect(result.usedInexactAlarms, isFalse);
      expect(result.permissionGranted, isTrue);
      expect(result.error, isNull);
      expect(scheduler.lastResult, same(result));
    },
  );

  test(
    'gateway receives a quiet-hour occurrence anchored to the selected weekday',
    () async {
      final gateway = FakeGateway();
      final scheduler = HifzReminderScheduler(
        gateway: gateway,
        clock: () => DateTime(2026, 11, 30, 22, 30),
      );

      await scheduler.sync(
        const HifzReminderPreferences(
          memorizationEnabled: true,
          revisionEnabled: false,
          memorizationTimeMinutes: 1380,
          activeDays: [1],
          quietStartMinutes: 1320,
          quietEndMinutes: 420,
        ),
      );

      expect(gateway.occurrences.single.when, DateTime(2026, 12, 7, 21, 59));
      expect(gateway.occurrences.single.when.weekday, 1);
    },
  );

  test('inexact alarm fallback is reported to settings', () async {
    final gateway = FakeGateway()..exactScheduling = false;
    final scheduler = HifzReminderScheduler(gateway: gateway);
    final result = await scheduler.sync(_enabledMemorization);

    expect(result.usedInexactAlarms, isTrue);
    expect(result.scheduledCount, 1);
  });

  test(
    'permission denial schedules nothing after cancelling old reminders',
    () async {
      final gateway = FakeGateway()..granted = false;
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final result = await scheduler.sync(_enabledMemorization);

      expect(gateway.cancelled, hasLength(14));
      expect(gateway.scheduled, isEmpty);
      expect(result.permissionGranted, isFalse);
      expect(result.scheduledCount, 0);
      expect(result.error, isNull);
    },
  );

  test(
    'disabled reminders cancel old IDs without requesting permission',
    () async {
      final gateway = FakeGateway();
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final result = await scheduler.sync(
        const HifzReminderPreferences(
          memorizationEnabled: false,
          revisionEnabled: false,
        ),
      );

      expect(gateway.cancelled, hasLength(14));
      expect(gateway.permissionRequests, 0);
      expect(gateway.scheduled, isEmpty);
      expect(result.permissionGranted, isTrue);
      expect(result.scheduledCount, 0);
    },
  );

  test('localized encouraging copy is sent to the gateway', () async {
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});
    final englishGateway = FakeGateway();
    await HifzReminderScheduler(
      gateway: englishGateway,
    ).sync(_enabledMemorization);
    expect(englishGateway.titles.single, 'Quran memorization reminder');
    expect(
      englishGateway.bodies.single,
      'A short, focused session can keep your memorization moving.',
    );

    SharedPreferences.setMockInitialValues({'app_locale': 'ar'});
    final arabicGateway = FakeGateway();
    await HifzReminderScheduler(
      gateway: arabicGateway,
    ).sync(_enabledMemorization);
    expect(arabicGateway.titles.single, 'تذكير حفظ القرآن');
    expect(
      arabicGateway.bodies.single,
      'جلسة قصيرة ومركّزة يمكن أن تحافظ على استمرار حفظك.',
    );
  });

  test(
    'one schedule failure is reported while other occurrences continue',
    () async {
      final gateway = FakeGateway()..failingSchedules = {4706};
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final result = await scheduler.sync(
        _enabledMemorization.copyWith(activeDays: [6, 7]),
      );

      expect(gateway.scheduled, [4705]);
      expect(result.scheduledCount, 1);
      expect(result.error, contains('schedule failed'));
    },
  );

  test(
    'cancellation failure is surfaced without preventing rescheduling',
    () async {
      final gateway = FakeGateway()..failCancellation = true;
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final result = await scheduler.sync(_enabledMemorization);

      expect(gateway.scheduled, [4706]);
      expect(result.scheduledCount, 1);
      expect(result.error, contains('cancel failed'));
    },
  );

  test(
    'provider persists preferences even when permission is denied',
    () async {
      final gateway = FakeGateway()..granted = false;
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final repository = HifzRepository(storageKey: 'hifz-reminder-provider');
      final provider = HifzProvider(
        repository: repository,
        reminderScheduler: scheduler,
      );
      addTearDown(provider.dispose);

      await provider.ready;
      await provider.updateReminders(_enabledMemorization);

      expect((await repository.load()).reminders, _enabledMemorization);
      expect(provider.reminderStatus?.permissionGranted, isFalse);
      expect(provider.reminderStatus?.scheduledCount, 0);
    },
  );

  test(
    'provider keeps saved preferences when notification scheduling fails',
    () async {
      final gateway = FakeGateway()..failingSchedules = {4706};
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final repository = HifzRepository(
        storageKey: 'hifz-reminder-provider-error',
      );
      final provider = HifzProvider(
        repository: repository,
        reminderScheduler: scheduler,
      );
      addTearDown(provider.dispose);

      await provider.ready;
      await provider.updateReminders(_enabledMemorization);

      expect((await repository.load()).reminders, _enabledMemorization);
      expect(provider.reminderStatus?.error, contains('schedule failed'));
      expect(provider.error, isNull);
    },
  );

  test(
    'clear-all waits for an in-flight reminder sync before cancelling',
    () async {
      final scheduler = _ControlledScheduler();
      final repository = HifzRepository(
        storageKey: 'hifz-reminder-provider-clear-race',
      );
      final recordingFiles = _FakeRecordingFiles();
      final events = <String>[];
      final provider = HifzProvider(
        repository: repository,
        recordingFiles: recordingFiles,
        reminderScheduler: scheduler,
        cancelReminders: () async {
          events.add('cancel');
        },
      );
      addTearDown(provider.dispose);

      await provider.ready;
      final update = provider.updateReminders(_enabledMemorization);
      await scheduler.firstStarted.future;
      final clear = provider.clearAllHifzData();
      await Future<void>.delayed(Duration.zero);
      final eventsBeforeRelease = List<String>.of(events);
      final remindersBeforeRelease = (await repository.load()).reminders;

      scheduler.releaseFirst.complete();
      await Future.wait([update, clear]);

      expect(eventsBeforeRelease, isEmpty);
      expect(remindersBeforeRelease, _enabledMemorization);
      expect(events, ['cancel']);
      expect(recordingFiles.deleteAllCalls, 1);
      expect(
        (await repository.load()).reminders,
        const HifzReminderPreferences(),
      );
      expect(provider.reminderStatus, isNull);
    },
  );

  test(
    'rapid reminder updates serialize sync and publish the newest status',
    () async {
      final scheduler = _ControlledScheduler();
      final repository = HifzRepository(
        storageKey: 'hifz-reminder-provider-rapid-updates',
      );
      final provider = HifzProvider(
        repository: repository,
        recordingFiles: _FakeRecordingFiles(),
        reminderScheduler: scheduler,
      );
      addTearDown(provider.dispose);
      final newest = _enabledMemorization.copyWith(
        memorizationTimeMinutes: 180,
      );

      await provider.ready;
      final first = provider.updateReminders(_enabledMemorization);
      await scheduler.firstStarted.future;
      final second = provider.updateReminders(newest);
      await Future<void>.delayed(Duration.zero);
      final maxActiveBeforeRelease = scheduler.maxActive;

      scheduler.releaseFirst.complete();
      await Future.wait([first, second]);

      expect(maxActiveBeforeRelease, 1);
      expect(scheduler.maxActive, 1);
      expect(scheduler.completed, [1, 2]);
      expect((await repository.load()).reminders, newest);
      expect(provider.reminderStatus?.scheduledCount, 2);
    },
  );

  test(
    'provider does not schedule reminders when saving preferences fails',
    () async {
      final gateway = FakeGateway();
      final scheduler = HifzReminderScheduler(gateway: gateway);
      final provider = HifzProvider(
        repository: _FailingSaveRepository(),
        reminderScheduler: scheduler,
      );
      addTearDown(provider.dispose);

      await provider.ready;
      await expectLater(
        provider.updateReminders(_enabledMemorization),
        throwsA(
          isA<HifzStorageException>().having(
            (error) => error.message,
            'message',
            contains('save failed'),
          ),
        ),
      );
      expect(gateway.permissionRequests, 0);
      expect(gateway.scheduled, isEmpty);
      expect(provider.reminderStatus, isNull);
    },
  );
}
