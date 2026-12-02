import 'package:back_to_prayer/core/services/knowledge/content_validator.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/knowledge/knowledge.dart';
import 'package:back_to_prayer/providers/tafsir_provider.dart';
import 'package:back_to_prayer/screens/quran/ayah_tafsir_screen.dart';
import 'package:back_to_prayer/widgets/quran/quran_ayah_interactive_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ayah/word ids stay stable for reader integration', () {
    expect(KnowledgeIds.ayahId(1, 1), '1:1');
    expect(KnowledgeIds.wordId(1, 1, 0), '1:1:0');
    final tokens = KnowledgeContentValidator.tokenizeAyah('بِسْمِ اللَّهِ الرَّحْمَٰنِ');
    expect(tokens.length, greaterThanOrEqualTo(2));
  });

  test('TafsirProvider returns unavailable for unpublished ayahs', () async {
    final provider = TafsirProvider();
    await provider.ensureReady();
    final tafsir = await provider.loadAyah('1:1');
    expect(tafsir.isPublishedVerified, isFalse);
    expect(tafsir.available, isFalse);

    await provider.toggleTafsirBookmark('1:1');
    expect(provider.isTafsirBookmarked('1:1'), isTrue);
  });

  testWidgets('interactive ayah text builds without inventing tokens',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: QuranAyahInteractiveText(
            text: 'بِسْمِ اللَّهِ',
            fontSize: 22,
            color: Colors.black,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(QuranAyahInteractiveText), findsOneWidget);
  });

  test('AyahTafsirScreen constructor accepts surah ayah texts', () {
    const screen = AyahTafsirScreen(
      surahNumber: 1,
      surahNameAr: 'الفاتحة',
      surahNameEn: 'Al-Fatiha',
      initialAyahNumber: 1,
      ayahTexts: ['بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'],
    );
    expect(screen.surahNumber, 1);
    expect(screen.ayahTexts, hasLength(1));
  });

  test('tafsir localization keys resolve', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'tafsirTitle',
      'tafsirOpen',
      'tafsirClassical',
      'tafsirEgyptian',
      'tafsirUnavailableBody',
      'wordExplanationTitle',
      'wordOpenAyahTafsir',
      'wordUnavailableBody',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
    }
  });
}
