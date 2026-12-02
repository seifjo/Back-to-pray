import 'package:back_to_prayer/core/navigation/more_feature_navigator.dart';
import 'package:back_to_prayer/core/services/more_quick_access_store.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/features/hifz/screens/hifz_feature_screen.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/screens/more/more_category_screen.dart';
import 'package:back_to_prayer/screens/more/more_features_screen.dart';
import 'package:back_to_prayer/widgets/more/category_card.dart';
import 'package:back_to_prayer/widgets/more/feature_card.dart';
import 'package:back_to_prayer/widgets/more/more_menu_button.dart';
import 'package:back_to_prayer/widgets/more/more_navigation_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:back_to_prayer/providers/app_settings_provider.dart';
import 'package:back_to_prayer/providers/continue_reading_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('feature search matches English and Arabic names', () {
    expect(MoreFeaturesCatalog.search('qibla').map((f) => f.id), ['qibla']);
    expect(MoreFeaturesCatalog.search('القبلة').map((f) => f.id), ['qibla']);
    expect(
      MoreFeaturesCatalog.search('adhkar').map((f) => f.id),
      contains('adhkar'),
    );
    expect(
      MoreFeaturesCatalog.search('الأذكار').map((f) => f.id),
      contains('adhkar'),
    );
    expect(MoreFeaturesCatalog.search('xyz-missing'), isEmpty);
  });

  test('category search matches titles and aliases', () {
    expect(
      MoreFeaturesCatalog.searchCategories('knowledge').map((c) => c.category),
      contains(MoreFeatureCategory.knowledge),
    );
    expect(
      MoreFeaturesCatalog.searchCategories('رحلة').map((c) => c.category),
      contains(MoreFeatureCategory.journey),
    );
  });

  test('grouped search keeps category keys and drops empty sections later', () {
    final grouped = MoreFeaturesCatalog.grouped('tasbeeh');
    expect(grouped[MoreFeatureCategory.worship]!.single.id, 'tasbeeh');
    expect(grouped[MoreFeatureCategory.knowledge], isEmpty);
    expect(grouped[MoreFeatureCategory.tools], isEmpty);
    expect(grouped[MoreFeatureCategory.journey], isEmpty);
    expect(grouped[MoreFeatureCategory.library], isEmpty);
  });

  test('final category mapping covers all catalog features once', () {
    expect(MoreFeaturesCatalog.categories.length, 5);
    final ids = <String>{};
    for (final category in MoreFeatureCategory.values) {
      for (final feature in MoreFeaturesCatalog.featuresIn(category)) {
        expect(ids.add(feature.id), isTrue);
        expect(feature.category, category);
      }
    }
    expect(ids.length, MoreFeaturesCatalog.features.length);
    expect(
      MoreFeaturesCatalog.featuresIn(MoreFeatureCategory.journey).map((f) => f.id),
      containsAll(['journeys', 'achievements']),
    );
    expect(
      MoreFeaturesCatalog.featuresIn(MoreFeatureCategory.library).map((f) => f.id),
      ['saved_library'],
    );
  });

  test('catalog never lists a Quran reader duplicate', () {
    expect(
      MoreFeaturesCatalog.features.any(
        (feature) =>
            feature.id == 'quran' ||
            feature.route.name.toLowerCase() == 'quran',
      ),
      isFalse,
    );
    expect(
      MoreFeaturesCatalog.features.map((f) => f.id),
      containsAll(['race', 'journeys']),
    );
  });

  test('existing features are marked available for navigation', () {
    final available = MoreFeaturesCatalog.features
        .where((feature) => feature.available)
        .map((feature) => feature.id)
        .toSet();
    expect(
      available,
      containsAll(['adhkar', 'journeys', 'qibla', 'worship_tracker']),
    );
    for (final route in MoreFeatureRoute.values) {
      expect(() => MoreFeatureNavigator.pageFor(route), returnsNormally);
    }
  });

  test('Hifz entry is searchable in both languages and navigates', () {
    expect(
      MoreFeaturesCatalog.search('hifz').map((f) => f.id),
      contains('quran_hifz'),
    );
    expect(
      MoreFeaturesCatalog.search('حفظ').map((f) => f.id),
      contains('quran_hifz'),
    );
    final feature = MoreFeaturesCatalog.byId('quran_hifz');
    expect(feature, isNotNull);
    expect(feature!.category, MoreFeatureCategory.worship);
    expect(feature.route, MoreFeatureRoute.quranHifz);
    expect(feature.available, isTrue);
    expect(
      MoreFeatureNavigator.pageFor(MoreFeatureRoute.quranHifz),
      isA<HifzFeatureScreen>(),
    );
  });

  test('every More card has a premium illustration under feature_illustrations',
      () {
    for (final feature in MoreFeaturesCatalog.features) {
      expect(
        feature.imageAsset.startsWith('assets/feature_illustrations/'),
        isTrue,
      );
      expect(feature.imageAsset.endsWith('.webp'), isTrue);
      expect(feature.imageSemanticEn.trim(), isNotEmpty);
    }
    final ids = MoreFeaturesCatalog.features.map((f) => f.id).toSet();
    expect(ids.length, MoreFeaturesCatalog.features.length);
    final assets = MoreFeaturesCatalog.features.map((f) => f.imageAsset).toSet();
    expect(assets.length, MoreFeaturesCatalog.features.length);
  });

  test('quick access pin persistence roundtrips', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MoreQuickAccessStore();
    await store.ensureLoaded();
    expect(store.isPinned('qibla'), isFalse);
    await store.togglePin('qibla');
    expect(store.isPinned('qibla'), isTrue);
    expect(store.quickAccessFeatures().first.id, 'qibla');
    await store.togglePin('qibla');
    expect(store.isPinned('qibla'), isFalse);
  });

  testWidgets('More dashboard shows categories and opens the shared menu',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final scaffoldKey = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
          ChangeNotifierProvider(create: (_) => ContinueReadingProvider()),
          ChangeNotifierProvider(
            create: (_) => MoreQuickAccessStore()..ensureLoaded(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MoreMenuScope(
            openMenu: () => scaffoldKey.currentState?.openDrawer(),
            child: Scaffold(
              key: scaffoldKey,
              drawer: const MoreNavigationDrawer(),
              body: const MoreFeaturesScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byType(MoreFeaturesScreen), findsOneWidget);
    expect(find.byType(CategoryCard), findsNWidgets(5));

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MoreNavigationDrawer), findsOneWidget);
    expect(find.text('Browse More'), findsOneWidget);
  });

  testWidgets('category page renders FeatureCards for Tools', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
          ChangeNotifierProvider(create: (_) => ContinueReadingProvider()),
          ChangeNotifierProvider(
            create: (_) => MoreQuickAccessStore()..ensureLoaded(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const MoreCategoryScreen(category: MoreFeatureCategory.tools),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MoreCategoryScreen), findsOneWidget);
    expect(find.byType(FeatureCard), findsWidgets);
  });

  testWidgets('More Features search filters feature cards and clears',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
          ChangeNotifierProvider(create: (_) => ContinueReadingProvider()),
          ChangeNotifierProvider(
            create: (_) => MoreQuickAccessStore()..ensureLoaded(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const MoreFeaturesScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(CategoryCard), findsWidgets);

    await tester.enterText(find.byType(TextField), 'xyz-missing');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FeatureCard), findsNothing);
    expect(find.byType(CategoryCard), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CategoryCard), findsNWidgets(5));
  });
}
