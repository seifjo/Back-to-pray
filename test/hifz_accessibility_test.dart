import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_onboarding_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_recitation_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_revision_screen.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_shell.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/hifz_recording_test_fakes.dart';

Widget _app(
  HifzProvider provider,
  Widget home, {
  String language = 'en',
  double scale = 1,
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

Future<HifzProvider> _readyProvider() async {
  SharedPreferences.setMockInitialValues({});
  final provider = HifzProvider();
  await provider.ready;
  return provider;
}

void _expectTouchTarget(WidgetTester tester, Finder finder) {
  expect(finder, findsOneWidget);
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding navigation has stable accessible touch targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final provider = await _readyProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        _app(provider, const HifzOnboardingScreen(), scale: 1.3),
      );
      await tester.pumpAndSettle();

      final next = find.byKey(const Key('hifz-onboarding-next'));
      _expectTouchTarget(tester, next);
      expect(tester.getSemantics(next).label, isNotEmpty);

      await tester.tap(next);
      await tester.pumpAndSettle();
      final back = find.byKey(const Key('hifz-onboarding-back'));
      _expectTouchTarget(tester, back);
      expect(tester.getSemantics(back).label, isNotEmpty);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('five-tab navigation exposes labels and selection semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final provider = await _readyProvider();
      addTearDown(provider.dispose);
      final controller = createHifzTestController(provider);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _app(provider, HifzShell(recordingController: controller)),
      );
      await tester.pumpAndSettle();
      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navigation.selectedIndex, 0);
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
      for (final label in [
        'Home',
        "Today's plan",
        'Private recitation',
        'Spaced revision',
        'Progress dashboard',
      ]) {
        expect(
          find.bySemanticsLabel(
            RegExp('^${RegExp.escape(label)}\\nTab \\d of 5\$'),
          ),
          findsOneWidget,
        );
      }

      await tester.tap(
        find.bySemanticsLabel(RegExp("^Today's plan\\nTab 2 of 5\$")),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'recording controls are accessible and explain denied permission',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final provider = await _readyProvider();
        addTearDown(provider.dispose);
        final recorder = HifzTestRecorder()..permission = false;
        final controller = createHifzTestController(
          provider,
          recorder: recorder,
        );
        addTearDown(controller.dispose);
        const range = QuranRange(
          start: QuranRef(surah: 112, ayah: 1),
          end: QuranRef(surah: 112, ayah: 1),
        );

        await tester.pumpWidget(
          _app(
            provider,
            HifzRecitationScreen(initialRange: range, controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        final start = find.byKey(const Key('hifz-start-recording'));
        _expectTouchTarget(tester, start);
        expect(tester.getSemantics(start).label, contains('Start recording'));
        await tester.tap(start);
        await tester.pumpAndSettle();
        expect(find.text('Microphone permission is required.'), findsOneWidget);
        expect(find.textContaining('system settings'), findsOneWidget);

        recorder.permission = true;
        await tester.tap(start);
        await tester.pump();
        final stop = find.byKey(const Key('hifz-stop-recording'));
        _expectTouchTarget(tester, stop);
        expect(tester.getSemantics(stop).label, contains('Stop and save'));
        await controller.stop();
        await tester.pumpAndSettle();
      } finally {
        semantics.dispose();
      }
    },
  );

  for (final language in ['en', 'ar']) {
    testWidgets('$language shell fits 320px at 1.8x text scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final provider = await _readyProvider();
      addTearDown(provider.dispose);
      final controller = createHifzTestController(provider);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _app(
          provider,
          HifzShell(recordingController: controller),
          language: language,
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (var index = 1; index < 5; index++) {
        await tester.tap(find.byType(NavigationDestination).at(index));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final language in ['en', 'ar']) {
    testWidgets('$language onboarding fits 320px at 1.8x text scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final provider = await _readyProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        _app(
          provider,
          const HifzOnboardingScreen(),
          language: language,
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('hifz-onboarding-next')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('hifz-onboarding-back')), findsOneWidget);
    });
  }

  testWidgets('long revision history is lazily constructed and scrollable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    await repository.save(
      (await repository.load()).copyWith(
        profile: const HifzProfile(onboardingCompleted: true),
        mastery: [
          for (var ayah = 1; ayah <= 40; ayah++)
            VerseMastery(
              ref: QuranRef(surah: 2, ayah: ayah),
              level: HifzMasteryLevel.needsRevision,
              nextRevisionDate: DateTime.now().subtract(
                const Duration(days: 1),
              ),
            ),
        ],
      ),
    );
    final provider = HifzProvider(repository: repository);
    await provider.ready;
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider, const HifzRevisionScreen()));
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byType(HifzRevisionScreen),
        matching: find.byType(ListView),
      ),
    );
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
    expect(find.byType(Scrollable), findsOneWidget);
  });

  testWidgets('waveform repainting is isolated from the surrounding list', (
    tester,
  ) async {
    final provider = await _readyProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      _app(provider, const Scaffold(body: HifzWaveform(samples: [0.2, 0.8]))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HifzWaveform), findsOneWidget);
    final paint = tester.element(
      find.descendant(
        of: find.byType(HifzWaveform),
        matching: find.byWidgetPredicate((widget) => widget is CustomPaint),
      ),
    );
    Widget? firstAncestor;
    paint.visitAncestorElements((element) {
      firstAncestor = element.widget;
      return false;
    });
    expect(firstAncestor, isA<RepaintBoundary>());
  });

  testWidgets('recorder timer and services stop after controller disposal', (
    tester,
  ) async {
    final provider = await _readyProvider();
    addTearDown(provider.dispose);
    final recorder = HifzTestRecorder();
    final controller = createHifzTestController(provider, recorder: recorder);
    await controller.selectRange(
      const QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 1),
      ),
    );
    await controller.start();
    await tester.pump(const Duration(seconds: 2));
    expect(controller.elapsed, const Duration(seconds: 2));

    await controller.dispose();
    await tester.pump(const Duration(seconds: 5));

    expect(controller.elapsed, const Duration(seconds: 2));
    expect(recorder.disposeCalls, 1);
  });
}
