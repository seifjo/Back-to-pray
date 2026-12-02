import 'package:back_to_prayer/core/services/knowledge/prophet_story_repository.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/data/prophets_catalog.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/knowledge/knowledge.dart';
import 'package:back_to_prayer/providers/prophet_stories_provider.dart';
import 'package:back_to_prayer/screens/prophets/prophet_detail_screen.dart';
import 'package:back_to_prayer/screens/prophets/prophets_library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('catalog lists exactly 25 unique prophet ids', () {
    expect(ProphetsCatalog.all.length, ProphetsCatalog.expectedCount);
    final ids = ProphetsCatalog.all.map((e) => e.prophetId).toSet();
    expect(ids.length, 25);
    expect(ProphetsCatalog.all.first.prophetId, 'adam');
    expect(ProphetsCatalog.all.last.prophetId, 'muhammad');
    expect(ProphetsCatalog.byId('musa')?.nameEn, 'Musa');
  });

  test('catalog includes prophets feature under knowledge', () {
    final feature =
        MoreFeaturesCatalog.features.firstWhere((f) => f.id == 'prophets');
    expect(feature.route, MoreFeatureRoute.prophets);
    expect(feature.available, isTrue);
    expect(feature.category, MoreFeatureCategory.knowledge);
  });

  test('repository serves published educational prophet packs', () async {
    final repo = ProphetStoryRepository();
    final profile = await repo.prophet('musa');
    expect(profile.available, isTrue);
    expect(profile.isPublishedVerified, isTrue);
    expect(await repo.chapters('musa'), isNotEmpty);
    expect((await repo.publishedProphetIds()).length, 25);
    expect(await repo.hasPublishedContent('musa'), isTrue);
  });

  test('concurrent chapter loads do not duplicate Adam chapters', () async {
    final repo = ProphetStoryRepository();
    final results = await Future.wait([
      repo.chapters('adam'),
      repo.chapters('adam'),
      repo.prophet('adam'),
      repo.chapters('adam'),
    ]);
    final chapters = results[0] as List<ProphetStoryChapter>;
    final again = results[3] as List<ProphetStoryChapter>;
    expect(chapters.length, 7);
    expect(again.length, 7);
    final ids = chapters.map((c) => c.chapterId).toSet();
    expect(ids.length, chapters.length);
    final titles = chapters.map((c) => c.titleAr).toSet();
    expect(titles.length, chapters.length);
  });

  test('provider progress and chapter bookmarks persist', () async {
    final provider = ProphetStoriesProvider();
    await provider.ensureReady();
    expect(provider.publishedProphetIds.length, 25);
    expect(provider.catalog.length, 25);

    await provider.markContinue('musa', chapterId: 'musa:ch:01');
    final cursor = await provider.continueCursor();
    expect(cursor?.id, 'musa:ch:01');

    await provider.toggleChapterBookmark('musa:ch:01');
    expect(provider.isChapterBookmarked('musa:ch:01'), isTrue);

    provider.setQuery('mus');
    expect(provider.filteredCatalog().any((e) => e.prophetId == 'musa'), isTrue);
  });

  test('detail screen is keyed by prophetId', () {
    expect(const ProphetsLibraryScreen(), isA<ProphetsLibraryScreen>());
    const detail = ProphetDetailScreen(prophetId: 'ibrahim');
    expect(detail.prophetId, 'ibrahim');
  });

  test('knowledge chapter id helper is stable', () {
    expect(KnowledgeIds.prophetChapterId('musa', 3), 'musa:ch:03');
  });

  test('localization keys resolve in English and Arabic', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'featureProphets',
      'prophetsTitle',
      'prophetsUnavailableBody',
      'prophetsChapters',
      'prophetsQuranRefs',
      'prophetsChronologyNote',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(en.tr(key))));
    }
  });
}
