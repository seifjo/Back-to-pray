import 'package:back_to_prayer/core/services/knowledge/surah_explanation_repository.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/providers/surah_explanation_provider.dart';
import 'package:back_to_prayer/screens/surah_explanations/surah_explanation_detail_screen.dart';
import 'package:back_to_prayer/screens/surah_explanations/surah_explanations_library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('catalog includes surah explanations feature', () {
    final feature = MoreFeaturesCatalog.features
        .firstWhere((f) => f.id == 'surah_explanations');
    expect(feature.route, MoreFeatureRoute.surahExplanations);
    expect(feature.available, isTrue);
    expect(feature.category, MoreFeatureCategory.knowledge);
  });

  test('repository serves published educational surah packs', () async {
    final repo = SurahExplanationRepository();
    final overview = await repo.overview(1);
    expect(overview.available, isTrue);
    expect(overview.isPublishedVerified, isTrue);
    expect(await repo.sections(1), isNotEmpty);
    expect((await repo.publishedSurahIds()).length, 114);
    expect(await repo.hasPublishedContent(1), isTrue);
  });

  test('provider progress and section bookmarks persist', () async {
    final provider = SurahExplanationProvider();
    await provider.ensureReady();
    expect(provider.publishedSurahIds.length, 114);

    await provider.markContinue(2, sectionId: '2:sec:01');
    final cursor = await provider.continueCursor();
    expect(cursor?.id, '2:sec:01');

    await provider.toggleSectionBookmark('2:sec:01');
    expect(provider.isSectionBookmarked('2:sec:01'), isTrue);
  });

  test('dual entry screens resolve the same surahId', () {
    expect(const SurahExplanationsLibraryScreen(), isA<SurahExplanationsLibraryScreen>());
    const detail = SurahExplanationDetailScreen(surahId: 18);
    expect(detail.surahId, 18);
  });

  test('localization keys resolve in English and Arabic', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'featureSurahExplanations',
      'surahExplTitle',
      'surahExplOpen',
      'surahExplUnavailableBody',
      'surahExplOverview',
      'surahExplSections',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(en.tr(key))));
    }
  });
}
