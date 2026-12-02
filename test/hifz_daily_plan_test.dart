import 'dart:async';

import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_daily_plan_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_session_screen.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/loaded_hifz_quran_source.dart';

Widget _app(
  HifzProvider provider,
  Widget home, {
  String language = 'en',
  double scale = 1,
}) => ChangeNotifierProvider.value(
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
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  ),
);

class _FailingSource extends HifzQuranSource {
  @override
  Future<List<PlannableAyah>> load(QuranRange range) async =>
      throw StateError('fixture failure');
}

class _DelayedSaveRepository extends HifzRepository {
  final Completer<void> saveGate = Completer<void>();
  int saveCalls = 0;

  @override
  Future<void> save(HifzState state) async {
    saveCalls++;
    await saveGate.future;
    await super.save(state);
  }
}

Future<HifzProvider> _seed(HifzDailyTask task) async {
  final repository = HifzRepository();
  await repository.save(
    (await repository.load()).copyWith(
      profile: const HifzProfile(onboardingCompleted: true),
      goal: HifzGoal(id: 'g', targetRanges: [QuranRange.surah(112)]),
      preferences: const HifzPreferences(portionMode: HifzPortionMode.ayah),
      tasks: [task],
      plans: [
        HifzPlan(
          id: task.planId,
          version: 1,
          generatedAt: task.date,
          startDate: task.date,
          dailyMinutes: 10,
          tasks: [task],
        ),
      ],
    ),
  );
  final provider = HifzProvider(repository: repository);
  await provider.ready;
  return provider;
}

HifzDailyTask _task({DateTime? date}) => HifzDailyTask(
  id: 'practice',
  planId: 'plan',
  date: date ?? DateTime.now(),
  type: HifzTaskType.newMemorization,
  range: QuranRange.surah(112),
  estimatedSeconds: 180,
  status: HifzTaskStatus.pending,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LoadedHifzQuranSource source;
  setUpAll(() async {
    source = LoadedHifzQuranSource(
      await HifzQuranSource().load(QuranRange.surah(112)),
    );
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('daily plan provides a no-plan state', (tester) async {
    final provider = HifzProvider();
    await provider.ready;
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider, const HifzDailyPlanScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('No approved plan'), findsOneWidget);
  });

  testWidgets('daily plan shows today, progress, and weekly workload', (
    tester,
  ) async {
    final provider = await _seed(_task());
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider, const HifzDailyPlanScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hifz-task-practice')), findsOneWidget);
    expect(find.text('0 of 1 tasks completed'), findsOneWidget);
    expect(find.text('Seven-day workload'), findsOneWidget);
  });

  testWidgets('a rest day with an existing plan does not invent tasks', (
    tester,
  ) async {
    final now = DateTime.now();
    final provider = await _seed(
      _task(date: DateTime(now.year, now.month, now.day + 1)),
    );
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider, const HifzDailyPlanScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('No tasks today'), findsOneWidget);
    expect(find.byKey(const Key('hifz-task-practice')), findsNothing);
    expect(find.text('0 of 0 tasks completed'), findsOneWidget);
  });

  testWidgets(
    'practice loads canonical text, hides it, and gates completion at final ayah',
    (tester) async {
      final task = _task();
      final provider = await _seed(task);
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        _app(provider, HifzSessionScreen(task: task, quranSource: source)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hifz-canonical-text')), findsOneWidget);
      final complete = find.byKey(const Key('hifz-complete-task'));
      await tester.scrollUntilVisible(complete, 200);
      expect(tester.widget<FilledButton>(complete).onPressed, isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('hifz-toggle-text')),
        -200,
      );
      await tester.tap(find.byKey(const Key('hifz-toggle-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hifz-canonical-text')), findsNothing);
      expect(find.textContaining('Recite from memory'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hifz-toggle-text')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(find.text('Next'));
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(complete);
      expect(tester.widget<FilledButton>(complete).onPressed, isNotNull);
      expect(provider.state.mastery, isEmpty);
    },
  );

  testWidgets('explicit completion saves task and returns to the daily plan', (
    tester,
  ) async {
    final task = _task();
    final provider = await _seed(task);
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      _app(
        provider,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      HifzSessionScreen(task: task, quranSource: source),
                ),
              ),
              child: const Text('Open session'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open session'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('hifz-complete-task')),
      200,
    );
    await tester.tap(find.byKey(const Key('hifz-complete-task')));
    await tester.pumpAndSettle();
    expect(find.byType(HifzSessionScreen), findsNothing);
    expect(provider.state.tasks.single.status, HifzTaskStatus.completed);
    expect(provider.state.tasks.single.completedAt, isNotNull);
    expect(provider.state.mastery, isEmpty);
    expect(provider.state.evaluations, isEmpty);
  });

  testWidgets('disposing during a practice save does not double-count time', (
    tester,
  ) async {
    final repository = _DelayedSaveRepository();
    final provider = HifzProvider(repository: repository);
    await provider.ready;
    addTearDown(provider.dispose);
    addTearDown(() {
      if (!repository.saveGate.isCompleted) repository.saveGate.complete();
    });
    await tester.pumpWidget(
      _app(
        provider,
        HifzSessionScreen(
          task: _task(),
          revisionMode: true,
          quranSource: _FailingSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(repository.saveCalls, 1);
    repository.saveGate.complete();
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
    expect(provider.state.practiceSessions, hasLength(1));
    expect(repository.saveCalls, 1);
  });

  testWidgets(
    'disposing during completion does not double-count practice time',
    (tester) async {
      final repository = _DelayedSaveRepository();
      final provider = HifzProvider(repository: repository);
      await provider.ready;
      addTearDown(provider.dispose);
      addTearDown(() {
        if (!repository.saveGate.isCompleted) repository.saveGate.complete();
      });
      await tester.pumpWidget(
        _app(
          provider,
          HifzSessionScreen(
            task: _task(),
            revisionMode: true,
            quranSource: source,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('hifz-complete-task')),
        200,
      );
      await tester.tap(find.byKey(const Key('hifz-complete-task')));
      await tester.pump();
      expect(repository.saveCalls, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(repository.saveCalls, 1);
      repository.saveGate.complete();
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
      expect(provider.state.practiceSessions, hasLength(1));
      expect(repository.saveCalls, 1);
    },
  );

  testWidgets('text loading failure offers retry and blocks completion', (
    tester,
  ) async {
    final task = _task();
    final provider = await _seed(task);
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      _app(
        provider,
        HifzSessionScreen(task: task, quranSource: _FailingSource()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load the Quran passage.'), findsOneWidget);
    expect(find.byKey(const Key('hifz-complete-task')), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(provider.state.tasks.single.status, HifzTaskStatus.pending);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('practice fits narrow screens and large $language text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final task = _task();
      final provider = await _seed(task);
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        _app(
          provider,
          HifzSessionScreen(task: task, quranSource: source),
          language: language,
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('hifz-complete-task')),
        200,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
