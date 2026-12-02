import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_home_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_onboarding_screen.dart';
import 'package:back_to_prayer/features/hifz/widgets/hifz_range_picker.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/loaded_hifz_quran_source.dart';
// SharedPreferences' legacy test helper does not expose the platform store.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

Widget _app(HifzProvider provider) {
  return ChangeNotifierProvider<HifzProvider>.value(
    value: provider,
    child: const MaterialApp(
      locale: Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HifzFeatureScreen(),
    ),
  );
}

/// MaterialApp whose hub route pushes the Hifz feature, matching the real app
/// entry point so the feature always sits on a pushed route.
Widget _hubApp(HifzProvider provider) {
  return ChangeNotifierProvider<HifzProvider>.value(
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
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HifzFeatureScreen()),
              ),
              child: const Text('Open Hifz'),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _pickerApp(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

const _storageKey = 'alnoor_hifz_state_v1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Hifz is searchable in Arabic and English', () {
    expect(
      MoreFeaturesCatalog.search('hifz').map((f) => f.id),
      contains('quran_hifz'),
    );
    expect(
      MoreFeaturesCatalog.search('حفظ').map((f) => f.id),
      contains('quran_hifz'),
    );
  });

  testWidgets('first launch shows onboarding and saves a profile', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HifzFeatureScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzOnboardingScreen), findsOneWidget);

    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: null,
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(),
      selections: const MemorizationSelections(),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HifzHomeScreen), findsOneWidget);
  });

  test('partial onboarding resumes without marking completion', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final provider = HifzProvider(repository: repository);
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: false,
      ),
    );
    expect(provider.state.profile?.onboardingCompleted, isFalse);
    final resumed = HifzProvider(repository: repository);
    await resumed.ready;
    expect(resumed.needsOnboarding, isTrue);
    expect(resumed.state.profile?.displayName, 'Saif');
  });

  test('load failure surfaces an error and blocks every mutation', () async {
    const corruptRaw = '{not valid json';
    SharedPreferences.setMockInitialValues({_storageKey: corruptRaw});
    final provider = HifzProvider();
    await provider.ready;

    expect(provider.isLoading, isFalse);
    expect(provider.error, isNotNull);
    expect(provider.error, contains('Unable to load'));
    expect(provider.storageUnavailable, isTrue);

    await expectLater(
      provider.updateProfile(
        const HifzProfile(
          displayName: 'Blocked',
          level: HifzMemorizationLevel.beginner,
          onboardingCompleted: false,
        ),
      ),
      throwsA(isA<HifzStorageException>()),
    );
    await expectLater(
      provider.saveOnboardingDraft(
        profile: const HifzProfile(
          displayName: 'Blocked',
          level: HifzMemorizationLevel.beginner,
          onboardingCompleted: false,
        ),
      ),
      throwsA(isA<HifzStorageException>()),
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(_storageKey), corruptRaw);
  });

  testWidgets('load failure is visible in the feature screen without a retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({_storageKey: '{bad json'});
    final provider = HifzProvider();
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.byType(HifzFeatureScreen), findsOneWidget);
    expect(
      find.text('Your memorization data could not be loaded'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.byType(HifzOnboardingScreen), findsNothing);
  });

  test('rapid mutations serialize without lost updates', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;

    await Future.wait([
      for (var index = 0; index < 8; index++)
        provider.updateProfile(
          HifzProfile(
            displayName: 'user-$index',
            level: HifzMemorizationLevel.beginner,
            onboardingCompleted: false,
          ),
        ),
    ]);

    expect(provider.state.profile?.displayName, 'user-7');
    final persisted = await HifzRepository().load();
    expect(persisted.profile?.displayName, 'user-7');
  });

  test('first-run draft saves persist incomplete onboarding', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;

    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.juz,
        onboardingCompleted: true,
      ),
    );

    expect(provider.state.profile?.onboardingCompleted, isFalse);
    final persisted = await HifzRepository().load();
    expect(persisted.profile?.onboardingCompleted, isFalse);
  });

  test('completed profile draft saves preserve completion', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;

    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.juz,
        targetRanges: [QuranRange.juz(30)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30),
      selections: const MemorizationSelections(),
    );

    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Saif Updated',
        level: HifzMemorizationLevel.juz,
        onboardingCompleted: false,
      ),
      preferences: const HifzPreferences(dailyMinutes: 45),
    );

    expect(provider.state.profile?.onboardingCompleted, isTrue);
    expect(provider.state.profile?.displayName, 'Saif Updated');
    expect(provider.state.preferences.dailyMinutes, 45);
    expect(provider.state.goal?.id, 'goal-1');
    expect(provider.needsOnboarding, isFalse);

    final persisted = await HifzRepository().load();
    expect(persisted.profile?.onboardingCompleted, isTrue);
    expect(persisted.profile?.displayName, 'Saif Updated');
    expect(persisted.preferences.dailyMinutes, 45);

    final reloaded = HifzProvider();
    await reloaded.ready;
    expect(reloaded.state.profile?.onboardingCompleted, isTrue);
    expect(reloaded.state.profile?.displayName, 'Saif Updated');
    expect(reloaded.needsOnboarding, isFalse);
  });

  test('failed completion keeps prior state and rethrows', () async {
    final store = _installStore();
    final provider = HifzProvider();
    await provider.ready;
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Before',
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: false,
      ),
    );

    store.failWrites = true;

    await expectLater(
      provider.completeOnboarding(
        profile: const HifzProfile(
          displayName: 'After',
          level: HifzMemorizationLevel.surahs,
          onboardingCompleted: true,
        ),
        goal: HifzGoal(
          id: 'goal-1',
          type: HifzGoalType.surah,
          targetRanges: [QuranRange.surah(112)],
        ),
        preferences: const HifzPreferences(),
        selections: const MemorizationSelections(),
      ),
      throwsA(isA<HifzStorageException>()),
    );

    expect(provider.state.profile?.displayName, 'Before');
    expect(provider.state.profile?.onboardingCompleted, isFalse);
    expect(provider.state.goal, isNull);
    expect((await HifzRepository().load()).profile?.displayName, 'Before');
  });

  test('failed draft save keeps prior state and rethrows', () async {
    final store = _installStore();
    final provider = HifzProvider();
    await provider.ready;
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Before',
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: false,
      ),
    );

    store.failWrites = true;

    await expectLater(
      provider.saveOnboardingDraft(
        profile: const HifzProfile(
          displayName: 'After',
          level: HifzMemorizationLevel.surahs,
          onboardingCompleted: false,
        ),
      ),
      throwsA(isA<HifzStorageException>()),
    );
    expect(provider.state.profile?.displayName, 'Before');
  });

  test('later edits persist without clearing completion', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;

    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.juz,
        targetRanges: [QuranRange.juz(30)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30),
      selections: const MemorizationSelections(),
    );
    await provider.updatePreferences(
      const HifzPreferences(dailyMinutes: 45, repetitions: 5),
    );

    expect(provider.state.profile?.onboardingCompleted, isTrue);
    expect(provider.state.preferences.dailyMinutes, 45);
    final persisted = await HifzRepository().load();
    expect(persisted.profile?.onboardingCompleted, isTrue);
    expect(persisted.preferences.dailyMinutes, 45);
    expect(persisted.preferences.repetitions, 5);
  });

  test('updateProfile cannot complete an incomplete profile', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;

    await provider.updateProfile(
      const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ),
    );

    expect(provider.state.profile?.onboardingCompleted, isFalse);
    expect(provider.needsOnboarding, isTrue);
    expect(
      (await HifzRepository().load()).profile?.onboardingCompleted,
      isFalse,
    );
  });

  test('updateProfile cannot clear a completed profile', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;
    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.juz,
        targetRanges: [QuranRange.juz(30)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30),
      selections: const MemorizationSelections(),
    );

    await provider.updateProfile(
      const HifzProfile(
        displayName: 'Saif Updated',
        level: HifzMemorizationLevel.juz,
        onboardingCompleted: false,
      ),
    );

    expect(provider.state.profile?.onboardingCompleted, isTrue);
    expect(provider.state.profile?.displayName, 'Saif Updated');
    expect(provider.needsOnboarding, isFalse);
    expect(
      (await HifzRepository().load()).profile?.onboardingCompleted,
      isTrue,
    );
  });

  testWidgets('onboarding advances and persists the step one draft', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.byType(HifzOnboardingScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Amina');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 6'), findsOneWidget);
    expect(provider.state.profile?.displayName, 'Amina');
    expect(provider.state.profile?.onboardingCompleted, isFalse);
  });

  testWidgets('home edit reopens the six-step editor with saved answers', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(dailyMinutes: 30, repetitions: 4),
      selections: const MemorizationSelections(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HifzHomeScreen), findsOneWidget);
    expect(find.text('Saif'), findsWidgets);
    expect(find.text('30 min'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit setup'));
    await tester.pumpAndSettle();

    expect(find.byType(HifzOnboardingScreen), findsOneWidget);
    final nameField = tester.widget<TextField>(find.byType(TextField).first);
    expect(nameField.controller?.text, 'Saif');
    expect(find.text('Step 1 of 6'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(provider.state.profile?.onboardingCompleted, isTrue);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(HifzHomeScreen), findsOneWidget);
    expect(find.byType(HifzOnboardingScreen), findsNothing);
  });

  testWidgets('approving from a pushed route shows the home summary', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Bundle I/O runs outside the widget test's fake clock.
    final ayahs = await tester.runAsync(
      () => HifzQuranSource().load(QuranRange.surah(112)),
    );
    final source = LoadedHifzQuranSource(ayahs!);
    final provider = HifzProvider(quranSource: source);
    await provider.ready;
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Amina',
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: false,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
    );

    await tester.pumpWidget(_hubApp(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Hifz'));
    await tester.pumpAndSettle();
    expect(find.byType(HifzOnboardingScreen), findsOneWidget);

    for (var step = 0; step < 5; step++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Step 6 of 6'), findsOneWidget);

    await tester.tap(find.text('Approve and save answers'));
    await tester.pumpAndSettle();

    expect(find.byType(HifzOnboardingScreen), findsNothing);
    expect(find.byType(HifzHomeScreen), findsOneWidget);
    expect(provider.state.profile?.onboardingCompleted, isTrue);
    expect(provider.currentPlan, isNotNull);
    expect(provider.currentPlan!.tasks, isNotEmpty);
    expect(find.text('Open Hifz'), findsNothing);
  });

  testWidgets('step 3 validation blocks Next for out-of-range minutes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 3 of 6'), findsOneWidget);

    final minutesField = find.byType(TextField);
    expect(minutesField, findsOneWidget);
    await tester.enterText(minutesField, '5');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Enter between 10 and 180 minutes.'), findsOneWidget);
    expect(find.text('Step 3 of 6'), findsOneWidget);
  });

  testWidgets('invalid custom minutes never persist an invented value', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await provider.ready;
    await provider.saveOnboardingDraft(
      profile: const HifzProfile(
        displayName: 'Amina',
        level: HifzMemorizationLevel.beginner,
        onboardingCompleted: false,
      ),
      preferences: const HifzPreferences(dailyMinutes: 25),
    );

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 3 of 6'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '5');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Enter between 10 and 180 minutes.'), findsOneWidget);

    // Step back and advance again so a draft save runs while step 3 holds an
    // invalid value. The stored 25 minutes must survive; 20 was never chosen.
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(provider.state.preferences.dailyMinutes, 25);
  });

  testWidgets('home shows unavailable for an unknown saved reciter', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = HifzProvider();
    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    await provider.completeOnboarding(
      profile: const HifzProfile(
        displayName: 'Saif',
        level: HifzMemorizationLevel.surahs,
        onboardingCompleted: true,
      ),
      goal: HifzGoal(
        id: 'goal-1',
        type: HifzGoalType.surah,
        targetRanges: [QuranRange.surah(112)],
      ),
      preferences: const HifzPreferences(reciterId: 'missing-reciter'),
      selections: const MemorizationSelections(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HifzHomeScreen), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
  });

  test('range validation rejects invalid and descending ranges', () {
    expect(
      HifzRangePicker.validateCustomRange(surah: 1, startAyah: 1, endAyah: 7),
      isNull,
    );
    expect(
      HifzRangePicker.validateCustomRange(surah: 1, startAyah: 5, endAyah: 3),
      'hifzRangeDescending',
    );
    expect(
      HifzRangePicker.validateCustomRange(surah: 1, startAyah: 1, endAyah: 8),
      'hifzRangeInvalid',
    );
    expect(
      HifzRangePicker.validateCustomRange(surah: 0, startAyah: 1, endAyah: 1),
      'hifzRangeInvalid',
    );
  });

  testWidgets('range picker rejects a descending custom range', (tester) async {
    List<QuranRange>? changed;
    await tester.pumpWidget(
      _pickerApp(
        HifzRangePicker(
          ranges: const [],
          onChanged: (ranges) => changed = ranges,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayah range'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('hifzRangeCustomStart')), '5');
    await tester.enterText(find.byKey(const Key('hifzRangeCustomEnd')), '3');
    await tester.tap(find.byKey(const Key('hifzRangeAdd')));
    await tester.pumpAndSettle();

    expect(changed, isNull);
    expect(
      find.text('The ending ayah must come after the starting ayah.'),
      findsOneWidget,
    );
  });

  testWidgets('range picker emits a valid custom QuranRange', (tester) async {
    List<QuranRange>? changed;
    await tester.pumpWidget(
      _pickerApp(
        HifzRangePicker(
          ranges: const [],
          onChanged: (ranges) => changed = ranges,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayah range'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('hifzRangeCustomStart')), '1');
    await tester.enterText(find.byKey(const Key('hifzRangeCustomEnd')), '7');
    await tester.tap(find.byKey(const Key('hifzRangeAdd')));
    await tester.pumpAndSettle();

    expect(changed, hasLength(1));
    expect(
      changed!.single,
      QuranRange.between(surah: 1, startAyah: 1, endAyah: 7),
    );
    expect(changed!.single.isValid, isTrue);
  });

  testWidgets('range picker rejects a duplicate custom range', (tester) async {
    final selected = <QuranRange>[];
    final emitted = <List<QuranRange>>[];
    await tester.pumpWidget(
      _pickerApp(
        StatefulBuilder(
          builder: (context, setState) => HifzRangePicker(
            ranges: List<QuranRange>.of(selected),
            onChanged: (updated) {
              emitted.add(updated);
              setState(() {
                selected
                  ..clear()
                  ..addAll(updated);
              });
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayah range'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('hifzRangeCustomStart')), '2');
    await tester.enterText(find.byKey(const Key('hifzRangeCustomEnd')), '5');
    await tester.tap(find.byKey(const Key('hifzRangeAdd')));
    await tester.pumpAndSettle();

    expect(emitted, hasLength(1));
    expect(emitted.single, [
      QuranRange.between(surah: 1, startAyah: 2, endAyah: 5),
    ]);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('hifzRangeCustomStart')))
          .controller
          ?.text,
      '1',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('hifzRangeCustomEnd')))
          .controller
          ?.text,
      isEmpty,
    );

    await tester.enterText(find.byKey(const Key('hifzRangeCustomStart')), '2');
    await tester.enterText(find.byKey(const Key('hifzRangeCustomEnd')), '5');
    await tester.tap(find.byKey(const Key('hifzRangeAdd')));
    await tester.pumpAndSettle();

    expect(emitted, hasLength(1));
    expect(find.text('That range is already selected.'), findsOneWidget);
  });
}

_FailingStore _installStore() {
  SharedPreferences.setMockInitialValues({});
  final store = _FailingStore();
  SharedPreferencesStorePlatform.instance = store;
  return store;
}

/// In-memory legacy SharedPreferences store whose writes can be rejected.
class _FailingStore extends SharedPreferencesStorePlatform {
  final Map<String, Object> _data = <String, Object>{};
  bool failWrites = false;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (failWrites) return false;
    _data[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    if (failWrites) return false;
    _data.remove(key);
    return true;
  }

  @override
  Future<bool> clear() async {
    _data.clear();
    return true;
  }

  @override
  Future<Map<String, Object>> getAll() async {
    return Map<String, Object>.from(_data);
  }
}
