import 'dart:convert';

import 'package:back_to_prayer/core/services/knowledge/knowledge_manifest.dart';
import 'package:back_to_prayer/core/services/knowledge/prophet_story_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/seerah_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/surah_explanation_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/tafsir_repository.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/data/prophets_catalog.dart';
import 'package:back_to_prayer/data/quran_data.dart';
import 'package:back_to_prayer/data/quran_metadata.dart';
import 'package:back_to_prayer/data/seerah_catalog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Quran integrity', () {
    test('metadata counts match canonical totals', () {
      expect(QuranData.surahs.length, 114);
      expect(QuranMetadata.ayahsPerSurah.length, 114);
      expect(QuranMetadata.totalAyahs, 6236);
      expect(
        QuranMetadata.ayahsPerSurah.reduce((a, b) => a + b),
        6236,
      );
      expect(QuranMetadata.ayahsPerSurah[0], 7); // Al-Fatiha
      expect(QuranMetadata.ayahsPerSurah[1], 286); // Al-Baqarah
      expect(QuranMetadata.ayahsPerSurah[113], 6); // An-Nas
    });

    test('sample Uthmani ayah strings load and match metadata counts', () async {
      final raw = await rootBundle.loadString('assets/quran/uthmani.json');
      final decoded = json.decode(raw);
      expect(decoded, isA<Map>());
      final map = Map<String, dynamic>.from(decoded as Map);
      expect(map.length, 114);

      final fatiha = map['1'];
      expect(fatiha, isA<List>());
      final fatihaAyahs = List<dynamic>.from(fatiha as List);
      expect(fatihaAyahs.length, QuranMetadata.ayahsPerSurah[0]);
      final sample = fatihaAyahs.first.toString();
      expect(sample.trim().isNotEmpty, isTrue);
      expect(sample.contains(RegExp(r'[اأإآء-ي]')), isTrue);

      final baqarah = List<dynamic>.from(map['2'] as List);
      expect(baqarah.length, 286);
      expect(baqarah[254].toString().trim().isNotEmpty, isTrue); // 2:255

      final nas = List<dynamic>.from(map['114'] as List);
      expect(nas.length, 6);

      var total = 0;
      for (var i = 1; i <= 114; i++) {
        final ayahs = List<dynamic>.from(map['$i'] as List);
        expect(ayahs.length, QuranMetadata.ayahsPerSurah[i - 1], reason: 'surah $i');
        total += ayahs.length;
      }
      expect(total, 6236);
    });
  });

  group('Knowledge platform readiness', () {
    test('catalogs are complete navigation scaffolds', () {
      expect(ProphetsCatalog.all.length, 25);
      expect(SeerahCatalog.periods.length, 14);
      expect(SeerahCatalog.periods.first.periodId, 'lineage');
      expect(SeerahCatalog.periods.last.periodId, 'final_days');
    });

    test('More hub exposes knowledge routes as available', () {
      final ids = MoreFeaturesCatalog.features.map((f) => f.id).toSet();
      expect(
        ids,
        containsAll([
          'surah_explanations',
          'prophets',
          'seerah',
          'knowledge_search',
          'nasheed_library',
          'hadith',
          'names_of_allah',
        ]),
      );
      expect(
        MoreFeaturesCatalog.features.where((f) => !f.available),
        isEmpty,
      );
      expect(ids.contains('quran'), isFalse);
    });

    test('educational knowledge packs are published with honest tafsir gate',
        () async {
      final manifest = await KnowledgeManifestLoader().load();
      expect(manifest.version, isNotEmpty);

      final byId = {for (final p in manifest.packs) p.id: p.publishedCount};
      expect(byId['surah_overviews'], 114);
      expect(byId['surah_sections'], 321);
      expect(byId['prophets_index'], 25);
      expect(byId['prophets_chapters'], 130);
      expect(byId['seerah_periods'], 14);
      expect(byId['seerah_chapters'], 42);
      // Educational ayah tafsir promote (Mukhtasar CC BY + Egyptian teaching).
      // Word packs remain empty until separately curated.
      expect(byId['tafsir_ayah'], 6236);
      expect(byId['tafsir_words'], 0);

      final ayahIds = await TafsirRepository().publishedAyahIds();
      expect(ayahIds.length, 6236);
      expect(ayahIds.contains('1:1'), isTrue);
      expect(
        (await SurahExplanationRepository().publishedSurahIds()).length,
        114,
      );
      expect(
        (await ProphetStoryRepository().publishedProphetIds()).length,
        25,
      );
      expect(
        (await SeerahRepository().publishedPeriodIds()).length,
        14,
      );
    });
  });
}
