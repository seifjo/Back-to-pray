# More Screen Visual Redesign Report

**Date:** 2026-11-17

## Summary

Replaced generic Material icons as the primary More-tile visual with premium local photographic/artistic thumbnails. Routes, catalog IDs, and navigation logic are unchanged.

## Modified files

- `lib/data/more_features_catalog.dart` — added `imageAsset` + `imageSemanticEn`
- `lib/widgets/more/feature_card.dart` — image-forward card, loading/fallback, semantics
- `lib/screens/more/more_features_screen.dart` — taller grid aspect for image cards
- `test/more_features_test.dart` — asset path coverage
- `assets/images/more/*` — 18 optimized JPEG thumbnails + `LICENSES.md`
- `docs/MORE_SCREEN_VISUAL_REDESIGN_REPORT.md` — this report

## Assets

Directory: `assets/images/more/` (already covered by `assets/images/` in `pubspec.yaml`)

| Feature id | File |
|------------|------|
| adhkar | adhkar.jpg |
| tasbeeh | tasbeeh.jpg |
| dua_library | dua_library.jpg |
| worship_tracker | worship_tracker.jpg |
| journeys | journeys.jpg |
| race | race.jpg |
| achievements | achievements.jpg |
| hadith | hadith.jpg |
| names_of_allah | names_of_allah.jpg |
| surah_explanations | surah_explanations.jpg |
| prophets | prophets.jpg |
| seerah | seerah.jpg |
| knowledge_search | knowledge_search.jpg |
| quiz | quiz.jpg |
| hijri_calendar | hijri_calendar.jpg |
| saved_library | saved_library.jpg |
| nasheed_library | nasheed_library.jpg |
| qibla | qibla.jpg |

Approx total size after optimization: **~2.15 MB**.

## Licensing

Original AI-generated artwork for AlNoor. Documented in `assets/images/more/LICENSES.md`.

Islamic restrictions observed: no prophet depictions; prophets tile uses landscape symbolism only.

## Design notes

- Rounded 20px cards, image ~58% / text ~42%
- Soft bottom gradient for contrast
- Accent icon chip retained as secondary cue
- Icon fallback if asset fails to load
- Loading frame while decode
- Full-card InkWell + semantics label

## Tests

- `flutter analyze` on catalog/card/screen: **No issues found**
- `flutter test test/more_features_test.dart test/features_integration_test.dart`: **passed**
