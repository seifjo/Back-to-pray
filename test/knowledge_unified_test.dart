import 'package:back_to_prayer/core/services/knowledge/knowledge_progress_store.dart';
import 'package:back_to_prayer/core/services/knowledge/knowledge_search_repository.dart';
import 'package:back_to_prayer/core/services/knowledge/knowledge_share.dart';
import 'package:back_to_prayer/core/services/saved_library_repository.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/saved_library.dart';
import 'package:back_to_prayer/providers/continue_reading_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('catalog includes knowledge search feature', () {
    final feature = MoreFeaturesCatalog.features
        .firstWhere((f) => f.id == 'knowledge_search');
    expect(feature.route, MoreFeatureRoute.knowledgeSearch);
    expect(feature.available, isTrue);
  });

  test('search finds surah, prophet, seerah, and ayah id', () async {
    final repo = KnowledgeSearchRepository();
    final musa = await repo.search('musa');
    expect(musa.any((h) => h.kind == KnowledgeSearchKind.prophet), isTrue);

    final hijrah = await repo.search('hijrah');
    expect(
      hijrah.any((h) => h.kind == KnowledgeSearchKind.seerahPeriod),
      isTrue,
    );

    final fatiha = await repo.search('fatiha');
    expect(fatiha.any((h) => h.kind == KnowledgeSearchKind.surah), isTrue);

    final ayah = await repo.search('2:255');
    expect(ayah.any((h) => h.kind == KnowledgeSearchKind.ayahTafsir), isTrue);
  });

  test('share attribution always appends AlNoor line', () {
    final text = KnowledgeShare.withAttribution(
      'نص تجريبي',
      english: true,
    );
    expect(text, contains(KnowledgeShare.attributionLine));
  });

  test('saved library aggregates knowledge bookmarks', () async {
    final progress = KnowledgeProgressStore();
    await progress.toggleBookmark(
      KnowledgeProgressKeys.tafsirBookmarks,
      '2:255',
    );
    await progress.toggleBookmark(
      KnowledgeProgressKeys.prophetChapterBookmarks,
      'musa:ch:01',
    );
    await progress.toggleBookmark(
      KnowledgeProgressKeys.seerahChapterBookmarks,
      'hijrah:ch:02',
    );
    await progress.toggleBookmark(
      KnowledgeProgressKeys.surahSectionBookmarks,
      '18:sec:01',
    );

    final items = await SavedLibraryRepository(
      knowledgeProgress: progress,
      clock: () => DateTime(2026, 11, 17),
    ).loadItems();

    expect(
      items.any((i) => i.type == SavedContentType.ayahTafsir),
      isTrue,
    );
    expect(
      items.any((i) => i.type == SavedContentType.prophetChapter),
      isTrue,
    );
    expect(
      items.any((i) => i.type == SavedContentType.seerahChapter),
      isTrue,
    );
    expect(
      items.any((i) => i.type == SavedContentType.surahSection),
      isTrue,
    );
  });

  test('continue reading surfaces cursors from knowledge modules', () async {
    final progress = KnowledgeProgressStore();
    await progress.saveCursor(KnowledgeProgressKeys.tafsirProgress, '1:1');
    await progress.saveCursor(
      KnowledgeProgressKeys.prophetProgress,
      'musa:ch:01',
    );

    final provider = ContinueReadingProvider(progressStore: progress);
    await provider.refresh();
    expect(provider.entries.length, 2);
    expect(
      provider.entries.map((e) => e.domain).toSet(),
      containsAll([
        ContinueReadingDomain.tafsir,
        ContinueReadingDomain.prophet,
      ]),
    );
  });

  test('removing knowledge bookmark clears progress store', () async {
    final progress = KnowledgeProgressStore();
    await progress.toggleBookmark(
      KnowledgeProgressKeys.tafsirBookmarks,
      '1:1',
    );
    final repo = SavedLibraryRepository(
      knowledgeProgress: progress,
      clock: () => DateTime(2026, 11, 17),
    );
    final items = await repo.loadItems();
    final item = items.firstWhere((i) => i.type == SavedContentType.ayahTafsir);
    await repo.remove(item);
    final left =
        await progress.loadBookmarks(KnowledgeProgressKeys.tafsirBookmarks);
    expect(left.contains('1:1'), isFalse);
  });

  test('localization keys resolve in English and Arabic', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'featureKnowledgeSearch',
      'knowledgeSearchTitle',
      'continueReadingTitle',
      'savedFilterTafsir',
      'savedFilterSeerah',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(en.tr(key))));
    }
  });
}
