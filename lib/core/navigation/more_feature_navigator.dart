import 'package:flutter/material.dart';

import '../../data/more_features_catalog.dart';
import '../../features/hifz/screens/hifz_feature_screen.dart';
import '../../screens/achievements/achievements_screen.dart';
import '../../screens/adhkar/adhkar_screen.dart';
import '../../screens/asma/asma_library_screen.dart';
import '../../screens/dua/dua_library_screen.dart';
import '../../screens/hadith/hadith_library_screen.dart';
import '../../screens/hijri/hijri_calendar_screen.dart';
import '../../screens/journeys/journeys_screen.dart';
import '../../screens/knowledge/knowledge_search_screen.dart';
import '../../screens/nasheed/nasheed_library_screen.dart';
import '../../screens/prophets/prophets_library_screen.dart';
import '../../screens/qibla/qibla_screen.dart';
import '../../screens/quiz/islamic_quiz_home_screen.dart';
import '../../screens/quran_race/quran_race_screen.dart';
import '../../screens/saved/saved_library_screen.dart';
import '../../screens/seerah/seerah_library_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/surah_explanations/surah_explanations_library_screen.dart';
import '../../screens/tasbeeh/tasbeeh_screen.dart';
import '../../screens/worship/worship_tracker_screen.dart';

/// Single source of truth for More-hub destinations.
class MoreFeatureNavigator {
  MoreFeatureNavigator._();

  static Widget pageFor(MoreFeatureRoute route) {
    return switch (route) {
      MoreFeatureRoute.adhkar => const AdhkarScreen(),
      MoreFeatureRoute.journeys => const JourneysScreen(),
      MoreFeatureRoute.race => const QuranRaceScreen(),
      MoreFeatureRoute.achievements => const AchievementsScreen(),
      MoreFeatureRoute.qibla => const QiblaScreen(),
      MoreFeatureRoute.worshipTracker => const WorshipTrackerScreen(),
      MoreFeatureRoute.hadith => const HadithLibraryScreen(),
      MoreFeatureRoute.tasbeeh => const TasbeehScreen(),
      MoreFeatureRoute.duaLibrary => const DuaLibraryScreen(),
      MoreFeatureRoute.namesOfAllah => const AsmaLibraryScreen(),
      MoreFeatureRoute.surahExplanations =>
        const SurahExplanationsLibraryScreen(),
      MoreFeatureRoute.prophets => const ProphetsLibraryScreen(),
      MoreFeatureRoute.seerah => const SeerahLibraryScreen(),
      MoreFeatureRoute.knowledgeSearch => const KnowledgeSearchScreen(),
      MoreFeatureRoute.hijriCalendar => const HijriCalendarScreen(),
      MoreFeatureRoute.quiz => const IslamicQuizHomeScreen(),
      MoreFeatureRoute.savedLibrary => const SavedLibraryScreen(),
      MoreFeatureRoute.nasheedLibrary => const NasheedLibraryScreen(),
      MoreFeatureRoute.quranHifz => const HifzFeatureScreen(),
    };
  }

  static Future<void> open(BuildContext context, MoreFeature feature) {
    return openRoute(context, feature.route);
  }

  static Future<void> openRoute(BuildContext context, MoreFeatureRoute route) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => pageFor(route),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  static Future<void> openSettings(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }
}
