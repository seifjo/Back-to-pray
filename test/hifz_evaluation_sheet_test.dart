import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_evaluation_sheet.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('manual evaluation persists mastery and a revision schedule', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    await repository.save(
      (await repository.load()).copyWith(
        profile: const HifzProfile(onboardingCompleted: true),
      ),
    );
    final provider = HifzProvider(repository: repository);
    await provider.ready;
    addTearDown(provider.dispose);
    const range = QuranRange(
      start: QuranRef(surah: 112, ayah: 1),
      end: QuranRef(surah: 112, ayah: 1),
    );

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
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showHifzEvaluationSheet(
                  context,
                  range: range,
                  recordingId: 'recording-1',
                ),
                child: const Text('Evaluate'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evaluate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Needs revision'));
    await tester.tap(find.text('Save evaluation'));
    await tester.pumpAndSettle();

    expect(provider.state.evaluations, hasLength(1));
    expect(provider.state.evaluations.single.recordingId, 'recording-1');
    expect(provider.state.mastery.single.level, HifzMasteryLevel.needsRevision);
    expect(provider.state.revisionSchedules, hasLength(1));
  });
}
