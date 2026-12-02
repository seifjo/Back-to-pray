import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Groups shown on the More Features hub.
enum MoreFeatureCategory {
  worship,
  knowledge,
  tools,
  journey,
  library,
}

/// How a hub card opens its destination.
enum MoreFeatureRoute {
  adhkar,
  tasbeeh,
  duaLibrary,
  worshipTracker,
  journeys,
  race,
  achievements,
  hadith,
  namesOfAllah,
  surahExplanations,
  prophets,
  seerah,
  knowledgeSearch,
  quiz,
  hijriCalendar,
  savedLibrary,
  nasheedLibrary,
  qibla,
  quranHifz,
}

/// Category metadata for dashboard + drawer.
class MoreCategoryInfo {
  final MoreFeatureCategory category;
  final String titleKey;
  final String descriptionKey;
  final IconData icon;
  final Color accent;
  final List<String> searchAliasesEn;
  final List<String> searchAliasesAr;

  const MoreCategoryInfo({
    required this.category,
    required this.titleKey,
    required this.descriptionKey,
    required this.icon,
    required this.accent,
    this.searchAliasesEn = const [],
    this.searchAliasesAr = const [],
  });
}

/// One card on the More Features hub.
class MoreFeature {
  final String id;
  final MoreFeatureCategory category;
  final MoreFeatureRoute route;
  final String nameKey;
  final String descriptionKey;
  final IconData icon;
  final Color accent;
  final bool available;

  /// Local optimized thumbnail under `assets/images/more/`.
  final String imageAsset;

  /// Short English accessibility description of the artwork (not the feature).
  final String imageSemanticEn;

  /// Extra search aliases (en/ar mixed ok).
  final List<String> aliases;

  const MoreFeature({
    required this.id,
    required this.category,
    required this.route,
    required this.nameKey,
    required this.descriptionKey,
    required this.icon,
    required this.accent,
    required this.available,
    required this.imageAsset,
    required this.imageSemanticEn,
    this.aliases = const [],
  });

  bool matchesQuery(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return true;
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    final haystack = [
      en.tr(nameKey),
      ar.tr(nameKey),
      en.tr(descriptionKey),
      ar.tr(descriptionKey),
      id,
      ...aliases,
    ].join(' ').toLowerCase();
    return haystack.contains(trimmed);
  }
}

/// Catalog of hub features. Quran stays on the main tab and is not listed here.
class MoreFeaturesCatalog {
  static const categoryTitleKeys = {
    MoreFeatureCategory.worship: 'moreCatWorship',
    MoreFeatureCategory.knowledge: 'moreCatKnowledge',
    MoreFeatureCategory.tools: 'moreCatTools',
    MoreFeatureCategory.journey: 'moreCatJourney',
    MoreFeatureCategory.library: 'moreCatLibrary',
  };

  static const categories = <MoreCategoryInfo>[
    MoreCategoryInfo(
      category: MoreFeatureCategory.worship,
      titleKey: 'moreCatWorship',
      descriptionKey: 'moreCatWorshipDesc',
      icon: Icons.mosque_outlined,
      accent: Color(0xFF0D7377),
      searchAliasesEn: ['worship', 'adhkar', 'prayer tools', 'tasbeeh'],
      searchAliasesAr: ['عبادة', 'أذكار', 'تسبيح'],
    ),
    MoreCategoryInfo(
      category: MoreFeatureCategory.knowledge,
      titleKey: 'moreCatKnowledge',
      descriptionKey: 'moreCatKnowledgeDesc',
      icon: Icons.menu_book_rounded,
      accent: Color(0xFF8B6F47),
      searchAliasesEn: ['knowledge', 'tafsir', 'prophets', 'quiz', 'hadith'],
      searchAliasesAr: ['معرفة', 'تفسير', 'أنبياء', 'حديث', 'اختبار'],
    ),
    MoreCategoryInfo(
      category: MoreFeatureCategory.tools,
      titleKey: 'moreCatTools',
      descriptionKey: 'moreCatToolsDesc',
      icon: Icons.explore_rounded,
      accent: Color(0xFF14A3A8),
      searchAliasesEn: ['tools', 'qibla', 'hijri', 'calendar'],
      searchAliasesAr: ['أدوات', 'قبلة', 'هجري'],
    ),
    MoreCategoryInfo(
      category: MoreFeatureCategory.journey,
      titleKey: 'moreCatJourney',
      descriptionKey: 'moreCatJourneyDesc',
      icon: Icons.self_improvement_rounded,
      accent: Color(0xFF45B8AC),
      searchAliasesEn: ['journey', 'achievements', 'recovery', 'progress'],
      searchAliasesAr: ['رحلة', 'إنجازات', 'تعافي', 'تقدم'],
    ),
    MoreCategoryInfo(
      category: MoreFeatureCategory.library,
      titleKey: 'moreCatLibrary',
      descriptionKey: 'moreCatLibraryDesc',
      icon: Icons.bookmarks_rounded,
      accent: Color(0xFFB42318),
      searchAliasesEn: ['library', 'saved', 'bookmarks', 'favorites'],
      searchAliasesAr: ['مكتبة', 'محفوظات', 'مفضلة'],
    ),
  ];

