import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_comparison_screen.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/loaded_hifz_quran_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'review shows canonical text and honest unavailable recognition',
    (tester) async {
      final source = LoadedHifzQuranSource(
        (await tester.runAsync(
          () => HifzQuranSource().load(QuranRange.surah(1)),
        ))!,
      );
      final recording = RecitationRecording(
        id: 'recording-1',
        surah: 1,
        startAyah: 1,
        endAyah: 1,
        durationMs: 4000,
        createdAt: DateTime(2026, 11, 29),
        relativePath: 'recording-1.m4a',
        evaluationStatus: HifzRecognitionStatus.unavailable,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HifzComparisonScreen(recording: recording, quranSource: source),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Speech recognition is not available'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Missing transcription is never treated'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text('Evaluate manually'), 300);
      expect(find.text('Evaluate manually'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('confidence'), findsOneWidget);
      expect(
        find.textContaining('No transcript or confidence'),
        findsOneWidget,
      );
      expect(find.textContaining('%'), findsNothing);
    },
  );
}
