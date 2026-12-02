import 'dart:async';

import 'package:back_to_prayer/core/theme/app_theme.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_recording_controller.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_daily_plan_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_home_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_recitation_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_session_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_shell.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recorder_service.dart';
import 'package:back_to_prayer/features/hifz/widgets/hifz_range_picker.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/hifz_recording_test_fakes.dart';

Widget _app(HifzProvider provider, Widget home) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      home: home,
    ),
  );
}

Widget _hubApp(HifzProvider provider, HifzRecordingController controller) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      HifzFeatureScreen(recordingController: controller),
                ),
              ),
              child: const Text('Open Hifz'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<HifzProvider> _seed({
  MemorizationSelections selections = const MemorizationSelections(),
  HifzGoal? goal,
  List<HifzDailyTask> tasks = const [],
  List<VerseMastery> mastery = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final repository = HifzRepository();
  final now = DateTime.now();
  await repository.save(
    (await repository.load()).copyWith(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: goal,
      selections: selections,
      tasks: tasks,
      plans: [
        if (tasks.isNotEmpty)
          HifzPlan(
            id: tasks.first.planId,
            version: 1,
            generatedAt: now,
            startDate: now,
            dailyMinutes: 20,
            tasks: tasks,
          ),
      ],
      mastery: mastery,
    ),
  );
  final provider = HifzProvider(repository: repository);
  await provider.ready;
  return provider;
}

HifzDailyTask _todayTask() => HifzDailyTask(
  id: 'today-task',
  planId: 'today-plan',
  date: DateTime.now(),
  type: HifzTaskType.newMemorization,
  range: QuranRange.surah(112),
  estimatedSeconds: 180,
  status: HifzTaskStatus.pending,
);

Future<void> _tapDestination(WidgetTester tester, IconData icon) async {
  final indexes = <IconData, int>{
    Icons.home_rounded: 0,
    Icons.today_rounded: 1,
    Icons.mic_rounded: 2,
    Icons.replay_rounded: 3,
    Icons.insights_rounded: 4,
  };
  await tester.tap(find.byType(NavigationDestination).at(indexes[icon]!));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('five destinations preserve tab state in one IndexedStack', (
    tester,
  ) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();

    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.selectedIndex, 0);
    expect(navigation.destinations, hasLength(5));
    expect(
      navigation.destinations.whereType<NavigationDestination>().map(
        (destination) => destination.label,
      ),
      [
        'Home',
        "Today's plan",
        'Private recitation',
        'Spaced revision',
        'Progress dashboard',
      ],
    );
    final stack = tester.widget<IndexedStack>(
      find.byKey(const Key('hifz-tab-stack')),
    );
    expect(stack.children, hasLength(5));

    final dailyState = tester.state(
      find.byType(HifzDailyPlanScreen, skipOffstage: false),
    );
    await _tapDestination(tester, Icons.today_rounded);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(
      tester.state(find.byType(HifzDailyPlanScreen, skipOffstage: false)),
      same(dailyState),
    );

    for (final entry in <IconData, int>{
      Icons.mic_rounded: 2,
      Icons.replay_rounded: 3,
      Icons.insights_rounded: 4,
      Icons.home_rounded: 0,
    }.entries) {
      await _tapDestination(tester, entry.key);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        entry.value,
      );
    }
    expect(
      tester.state(find.byType(HifzDailyPlanScreen, skipOffstage: false)),
      same(dailyState),
    );
  });

  testWidgets('standalone shell creates a reusable fallback controller', (
    tester,
  ) async {
    const range = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 4),
    );
    final provider = await _seed(
      selections: const MemorizationSelections(memorized: [range]),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider, const HifzShell()));
    await tester.pumpAndSettle();
    await _tapDestination(tester, Icons.mic_rounded);

    final recitation = tester.widget<HifzRecitationScreen>(
      find.byType(HifzRecitationScreen),
    );
    expect(recitation.controller, isNotNull);
    expect(recitation.initialRange, range);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('recitation uses revise-first range and shared controller', (
    tester,
  ) async {
    const reviseFirst = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );
    final provider = await _seed(
      selections: const MemorizationSelections(
        reviseFirst: [reviseFirst],
        memorized: [
          QuranRange(
            start: QuranRef(surah: 1, ayah: 1),
            end: QuranRef(surah: 7, ayah: 206),
          ),
        ],
      ),
      goal: const HifzGoal(
        id: 'goal',
        targetRanges: [
          QuranRange(
            start: QuranRef(surah: 2, ayah: 1),
            end: QuranRef(surah: 2, ayah: 286),
          ),
        ],
      ),
    );
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzHomeScreen), findsOneWidget);
    await _tapDestination(tester, Icons.mic_rounded);

    final recitation = tester.widget<HifzRecitationScreen>(
      find.byType(HifzRecitationScreen),
    );
    expect(recitation.controller, same(controller));
    expect(recitation.initialRange, reviseFirst);
  });

  testWidgets('daily-plan session route receives the shared controller', (
    tester,
  ) async {
    final provider = await _seed(tasks: [_todayTask()]);
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    await _tapDestination(tester, Icons.today_rounded);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('hifz-task-today-task')),
        matching: find.text('Practice passage'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final session = tester.widget<HifzSessionScreen>(
      find.byType(HifzSessionScreen),
    );
    expect(session.recordingController, same(controller));
  });

  testWidgets(
    'returning to recitation restores the saved range after a session',
    (tester) async {
      const savedRange = QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 1),
      );
      const sessionRange = QuranRange(
        start: QuranRef(surah: 112, ayah: 2),
        end: QuranRef(surah: 112, ayah: 2),
      );
      final task = HifzDailyTask(
        id: 'session-task',
        planId: 'session-plan',
        date: DateTime.now(),
        type: HifzTaskType.newMemorization,
        range: sessionRange,
        estimatedSeconds: 180,
        status: HifzTaskStatus.pending,
      );
      final provider = await _seed(
        selections: const MemorizationSelections(memorized: [savedRange]),
        tasks: [task],
      );
      addTearDown(provider.dispose);
      final controller = createHifzTestController(provider);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _app(provider, HifzShell(recordingController: controller)),
      );
      await tester.pumpAndSettle();
      await _tapDestination(tester, Icons.today_rounded);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('hifz-task-session-task')),
          matching: find.text('Practice passage'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final navigator = Navigator.of(
        tester.element(find.byType(HifzSessionScreen)),
      );
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => HifzRecitationScreen(
              initialRange: sessionRange,
              controller: controller,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.selectedRange, sessionRange);

      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      navigator.pop();
      await tester.pumpAndSettle();
      await _tapDestination(tester, Icons.mic_rounded);

      expect(controller.selectedRange, savedRange);
      final recitation = tester.widget<HifzRecitationScreen>(
        find.byType(HifzRecitationScreen),
      );
      expect(recitation.initialRange, savedRange);
    },
  );

  testWidgets('revision session route receives the shared controller', (
    tester,
  ) async {
    final now = DateTime.now();
    final provider = await _seed(
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 1),
          level: HifzMasteryLevel.memorized,
          nextRevisionDate: now,
        ),
      ],
    );
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    await _tapDestination(tester, Icons.replay_rounded);
    await tester.tap(find.byKey(const Key('hifz-start-revision')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final session = tester.widget<HifzSessionScreen>(
      find.byType(HifzSessionScreen),
    );
    expect(session.recordingController, same(controller));
  });

  testWidgets('home daily-plan action selects the shell tab', (tester) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hifz-open-daily-plan')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(find.byType(HifzDailyPlanScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('recitation without a saved range requires explicit selection', (
    tester,
  ) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final controller = createHifzTestController(provider);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    await _tapDestination(tester, Icons.mic_rounded);

    expect(find.byType(HifzRangePicker), findsOneWidget);
    expect(find.byType(HifzRecitationScreen), findsNothing);
    expect(
      find.textContaining('No saved memorization or goal range'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('hifzRangeAdd')));
    await tester.pumpAndSettle();
    expect(find.byType(HifzRecitationScreen), findsNothing);
    await tester.tap(find.byKey(const Key('hifz-open-recitation-range')));
    await tester.pumpAndSettle();

    final recitation = tester.widget<HifzRecitationScreen>(
      find.byType(HifzRecitationScreen),
    );
    expect(recitation.initialRange, QuranRange.surah(1));
    expect(recitation.controller, same(controller));
  });

  testWidgets('route exit is blocked for active takes and allowed after save', (
    tester,
  ) async {
    final provider = await _seed(
      selections: const MemorizationSelections(
        memorized: [
          QuranRange(
            start: QuranRef(surah: 112, ayah: 1),
            end: QuranRef(surah: 112, ayah: 4),
          ),
        ],
      ),
    );
    addTearDown(provider.dispose);
    final recorder = HifzTestRecorder();
    final controller = createHifzTestController(provider, recorder: recorder);
    addTearDown(controller.dispose);
    const range = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 4),
    );

    await tester.pumpWidget(_hubApp(provider, controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Hifz'));
    await tester.pumpAndSettle();
    expect(find.byType(HifzFeatureScreen), findsOneWidget);

    await controller.selectRange(range);
    await controller.start();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(HifzFeatureScreen), findsOneWidget);

    await controller.pause();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(HifzFeatureScreen), findsOneWidget);

    await controller.resume();
    recorder.stopCompleter = Completer<Duration>();
    final stopping = controller.stop();
    await tester.pump();
    expect(controller.state, HifzRecorderState.stopping);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(HifzFeatureScreen), findsOneWidget);

    recorder.stopCompleter!.complete(const Duration(seconds: 3));
    await stopping;
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HifzFeatureScreen), findsNothing);
    expect(find.text('Open Hifz'), findsOneWidget);
  });

  testWidgets('shell does not dispose an externally supplied controller', (
    tester,
  ) async {
    final provider = await _seed();
    addTearDown(provider.dispose);
    final recorder = HifzTestRecorder();
    final playback = HifzTestPlayback();
    final controller = createHifzTestController(
      provider,
      recorder: recorder,
      playback: playback,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _app(provider, HifzShell(recordingController: controller)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(recorder.disposeCalls, 0);
    expect(playback.disposeCalls, 0);
  });
}
