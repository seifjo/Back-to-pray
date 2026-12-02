import 'package:back_to_prayer/core/navigation/quran_navigation.dart';
import 'package:back_to_prayer/core/services/knowledge/tafsir_repository.dart';
import 'package:back_to_prayer/data/quran_data.dart';
import 'package:back_to_prayer/screens/quran/quran_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('QuranNavigation.validateRef', () {
    test('accepts single ayah and range', () {
      final single = QuranNavigation.validateRef('2:255');
      expect(single.ok, isTrue);
      expect(single.surahId, 2);
      expect(single.ayahNumber, 255);

      final range = QuranNavigation.validateRef('1:1-3');
      expect(range.ok, isTrue);
      expect(range.ayahNumber, 1);
      expect(range.ayahTo, 3);
    });

    test('Adam profile chips resolve to the exact listed ayahs', () {
      const refs = [
        '2:30',
        '2:31',
        '2:34',
        '2:35',
        '2:36',
        '2:37',
        '7:11',
        '7:19',
        '7:23',
        '20:115',
        '20:120',
        '20:122',
      ];
      for (final ref in refs) {
        final parts = ref.split(':');
        final result = QuranNavigation.validateRef(ref);
        expect(result.ok, isTrue, reason: ref);
        expect(result.surahId, int.parse(parts[0]), reason: ref);
        expect(result.ayahNumber, int.parse(parts[1]), reason: ref);
      }
    });

    test('rejects invalid ayah and unrelated targets', () {
      expect(QuranNavigation.validateRef('2:999').ok, isFalse);
      expect(QuranNavigation.validateRef('115:1').ok, isFalse);
      expect(QuranNavigation.validateRef('abc').ok, isFalse);
      expect(QuranNavigation.validateRef('1:3-1').ok, isFalse);
    });
  });

  test('openRef target screen carries ayah highlight args', () {
    final surah = QuranData.surahs.firstWhere((s) => s.number == 1);
    final result = QuranNavigation.validateRef('1:2');
    expect(result.ok, isTrue);
    final detail = SurahDetailScreen(
      surah: surah,
      initialAyahNumber: result.ayahNumber,
      highlightAyahNumber: result.ayahNumber,
      highlightAyahTo: result.ayahTo,
    );
    expect(detail.initialAyahNumber, 2);
    expect(detail.highlightAyahNumber, 2);
  });

  testWidgets('invalid ref shows snackbar and does not open reader',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => QuranNavigation.openRef(context, '2:999'),
              child: const Text('bad'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('bad'));
    await tester.pump();
    expect(find.byType(SurahDetailScreen), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  test('educational ayah tafsir loads same repository record', () async {
    final repo = TafsirRepository();
    final ids = await repo.publishedAyahIds();
    expect(ids, isNotEmpty);
    expect(ids.contains('1:1'), isTrue);
    final record = await repo.ayahTafsir('1:1');
    expect(record.available, isTrue);
    expect(record.isPublishedVerified, isTrue);
    expect(record.body.classicalAr, isNotEmpty);
    expect(record.body.egyptianAr, isNotEmpty);
  });

}
