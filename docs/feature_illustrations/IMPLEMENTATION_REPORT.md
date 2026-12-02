# Feature Illustrations — Implementation Report

Date: 2026-11-19  
App: AlNoor Flutter (`Back to pray _update`)

## Summary

| Metric | Count |
|--------|------:|
| Illustrations found in reference sheet 1 | 25 |
| Illustrations found in reference sheet 2 | 25 |
| Successfully extracted (all cells → `raw/`) | 50 |
| Catalog features in More hub | 18 |
| Successfully matched | 18 |
| Successfully integrated | 18 |
| Unmatched catalog features | 0 |
| Ambiguous assignments documented | 3 |
| Illustrations unused (spare / no feature) | 32 |

## Source sheets

| # | Original upload | In-repo copy |
|---|-----------------|--------------|
| 1 | Cursor assets `WhatsApp_Image_2026-11-19_at_11.48.07_AM-*.jpg` (935×1024) | `assets/feature_illustrations/source/reference_sheet_01.jpg` |
| 2 | Cursor assets `WhatsApp_Image_2026-11-19_at_11.48.08_AM-*.jpg` (959×1024) | `assets/feature_illustrations/source/reference_sheet_02.jpg` |

Originals were **not** modified. Extraction via brightness-gap grid detection + inset crop (`tools/extract_feature_illustrations.py`).

## Cropping notes

- Sheet 2 preferred for most features (cohesive rounded-tile set).
- Sheet 1 used for `adhkar` (distinct misbaha vs digital tasbeeh).
- `worship_tracker` re-cropped with extra left inset to reduce neighbor bleed from nasheed headphones.
- `prophets_stories` uses the **manuscript scroll** (sheet 2 r1 c1), not the camel landscape, to avoid human silhouettes near prophetic content.
- Framed navy backgrounds retained (part of the artwork). No artificial transparency.

## Integration

- Central registry: `MoreFeaturesCatalog` / `MoreFeature.imageAsset` → `assets/feature_illustrations/*.webp`
- UI: `FeatureCard` uses `BoxFit.contain` on navy fill + high filter quality; icon fallback on load error
- `pubspec.yaml` registers `assets/feature_illustrations/`
- Mapping doc: `assets/feature_illustrations/FEATURE_IMAGE_MAPPING.md`

## Files changed

- `assets/feature_illustrations/*.webp` (18 feature assets)
- `assets/feature_illustrations/raw/*` (50 cell exports)
- `assets/feature_illustrations/source/reference_sheet_0{1,2}.jpg`
- `assets/feature_illustrations/FEATURE_IMAGE_MAPPING.md`
- `docs/feature_illustrations/IMPLEMENTATION_REPORT.md`
- `tools/extract_feature_illustrations.py`
- `lib/data/more_features_catalog.dart`
- `lib/widgets/more/feature_card.dart`
- `pubspec.yaml`
- `test/more_features_test.dart`
- `test/feature_illustrations_test.dart`

Legacy JPGs under `assets/images/more/` left in place (unused by catalog) so nothing breaks if referenced elsewhere.

## Unmatched features

None in the More catalog.

## Ambiguous (see mapping doc)

1. Quran Race vs Surah Explanations mushaf choice  
2. Journeys covers recovery (no separate recovery card)  
3. Prophets: scroll chosen over camel journey for religious safety  

## Test / analyze results

- `flutter test test/feature_illustrations_test.dart test/more_features_test.dart` — **all passed**  
- `dart analyze` on catalog + FeatureCard — **no issues**  

## Screens to inspect manually after hot restart

- More dashboard (all categories)  
- Worship & Adhkar category  
- Islamic Knowledge category  
- Islamic Tools category  
- My Journey & Achievements  
- My Library  
- Quick Access pins  
- More search results  

## Build

Android full assemble not required for asset wiring; run locally if validating device rendering.
