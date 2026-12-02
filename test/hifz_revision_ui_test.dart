import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/providers/hifz_provider.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_revision_screen.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('revision screen keeps weak and overdue verses visible', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    await repository.save(
      (await repository.load()).copyWith(
        profile: const HifzProfile(onboardingCompleted: true),
        mastery: [
          VerseMastery(
            ref: const QuranRef(surah: 112, ayah: 1),
            level: HifzMasteryLevel.needsRevision,
            revisionAttempts: 2,
            lastEvaluation: HifzEvaluation.notMastered,
            nextRevisionDate: DateTime.now().subtract(const Duration(days: 2)),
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
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HifzRevisionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weak verses'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Start revision'), findsOneWidget);
  });
}
