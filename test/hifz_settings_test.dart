import 'dart:async';

import 'package:back_to_prayer/core/theme/app_theme.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_recording_files.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_reminder_planner.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_onboarding_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_settings_screen.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_reminder_scheduler.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/hifz_recording_test_fakes.dart';

const _storageKey = 'alnoor_hifz_state_v1';

Widget _app(
  HifzProvider provider,
  HifzRecordingController controller, {
  String language = 'en',
  bool embedded = false,
}) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      home: embedded
          ? HifzFeatureScreen(recordingController: controller)
          : HifzSettingsScreen(recordingController: controller),
    ),
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<HifzProvider> _seed({
  HifzRepository? repository,
  HifzRecordingFiles? recordingFiles,
  HifzReminderScheduler? reminderScheduler,
  Future<void> Function()? cancelReminders,
  HifzReminderPreferences reminders = const HifzReminderPreferences(),
  Map<String, Object> initialPreferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final store = repository ?? HifzRepository();
  await store.save(
    (await store.load()).copyWith(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      reminders: reminders,
    ),
  );
  final provider = HifzProvider(
    repository: store,
    recordingFiles: recordingFiles,
    reminderScheduler: reminderScheduler,
    cancelReminders: cancelReminders,
  );
  await provider.ready;
  return provider;
}

class _Gateway implements HifzReminderGateway {
  @override
  Future<void> ensureReady() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<bool> schedule(
    HifzReminderOccurrence occurrence, {
    required String title,
    required String body,
  }) async => true;

  @override
  Future<void> cancel(int id) async {}
}

class _Scheduler extends HifzReminderScheduler {
  _Scheduler() : super(gateway: _Gateway());

  HifzReminderSyncResult result = const HifzReminderSyncResult(
    permissionGranted: true,
    scheduledCount: 12,
    usedInexactAlarms: false,
  );
  int calls = 0;
  HifzReminderPreferences? lastPreferences;

  @override
  Future<HifzReminderSyncResult> sync(
    HifzReminderPreferences preferences,
  ) async {
    calls++;
    lastPreferences = preferences;
    return result;
  }
}

class _ClearTrackingRepository extends HifzRepository {
  final cleared = Completer<void>();

  @override
  Future<void> clear() async {
    await super.clear();
    if (!cleared.isCompleted) cleared.complete();
  }
}

class _FailingClearRepository extends HifzRepository {
  @override
  Future<void> clear() async => throw StateError('clear failed');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('clear-all does nothing until explicit confirmation', (
    tester,
  ) async {
    final repository = HifzRepository();
    final provider = await _seed(repository: repository);
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);
    await controller.selectRange(QuranRange.surah(112));

    await tester.pumpWidget(_app(provider, controller));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('hifz-clear-all')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(provider.state.profile, isNotNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(provider.state.profile, isNotNull);
    expect(controller.selectedRange, QuranRange.surah(112));
    expect(
      (await SharedPreferences.getInstance()).containsKey(_storageKey),
      isTrue,
    );
  });

  testWidgets(
    'confirmed clear-all removes local Hifz data, resets controller, and reveals onboarding',
    (tester) async {
      var cancelCalls = 0;
      final repository = _ClearTrackingRepository();
      final files = HifzTestFiles();
      final provider = await _seed(
        repository: repository,
        recordingFiles: files,
        cancelReminders: () async => cancelCalls++,
        initialPreferences: const {'unrelated': 'keep'},
      );
      addTearDown(provider.dispose);
      final recorder = HifzTestRecorder();
      final playback = HifzTestPlayback();
      final controller = createHifzTestController(
        provider,
        recorder: recorder,
        playback: playback,
        files: files,
      );
      addTearDown(controller.dispose);
      await controller.openRecording(
        RecitationRecording(
          id: 'rec-1',
          surah: 112,
          startAyah: 1,
          endAyah: 1,
          durationMs: 1000,
          createdAt: DateTime.utc(2026, 11, 29),
          relativePath: 'rec-1.m4a',
          evaluationStatus: HifzRecognitionStatus.unavailable,
        ),
      );

      await tester.pumpWidget(_app(provider, controller, embedded: true));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('hifz-open-settings')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('hifz-clear-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hifz-confirm-clear')));
      await tester.pump();
      await repository.cleared.future;
      await tester.pumpAndSettle();

      expect(cancelCalls, 1);
      expect(files.deleteAllCalls, 1);
      expect(provider.state.profile, isNull);
      expect(provider.needsOnboarding, isTrue);
      expect(controller.selectedRange, isNull);
      expect(controller.currentRecording, isNull);
      expect(controller.state, HifzRecorderState.idle);
      expect(recorder.disposeCalls, 0);
      expect(playback.disposeCalls, 0);
      expect(find.byType(HifzOnboardingScreen), findsOneWidget);
      expect(find.byType(HifzSettingsScreen), findsNothing);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.containsKey(_storageKey), isFalse);
      expect(preferences.getString('unrelated'), 'keep');
    },
  );

  testWidgets('clear-all is blocked during active recording', (tester) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);
    await controller.selectRange(QuranRange.surah(112));
    await controller.start();

    await tester.pumpWidget(_app(provider, controller));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('hifz-clear-all')));
    await tester.pump();

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text(
        'Stop and save or discard the current recording before deleting Hifz data.',
      ),
      findsOneWidget,
    );
    expect(provider.state.profile, isNotNull);
    expect(controller.selectedRange, QuranRange.surah(112));
    await controller.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('clear-all failure is surfaced without claiming success', (
    tester,
  ) async {
    final repository = _FailingClearRepository();
    final provider = await _seed(
      repository: repository,
      recordingFiles: HifzTestFiles(),
      cancelReminders: () async {},
    );
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);
    await controller.selectRange(QuranRange.surah(112));

    await tester.pumpWidget(_app(provider, controller));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('hifz-clear-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hifz-confirm-clear')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('could not be fully deleted'), findsOneWidget);
    expect(find.byType(HifzSettingsScreen), findsOneWidget);
    expect(provider.state.profile, isNotNull);
    expect(controller.selectedRange, QuranRange.surah(112));
  });

  testWidgets('reminder edits persist and all sync statuses are honest', (
    tester,
  ) async {
    final scheduler = _Scheduler();
    final provider = await _seed(
      reminderScheduler: scheduler,
      reminders: const HifzReminderPreferences(
        quietStartMinutes: 1350,
        quietEndMinutes: 375,
      ),
    );
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(provider, controller));
    await tester.pumpAndSettle();
    expect(find.text('10:30 PM'), findsOneWidget);
    expect(find.text('6:15 AM'), findsOneWidget);

    await _tap(
      tester,
      find.byKey(const Key('hifz-memorization-reminder-switch')),
    );
    await tester.pump();
    await _tap(tester, find.byKey(const Key('hifz-revision-reminder-switch')));
    await tester.pump();
    await _tap(tester, find.byKey(const Key('hifz-reminder-day-7')));
    await tester.pump();
    expect(provider.state.reminders.memorizationEnabled, isFalse);
    expect(provider.state.reminders.revisionEnabled, isFalse);

    for (final key in const [
      'hifz-memorization-reminder-time',
      'hifz-revision-reminder-time',
      'hifz-quiet-hours-start',
      'hifz-quiet-hours-end',
    ]) {
      await _tap(tester, find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await _tap(tester, find.byKey(const Key('hifz-save-reminders')));
    await tester.pumpAndSettle();
    expect(scheduler.calls, 1);
    expect(scheduler.lastPreferences?.memorizationEnabled, isTrue);
    expect(scheduler.lastPreferences?.revisionEnabled, isTrue);
    expect(scheduler.lastPreferences?.activeDays, [1, 2, 3, 4, 5, 7]);
    expect(scheduler.lastPreferences?.quietStartMinutes, 1350);
    expect(scheduler.lastPreferences?.quietEndMinutes, 375);
    expect(provider.state.reminders.memorizationEnabled, isTrue);
    expect(find.text('12 reminders scheduled'), findsOneWidget);

    scheduler.result = const HifzReminderSyncResult(
      permissionGranted: true,
      scheduledCount: 12,
      usedInexactAlarms: true,
    );
    await _tap(tester, find.byKey(const Key('hifz-save-reminders')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('reminder times may be approximate'),
      findsOneWidget,
    );

    scheduler.result = const HifzReminderSyncResult(
      permissionGranted: false,
      scheduledCount: 0,
      usedInexactAlarms: false,
    );
    await _tap(tester, find.byKey(const Key('hifz-save-reminders')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Notification permission is off'),
      findsOneWidget,
    );

    scheduler.result = const HifzReminderSyncResult(
      permissionGranted: true,
      scheduledCount: 0,
      usedInexactAlarms: false,
    );
    await _tap(tester, find.byKey(const Key('hifz-save-reminders')));
    await tester.pumpAndSettle();
    expect(find.text('No reminders are scheduled.'), findsOneWidget);

    scheduler.result = const HifzReminderSyncResult(
      permissionGranted: false,
      scheduledCount: 0,
      usedInexactAlarms: false,
      error: 'sync failed',
    );
    await _tap(tester, find.byKey(const Key('hifz-save-reminders')));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be synchronized'), findsOneWidget);
  });

  testWidgets('setup editing reopens the six-step editor with saved answers', (
    tester,
  ) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(_app(provider, controller));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('hifz-open-setup-editor')));
    await tester.pumpAndSettle();

    final editor = tester.widget<HifzOnboardingScreen>(
      find.byType(HifzOnboardingScreen),
    );
    expect(editor.isEditor, isTrue);
    expect(find.text('Step 1 of 6'), findsOneWidget);
    final nameField = tester.widget<TextField>(find.byType(TextField).first);
    expect(nameField.controller?.text, 'Saif');
  });

  for (final language in ['en', 'ar']) {
    testWidgets('$language settings render without missing localization keys', (
      tester,
    ) async {
      final provider = await _seed();
      addTearDown(provider.dispose);
      final controller = createHifzTestController(provider);
      addTearDown(controller.dispose);

      await tester.pumpWidget(_app(provider, controller, language: language));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text(language == 'ar' ? 'إعدادات الحفظ' : 'Hifz settings'),
        findsOneWidget,
      );
      final privacyCopy = find.textContaining(
        language == 'ar'
            ? 'يُستخدم الميكروفون فقط'
            : 'The microphone is used only',
      );
      await tester.scrollUntilVisible(
        privacyCopy,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(privacyCopy, findsOneWidget);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.data, isNot(matches(r'^hifz[A-Z]')));
      }
      final direction = Directionality.of(
        tester.element(find.byType(HifzSettingsScreen)),
      );
      expect(
        direction,
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    });
  }
}
