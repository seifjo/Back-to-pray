import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_practice.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_statistics_screen.dart';
import 'package:back_to_prayer/features/hifz/widgets/hifz_activity_chart.dart';
import 'package:back_to_prayer/features/hifz/widgets/hifz_goal_progress_ring.dart';
import 'package:back_to_prayer/features/hifz/widgets/hifz_mastery_distribution.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _range = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 4),
);

Widget _app(
  HifzProvider provider, {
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
    home: const HifzStatisticsScreen(),
  ),
);

Future<HifzProvider> _seed(HifzState state) async {
  SharedPreferences.setMockInitialValues({});
  final repository = HifzRepository();
  await repository.save(state);
  final provider = HifzProvider(repository: repository);
  await provider.ready;
  return provider;
}

HifzDailyTask _task({
  required String id,
  required DateTime date,
  HifzTaskStatus status = HifzTaskStatus.pending,
}) => HifzDailyTask(
  id: id,
  planId: 'plan',
  date: date,
  type: HifzTaskType.olderRevision,
  range: _range,
  estimatedSeconds: 60,
  status: status,
  completedAt: status == HifzTaskStatus.completed ? date : null,
);

HifzState _populatedState(DateTime now) => HifzState(
  goal: const HifzGoal(id: 'goal', targetRanges: [_range]),
  selections: const MemorizationSelections(memorized: [_range]),
  tasks: [
    _task(
      id: 'week-done',
      date: now.subtract(const Duration(days: 1)),
      status: HifzTaskStatus.completed,
    ),
    _task(id: 'week-pending', date: now.subtract(const Duration(days: 5))),
    _task(id: 'month-pending', date: now.subtract(const Duration(days: 20))),
  ],
  practiceSessions: [
    HifzPracticeSession(
      id: 'practice',
      startedAt: now.subtract(const Duration(minutes: 3)),
      endedAt: now.subtract(const Duration(minutes: 1)),
      activeSeconds: 120,
    ),
  ],
  recordings: [
    RecitationRecording(
      id: 'recording',
      surah: 112,
      startAyah: 1,
      endAyah: 4,
      durationMs: 999000,
      createdAt: now,
      relativePath: 'recording.m4a',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    ),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('dashboard exposes an honest zero state and accessible charts', (
    tester,
  ) async {
    final provider = HifzProvider();
    await provider.ready;
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.byType(HifzGoalProgressRing), findsOneWidget);
    expect(find.byType(HifzMasteryDistribution), findsOneWidget);
    expect(find.byType(HifzActivityChart), findsOneWidget);
    expect(find.text('0 / 0'), findsOneWidget);
    expect(find.textContaining('No target passages'), findsOneWidget);
    expect(
      find.textContaining('No completed tasks or practice'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.byKey(const Key('hifz-goal-progress'))),
      matchesSemantics(
        label:
            'Goal progress: 0 of 0 ayahs. No target passages selected. Choose a goal to see progress.',
        isImage: true,
      ),
    );
  });

  testWidgets('populated dashboard reports scoped metrics and period changes', (
    tester,
  ) async {
    final now = DateTime.now();
    final provider = await _seed(_populatedState(now));
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.text('4 / 4'), findsOneWidget);
    expect(find.textContaining('1 fully memorized surahs'), findsOneWidget);
    expect(find.text('1 of 2 due revision tasks completed'), findsOneWidget);
    expect(find.textContaining('1 overdue revision task'), findsOneWidget);
    expect(find.textContaining('2 min active practice'), findsOneWidget);
    expect(find.textContaining('1 private recording'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('hifz-period-30')));
    await tester.tap(find.byKey(const Key('hifz-period-30')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3 due revision tasks completed'), findsOneWidget);
    expect(find.textContaining('2 overdue revision tasks'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dashboard storage failure is visible and blocks default metrics',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'alnoor_hifz_state_v1': '{not json',
      });
      final provider = HifzProvider();
      await provider.ready;
      addTearDown(provider.dispose);
      await tester.pumpWidget(_app(provider));
      await tester.pumpAndSettle();

      expect(
        find.text('Your memorization data could not be loaded'),
        findsOneWidget,
      );
      expect(find.byType(HifzGoalProgressRing), findsNothing);
    },
  );

  for (final language in ['en', 'ar']) {
    testWidgets('dashboard fits narrow screens and large $language text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final provider = await _seed(_populatedState(DateTime.now()));
      addTearDown(provider.dispose);
      await tester.pumpWidget(_app(provider, language: language, scale: 1.8));
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(HifzStatisticsScreen))),
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('hifz-period-30')),
        200,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