  /// Premium 3D illustrations extracted from the supplied reference sheets.
  static const _img = 'assets/feature_illustrations';

  static const features = <MoreFeature>[
    MoreFeature(
      id: 'adhkar',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.adhkar,
      nameKey: 'featureAdhkar',
      descriptionKey: 'featureAdhkarDesc',
      icon: Icons.auto_stories_rounded,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/adhkar.webp',
      imageSemanticEn: 'Golden prayer beads with a single green leaf',
      aliases: ['dhikr', 'remembrance'],
    ),
    MoreFeature(
      id: 'tasbeeh',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.tasbeeh,
      nameKey: 'featureTasbeeh',
      descriptionKey: 'featureTasbeehDesc',
      icon: Icons.fingerprint_rounded,
      accent: Color(0xFFD4AF37),
      available: true,
      imageAsset: '$_img/digital_tasbeeh.webp',
      imageSemanticEn: 'Amber tasbeeh beads with green leaves',
      aliases: ['counter', 'beads'],
    ),
    MoreFeature(
      id: 'dua_library',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.duaLibrary,
      nameKey: 'featureDuaLibrary',
      descriptionKey: 'featureDuaLibraryDesc',
      icon: Icons.menu_book_rounded,
      accent: Color(0xFF5B8C5A),
      available: true,
      imageAsset: '$_img/dua_library.webp',
      imageSemanticEn: 'Open hands raised in dua with warm light',
      aliases: ['supplication', 'دعاء'],
    ),
    MoreFeature(
      id: 'worship_tracker',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.worshipTracker,
      nameKey: 'featureWorshipTracker',
      descriptionKey: 'featureWorshipTrackerDesc',
      icon: Icons.track_changes_rounded,
      accent: Color(0xFF6B5B95),
      available: true,
      imageAsset: '$_img/worship_tracker.webp',
      imageSemanticEn: 'Clipboard checklist with pencil for daily worship',
    ),
    MoreFeature(
      id: 'race',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.race,
      nameKey: 'featureRace',
      descriptionKey: 'featureRaceDesc',
      icon: Icons.groups_rounded,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/quran_race.webp',
      imageSemanticEn: 'Open Quran on a wooden rehal with soft glow',
    ),
    MoreFeature(
      id: 'quran_hifz',
      category: MoreFeatureCategory.worship,
      route: MoreFeatureRoute.quranHifz,
      nameKey: 'featureQuranHifz',
      descriptionKey: 'featureQuranHifzDesc',
      icon: Icons.menu_book_rounded,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/quran_hifz.webp',
      imageSemanticEn: 'Open Quran with crescent light and progress motif',
      aliases: ['hifz', 'memorization', 'تحفيظ', 'حفظ القرآن'],
    ),
    MoreFeature(
      id: 'hadith',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.hadith,
      nameKey: 'featureHadith',
      descriptionKey: 'featureHadithDesc',
      icon: Icons.history_edu_rounded,
      accent: Color(0xFF8B6F47),
      available: true,
      imageAsset: '$_img/hadith_library.webp',
      imageSemanticEn: 'Stack of ornate gold-patterned Islamic books',
    ),
    MoreFeature(
      id: 'names_of_allah',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.namesOfAllah,
      nameKey: 'featureNamesOfAllah',
      descriptionKey: 'featureNamesOfAllahDesc',
      icon: Icons.brightness_5_rounded,
      accent: Color(0xFFC9A227),
      available: true,
      imageAsset: '$_img/allah_names.webp',
      imageSemanticEn: 'Gold Allah calligraphy in an ornate medallion',
      aliases: ['asma', '99 names'],
    ),
    MoreFeature(
      id: 'surah_explanations',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.surahExplanations,
      nameKey: 'featureSurahExplanations',
      descriptionKey: 'featureSurahExplanationsDesc',
      icon: Icons.auto_stories_outlined,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/surah_explanations.webp',
      imageSemanticEn: 'Blue book with gold Rub el Hizb emblem',
      aliases: ['tafsir', 'surah'],
    ),
    MoreFeature(
      id: 'prophets',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.prophets,
      nameKey: 'featureProphets',
      descriptionKey: 'featureProphetsDesc',
      icon: Icons.auto_awesome_outlined,
      accent: Color(0xFF8B6F47),
      available: true,
      imageAsset: '$_img/prophets_stories.webp',
      imageSemanticEn: 'Ancient scroll and quill — symbolic prophetic stories',
    ),
    MoreFeature(
      id: 'seerah',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.seerah,
      nameKey: 'featureSeerah',
      descriptionKey: 'featureSeerahDesc',
      icon: Icons.timeline_rounded,
      accent: Color(0xFF5B8C5A),
      available: true,
      imageAsset: '$_img/prophet_seerah.webp',
      imageSemanticEn: 'Al-Masjid an-Nabawi green dome architecture',
    ),
    MoreFeature(
      id: 'knowledge_search',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.knowledgeSearch,
      nameKey: 'featureKnowledgeSearch',
      descriptionKey: 'featureKnowledgeSearchDesc',
      icon: Icons.manage_search_rounded,
      accent: Color(0xFF3D7EA6),
      available: true,
      imageAsset: '$_img/knowledge_search.webp',
      imageSemanticEn: 'Magnifying glass over an open book',
    ),
    MoreFeature(
      id: 'quiz',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.quiz,
      nameKey: 'featureQuiz',
      descriptionKey: 'featureQuizDesc',
      icon: Icons.quiz_rounded,
      accent: Color(0xFF3D7EA6),
      available: true,
      imageAsset: '$_img/islamic_quiz.webp',
      imageSemanticEn: 'Glowing lightbulb above quiz question cards',
    ),
    MoreFeature(
      id: 'nasheed_library',
      category: MoreFeatureCategory.knowledge,
      route: MoreFeatureRoute.nasheedLibrary,
      nameKey: 'featureNasheedLibrary',
      descriptionKey: 'featureNasheedLibraryDesc',
      icon: Icons.library_music_rounded,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/nasheed_library.webp',
      imageSemanticEn: 'Blue headphones over a play button with notes',
      aliases: ['nasheed', 'audio'],
    ),
    MoreFeature(
      id: 'hijri_calendar',
      category: MoreFeatureCategory.tools,
      route: MoreFeatureRoute.hijriCalendar,
      nameKey: 'featureHijri',
      descriptionKey: 'featureHijriDesc',
      icon: Icons.calendar_month_rounded,
      accent: Color(0xFF0D7377),
      available: true,
      imageAsset: '$_img/hijri_calendar.webp',
      imageSemanticEn: 'Desk calendar with crescent moon and clock',
    ),
    MoreFeature(
      id: 'qibla',
      category: MoreFeatureCategory.tools,
      route: MoreFeatureRoute.qibla,
      nameKey: 'featureQibla',
      descriptionKey: 'featureQiblaDesc',
      icon: Icons.explore_rounded,
      accent: Color(0xFF14A3A8),
      available: true,
      imageAsset: '$_img/qibla.webp',
      imageSemanticEn: 'Gold compass with mosque silhouette on the dial',
    ),
    MoreFeature(
      id: 'journeys',
      category: MoreFeatureCategory.journey,
      route: MoreFeatureRoute.journeys,
      nameKey: 'featureJourneys',
      descriptionKey: 'featureJourneysDesc',
      icon: Icons.self_improvement_rounded,
      accent: Color(0xFF45B8AC),
      available: true,
      imageAsset: '$_img/islamic_journeys.webp',
      imageSemanticEn: 'Folded map with path and location pin',
      aliases: ['recovery', 'spiritual journey'],
    ),
    MoreFeature(
      id: 'achievements',
      category: MoreFeatureCategory.journey,
      route: MoreFeatureRoute.achievements,
      nameKey: 'featureAchievements',
      descriptionKey: 'featureAchievementsDesc',
      icon: Icons.emoji_events_rounded,
      accent: Color(0xFFD4AF37),
      available: true,
      imageAsset: '$_img/achievements.webp',
      imageSemanticEn: 'Gold trophy cup with laurel wreath',
    ),
    MoreFeature(
      id: 'saved_library',
      category: MoreFeatureCategory.library,
      route: MoreFeatureRoute.savedLibrary,
      nameKey: 'featureSavedLibrary',
      descriptionKey: 'featureSavedLibraryDesc',
      icon: Icons.bookmarks_rounded,
      accent: Color(0xFFB42318),
      available: true,
      imageAsset: '$_img/saved_library.webp',
      imageSemanticEn: 'Orange folder with star for saved content',
      aliases: ['bookmarks', 'favorites'],
    ),
  ];

