# More Section — Dual Navigation System

**Date:** 2026-11-19

## Final feature inventory (18)

| ID | Route | Category |
|----|-------|----------|
| adhkar | Adhkar | Worship & Adhkar |
| tasbeeh | Digital Tasbeeh | Worship & Adhkar |
| dua_library | Duas | Worship & Adhkar |
| worship_tracker | Worship Tracker | Worship & Adhkar |
| race | Quran Race | Worship & Adhkar |
| hadith | Hadith Library | Islamic Knowledge |
| names_of_allah | Asma Al Husna | Islamic Knowledge |
| surah_explanations | Surah Explanations | Islamic Knowledge |
| prophets | Prophets Stories | Islamic Knowledge |
| seerah | Seerah | Islamic Knowledge |
| knowledge_search | Knowledge Search | Islamic Knowledge |
| quiz | Islamic Quiz | Islamic Knowledge |
| nasheed_library | Nasheed Library | Islamic Knowledge |
| hijri_calendar | Hijri Calendar | Islamic Tools |
| qibla | Qibla | Islamic Tools |
| journeys | Islamic Journeys (+ Recovery entry) | My Journey & Achievements |
| achievements | Achievements | My Journey & Achievements |
| saved_library | Saved Library | My Library |

Quran reader remains on the bottom navigation tab (not duplicated in More).

## Final category mapping

1. **Worship & Adhkar** — 5 features  
2. **Islamic Knowledge** — 8 features  
3. **Islamic Tools** — 2 features  
4. **My Journey & Achievements** — 2 features (Recovery lives inside Journeys)  
5. **My Library** — 1 feature  

## Main dashboard changes

- Category cards with icon, title, description, feature count  
- Quick Access chip row (pinned → recent → defaults)  
- Search over feature names, aliases, and category titles  
- Continue Reading strip preserved  
- Bottom navigation unchanged  

## Drawer

- `MoreNavigationDrawer` on the More screen (`Scaffold.drawer` → RTL-correct start edge)  
- Expandable categories with child features  
- Quick Access shortcuts + Settings  

## Search & Quick Access

- Single registry: `MoreFeaturesCatalog`  
- Pins/recents: `MoreQuickAccessStore` (`SharedPreferences`)  
- Opening a feature records recent usage  

## Files changed

- `lib/data/more_features_catalog.dart`  
- `lib/core/navigation/more_feature_navigator.dart`  
- `lib/core/services/more_quick_access_store.dart`  
- `lib/screens/more/more_features_screen.dart`  
- `lib/screens/more/more_category_screen.dart`  
- `lib/widgets/more/category_card.dart`  
- `lib/widgets/more/more_navigation_drawer.dart`  
- `lib/main.dart`  
- `lib/l10n/app_localizations.dart`  
- `test/more_features_test.dart`  

## Tests

See latest `flutter test test/more_features_test.dart` results.

## Remaining notes

- No separate “Quran Tafsir” hub card: ayah tafsir opens from the Quran reader; Surah Explanations covers surah-level teaching.  
- Recovery Journey is reached via **Journeys**, not a duplicate More card.  
