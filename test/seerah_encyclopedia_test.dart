import 'package:back_to_prayer/core/services/knowledge/seerah_repository.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/data/seerah_catalog.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/knowledge/knowledge.dart';
import 'package:back_to_prayer/providers/seerah_provider.dart';
import 'package:back_to_prayer/screens/seerah/seerah_library_screen.dart';
import 'package:back_to_prayer/screens/seerah/seerah_period_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('catalog lists chronological periods lineage to final days', () {
    expect(
      SeerahCatalog.periods.length,
      SeerahCatalog.expectedPeriodCount,
    );
    final ids = SeerahCatalog.periods.map((e) => e.periodId).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.first, 'lineage');
    expect(ids.last, 'final_days');
    expect(ids, containsAll(['hijrah', 'farewell']));
    for (var i = 1; i < SeerahCatalog.periods.length; i++) {
      expect(
        SeerahCatalog.periods[i].order,
        greaterThan(SeerahCatalog.periods[i - 1].order),
      );
    }
  });

  test('catalog includes seerah feature under knowledge', () {
    final feature =
        MoreFeaturesCatalog.features.firstWhere((f) => f.id == 'seerah');
    expect(feature.route, MoreFeatureRoute.seerah);
    expect(feature.available, isTrue);
    expect(feature.category, MoreFeatureCategory.knowledge);
  });

  test('repository serves published educational Seerah packs', () async {
    final repo = SeerahRepository();
    expect(await repo.period('hijrah'), isNotNull);
    expect(await repo.chaptersForPeriod('hijrah'), isNotEmpty);
    expect((await repo.publishedPeriodIds()).length, 14);
    expect(await repo.hasPublishedContent('hijrah'), isTrue);
    final chapter = await repo.chapter('hijrah:ch:01');
    expect(chapter.available, isTrue);
    expect(chapter.isPublishedVerified, isTrue);
  });

  test('provider progress and chapter bookmarks persist', () async {
    final provider = SeerahProvider();
    await provider.ensureReady();
    expect(provider.publishedPeriodIds.length, 14);
    expect(provider.catalog.length, SeerahCatalog.expectedPeriodCount);

    await provider.markContinue('hijrah', chapterId: 'hijrah:ch:02');
    final cursor = await provider.continueCursor();
    expect(cursor?.id, 'hijrah:ch:02');

    await provider.toggleChapterBookmark('hijrah:ch:02');
    expect(provider.isChapterBookmarked('hijrah:ch:02'), isTrue);

    provider.setQuery('hijrah');
    expect(
      provider.filteredCatalog().any((e) => e.periodId == 'hijrah'),
      isTrue,
    );
  });

  test('detail screen is keyed by periodId', () {
    expect(const SeerahLibraryScreen(), isA<SeerahLibraryScreen>());
    const detail = SeerahPeriodDetailScreen(periodId: 'farewell');
    expect(detail.periodId, 'farewell');
  });

  test('seerah chapter id helper is stable', () {
    expect(KnowledgeIds.seerahChapterId('hijrah', 2), 'hijrah:ch:02');
  });

  test('localization keys resolve in English and Arabic', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'featureSeerah',
      'seerahTitle',
      'seerahUnavailableBody',
      'seerahChapters',
      'seerahPersonalities',
      'seerahStructureNote',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(en.tr(key))));
    }
  });
}