  static MoreCategoryInfo infoFor(MoreFeatureCategory category) {
    return categories.firstWhere((c) => c.category == category);
  }

  static List<MoreFeature> featuresIn(MoreFeatureCategory category) {
    return features.where((f) => f.category == category).toList();
  }

  static MoreFeature? byId(String id) {
    for (final f in features) {
      if (f.id == id) return f;
    }
    return null;
  }

  static bool categoryMatches(MoreCategoryInfo info, String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return true;
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    final haystack = [
      en.tr(info.titleKey),
      ar.tr(info.titleKey),
      en.tr(info.descriptionKey),
      ar.tr(info.descriptionKey),
      ...info.searchAliasesEn,
      ...info.searchAliasesAr,
    ].join(' ').toLowerCase();
    return haystack.contains(trimmed);
  }

  static List<MoreFeature> search(String query) {
    return features.where((feature) => feature.matchesQuery(query)).toList();
  }

  /// Features + categories matching [query] (for dashboard search).
  static List<MoreCategoryInfo> searchCategories(String query) {
    return categories.where((c) => categoryMatches(c, query)).toList();
  }

  static Map<MoreFeatureCategory, List<MoreFeature>> grouped(String query) {
    final matched = search(query);
    return {
      for (final category in MoreFeatureCategory.values)
        category: matched
            .where((feature) => feature.category == category)
            .toList(),
    };
  }
}
