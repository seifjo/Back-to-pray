import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_test_screen.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/loaded_hifz_quran_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'closed-book test reveals text and records a non-mastering evaluation',
    (tester) async {
      final source = LoadedHifzQuranSource(
        (await tester.runAsync(
          () => HifzQuranSource().load(
            const QuranRange(
              start: QuranRef(surah: 112, ayah: 1),
              end: QuranRef(surah: 112, ayah: 1),
            ),
          ),
        ))!,
      );
      SharedPreferences.setMockInitialValues({});
      final repository = HifzRepository();
      const range = QuranRange(
        start: QuranRef(surah: 112, ayah: 1),
        end: QuranRef(surah: 112, ayah: 1),
      );
      await repository.save(
        (await repository.load()).copyWith(
          profile: const HifzProfile(onboardingCompleted: true),
          segments: [
            MemorizationSegment(
              id: 'segment-1',
              range: range,
              status: HifzMasteryLevel.memorized,
              createdAt: DateTime.now(),
              source: 'test',
            ),
          ],
          mastery: [
            VerseMastery(
              ref: range.start,
              level: HifzMasteryLevel.needsRevision,
              revisionAttempts: 2,
            ),
          ],
        ),
      );
      final provider = HifzProvider(repository: repository);
      await provider.ready;
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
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
            home: HifzTestScreen(quranSource: source),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Open-book recitation'), findsOneWidget);
      expect(find.text('Closed-book recitation'), findsOneWidget);
      expect(find.text('Missing ayah'), findsOneWidget);
      expect(find.text('Random memorized ayahs'), findsOneWidget);
      expect(find.text('Full scoped surah'), findsOneWidget);
      expect(find.text('Random scoped range'), findsOneWidget);
      expect(find.text('Weak verses'), findsOneWidget);

      await tester.tap(find.text('Closed-book recitation'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start test'));
      await tester.pumpAndSettle();

      expect(find.text('Test prompt 1 of 1'), findsOneWidget);
      expect(find.byKey(const Key('hifz-test-canonical-text')), findsNothing);
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hifz-test-canonical-text')), findsOneWidget);

      await tester.tap(find.text('Finish test'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not tested'));
      await tester.tap(find.text('Save evaluation'));
      await tester.pumpAndSettle();

      expect(provider.state.evaluations, hasLength(1));
      expect(provider.state.evaluations.single.range, range);
      expect(
        provider.state.evaluations.single.userEvaluation,
        HifzEvaluation.notTested,
      );
      expect(
        provider.state.mastery.single.level,
        isNot(HifzMasteryLevel.mastered),
      );
    },
  );
}
