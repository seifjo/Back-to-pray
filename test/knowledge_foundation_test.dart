import 'dart:convert';
import 'dart:typed_data';

import 'package:back_to_prayer/core/services/knowledge/content_validator.dart';
import 'package:back_to_prayer/core/services/knowledge/knowledge_asset_loader.dart';
import 'package:back_to_prayer/core/services/knowledge/knowledge_manifest.dart';
import 'package:back_to_prayer/core/services/knowledge/knowledge_progress_store.dart';
import 'package:back_to_prayer/core/services/knowledge/prophet_story_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/seerah_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/surah_explanation_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/tafsir_repository.dart';
import 'package:back_to_prayer/data/quran_metadata.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/knowledge/knowledge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('KnowledgeIds', () {
    test('builds and parses ayah/word ids', () {
      expect(KnowledgeIds.ayahId(2, 255), '2:255');
      expect(KnowledgeIds.parseAyahId('2:255')?.surahId, 2);
      expect(KnowledgeIds.parseAyahId('2:255')?.ayahNumber, 255);
      expect(KnowledgeIds.parseAyahId('bad'), isNull);
      expect(KnowledgeIds.parseWordId('1:1:0')?.wordIndex, 0);
      expect(KnowledgeIds.parseWordId('1:1:-1'), isNull);
    });
  });

  group('KnowledgeContentValidator', () {
    final validator = KnowledgeContentValidator();

    test('matches QuranMetadata ayah counts', () {
      expect(validator.expectedAyahCount(1), 7);
      expect(validator.expectedAyahCount(2), 286);
      expect(validator.expectedAyahCount(114), 6);
      expect(validator.ayahExists(1, 7), isTrue);
      expect(validator.ayahExists(1, 8), isFalse);
      expect(QuranMetadata.totalAyahs, 6236);
    });

    test('rejects published content without dual Arabic layers or sources', () {
      final result = validator.validatePublishRequirements(
        status: ContentStatus.published,
        body: const DualLayerText(classicalAr: 'فقط'),
        sources: const [],
      );
      expect(result.ok, isFalse);
      expect(result.errors.length, greaterThanOrEqualTo(2));
    });

    test('accepts draft incomplete content', () {
      final result = validator.validatePublishRequirements(
        status: ContentStatus.draft,
        body: const DualLayerText(),
        sources: const [],
      );
      expect(result.ok, isTrue);
    });

    test('validates published ayah tafsir with sources and layers', () {
      final ok = validator.validateAyahTafsir(
        AyahTafsir(
          ayahId: '1:1',
          surahId: 1,
          ayahNumber: 1,
          available: true,
          status: ContentStatus.published,
          body: const DualLayerText(
            classicalAr: 'بسم الله',
            egyptianAr: 'بنبدأ باسم الله',
          ),
          sources: const [
            SourceReference(sourceId: 'test_source', nameEn: 'Test'),
          ],
        ),
      );
      expect(ok.ok, isTrue);
    });

    test('tokenizeAyah does not invent tokens', () {
      final tokens = KnowledgeContentValidator.tokenizeAyah('بِسْمِ اللَّهِ');
      expect(tokens.length, 2);
      expect(tokens.first, contains('بِسْمِ'));
    });
  });

  group('Repositories with bundled knowledge packs', () {
    test('manifest loads and educational ayah tafsir is gated as published',
        () async {
      final repo = TafsirRepository();
      final manifest = await repo.manifest();
      expect(manifest.version, isNotEmpty);
      expect(manifest.packById('tafsir_ayah'), isNotNull);

      final tafsir = await repo.ayahTafsir('1:1');
      expect(tafsir.available, isTrue);
      expect(tafsir.isPublishedVerified, isTrue);
      expect(tafsir.body.hasRequiredArabicLayers, isTrue);

      final missing = await repo.ayahTafsir('999:1');
      expect(missing.available, isFalse);

      expect(await repo.publishedAyahIds(), isNotEmpty);
    });

    test('surah/prophet/seerah repos serve educational published packs',
        () async {
      final surahRepo = SurahExplanationRepository();
      final overview = await surahRepo.overview(1);
      expect(overview.available, isTrue);
      expect(await surahRepo.sections(1), isNotEmpty);

      final prophetRepo = ProphetStoryRepository();
      expect((await prophetRepo.publishedProphets()).length, 25);
      expect((await prophetRepo.prophet('musa')).available, isTrue);

      final seerahRepo = SeerahRepository();
      expect((await seerahRepo.publishedPeriods()).length, 14);
      expect((await seerahRepo.chapter('hijrah:ch:01')).available, isTrue);
    });
  });

  group('In-memory published filtering', () {
    test('only published records surface from custom loader', () async {
      final bundle = _MapAssetBundle({
        KnowledgeManifestLoader.assetPath: jsonEncode({
          'version': '9.9.9',
          'license_note': 'test',
          'packs': [
            {
              'id': 'tafsir_ayah',
              'kind': 'tafsir_ayah',
              'path': 'assets/knowledge/tafsir/ayah_index.json',
              'version': '9.9.9',
              'published_count': 1,
            },
          ],
        }),
        'assets/knowledge/tafsir/ayah_index.json': jsonEncode({
          'items': [
            {
              'ayah_id': '1:1',
              'surah_id': 1,
              'ayah_number': 1,
              'status': 'draft',
              'body': {
                'classical_ar': 'مسودة',
                'egyptian_ar': 'مسودة',
              },
              'sources': [
                {'source_id': 'x'},
              ],
            },
            {
              'ayah_id': '1:2',
              'surah_id': 1,
              'ayah_number': 2,
              'status': 'published',
              'body': {
                'classical_ar': 'الحمد لله',
                'egyptian_ar': 'الحمد كله لله',
              },
              'sources': [
                {
                  'source_id': 'ibn_kathir',
                  'name_ar': 'ابن كثير',
                  'name_en': 'Ibn Kathir',
                },
              ],
            },
          ],
        }),
        'assets/knowledge/tafsir/words_index.json': jsonEncode({'items': []}),
      });

      final repo = TafsirRepository(
        loader: KnowledgeAssetLoader(bundle: bundle),
        manifestLoader: KnowledgeManifestLoader(),
      );
      // Force manifest loader to use same bundle by loading via repo's loader path:
      // TafsirRepository.manifest uses KnowledgeManifestLoader.load(bundle: _loader.bundle)
      final draft = await repo.ayahTafsir('1:1');
      final published = await repo.ayahTafsir('1:2');
      expect(draft.available, isFalse);
      expect(published.available, isTrue);
      expect(published.body.classicalAr, 'الحمد لله');
      expect(await repo.publishedAyahIds(), ['1:2']);
    });
  });

  group('KnowledgeProgressStore', () {
    test('persists cursor and bookmarks', () async {
      final store = KnowledgeProgressStore();
      await store.saveCursor(KnowledgeProgressKeys.tafsirProgress, '1:1');
      final cursor =
          await store.loadCursor(KnowledgeProgressKeys.tafsirProgress);
      expect(cursor?.id, '1:1');

      final added = await store.toggleBookmark(
        KnowledgeProgressKeys.tafsirBookmarks,
        '1:1',
      );
      expect(added, isTrue);
      expect(
        await store.loadBookmarks(KnowledgeProgressKeys.tafsirBookmarks),
        {'1:1'},
      );
      final removed = await store.toggleBookmark(
        KnowledgeProgressKeys.tafsirBookmarks,
        '1:1',
      );
      expect(removed, isFalse);
    });
  });

  test('localization keys resolve', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    for (final key in const [
      'knowledgeUnavailableTitle',
      'knowledgeUnavailableBody',
      'knowledgeRetry',
    ]) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(en.tr(key))));
    }
  });
}

class _MapAssetBundle extends CachingAssetBundle {
  _MapAssetBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final value = _assets[key];
    if (value == null) {
      throw FlutterError('Missing asset $key');
    }
    final bytes = utf8.encode(value);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = _assets[key];
    if (value == null) {
      throw FlutterError('Missing asset $key');
    }
    return value;
  }
}
