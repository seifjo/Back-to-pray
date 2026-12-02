# PROJECT_AUDIT.md — AlNoor Phase 0 Technical Audit

**Status:** COMPLETE (audit only — no application code changed)  
**Date:** 2026-11-17  
**Workspace:** `c:\DEV\Back to pray _update`  
**Package name:** `back_to_prayer` (pubspec) / product brand **AlNoor | النور** (`lib/main.dart`)

---

## 1. Tooling and versions (evidence)

| Item | Evidence |
|------|----------|
| Flutter | `flutter --version` → **3.47.9** (stable) |
| Dart | **3.13.7** |
| SDK constraint | `pubspec.yaml` → `environment.sdk: ^3.10.7` |
| App version | `pubspec.yaml` → `1.0.1+5` |
| Lib Dart files | **175** under `lib/` |
| Test Dart files | **24** under `test/` |

---

## 2. Project structure (actual)

```
lib/
  main.dart                 # MultiProvider + MaterialApp + GlobalAudioShell
  core/
    navigation/app_navigator.dart   # GlobalKey navigator only
    theme/app_theme.dart
    services/               # audio, quran, hadith, prefs stores, notifications…
    utils/
  data/                     # catalogs (adhkar, asma, nasheed, quran_data, more_features…)
  models/
  providers/                # ChangeNotifier (Provider)
  screens/                  # feature UI by domain
  widgets/
  l10n/app_localizations.dart
assets/
  quran/uthmani.json        # full Uthmani text
  hadith/library_seed.json, explanations.json
  Anashed/, audio/, images/
test/                       # unit + widget-oriented tests
docs/                       # specs + this phase0 audit
```

No `go_router` / auto_route. Navigation is **indexed bottom bar + imperative `Navigator.push` / `PageRouteBuilder`**.

---

## 3. Architecture and state management

### Pattern in use

- **State:** `provider` (^6.1.1) — `ChangeNotifier` / `ChangeNotifierProvider`
- **Entry:** `BackToPrayerApp` in `lib/main.dart` builds a large `MultiProvider` tree (20+ providers)
- **UI:** Feature screens under `lib/screens/*`
- **Data:** Mix of:
  - Dart static catalogs (`lib/data/*`)
  - Bundled JSON (`assets/quran`, `assets/hadith`)
  - SharedPreferences-backed stores (`lib/core/services/*_store.dart`, `*_preferences_store.dart`)
- **Remote:** Firebase Core + Auth (anonymous) + Realtime Database — scoped primarily to **Quran Race Rooms** (`QuranRaceProvider`), not general content CMS

### Providers registered in `main.dart` (evidence)

`AppSettingsProvider`, `AdhkarProgressProvider`, `SpiritualJourneyProvider`, `PrayerProvider`, `QuranProvider`, `GamificationProvider`, `JourneyProvider`, `UrgeResistanceProvider`, `AchievementProvider`, `DailyAchievementsProvider`, `RewardsProvider`, `QuranRaceProvider`, `HadithProvider`, `HadithExplanationProvider`, `TasbeehProvider`, `DuaProvider`, `AsmaProvider`, `WorshipTrackerProvider`, `HijriCalendarProvider`, `IslamicQuizProvider`, `SavedLibraryProvider`, `IslamicAudioPlayer`, `QuranAudioSettingsProvider`, `NasheedLibraryProvider`.

### Declared but unused dependency

- `hive` / `hive_flutter` are in `pubspec.yaml` but **no `Hive.` / `openBox` usage** was found under `lib/`. Storage today is **SharedPreferences + file downloads + JSON assets**.

---

## 4. Navigation

### Bottom navigation — `lib/screens/home/home_screen.dart`

Tabs (fixed order):

1. Prayer times — `PrayerTimesScreen`
2. Quran — `QuranScreen`
3. Adhkar — `AdhkarScreen`
4. Qibla — `QiblaScreen`
5. More — `MoreFeaturesScreen`

### More hub — `lib/screens/more/more_features_screen.dart` + `lib/data/more_features_catalog.dart`

Catalog routes (all currently `available: true`):

| id | route enum |
|----|------------|
| adhkar | adhkar |
| tasbeeh | tasbeeh |
| dua_library | duaLibrary |
| worship_tracker | worshipTracker |
| journeys | journeys |
| race | race |
| achievements | achievements |
| hadith | hadith |
| names_of_allah | namesOfAllah |
| quiz | quiz |
| hijri_calendar | hijriCalendar |
| saved_library | savedLibrary |
| nasheed_library | nasheedLibrary |
| qibla | qibla |

`FeatureComingSoonScreen` exists (`lib/screens/more/feature_coming_soon_screen.dart`) but **More catalog currently routes every feature to a real screen** — coming-soon is leftover infrastructure.

Quran is intentionally **not** listed in More (`MoreFeaturesCatalog` comment).

---

## 5. Quran reading (critical for Features A–B)

| Concern | Evidence | Finding |
|---------|----------|---------|
| Text source | `assets/quran/uthmani.json` via `QuranService` | 114 surahs, **6236** ayahs; samples match canonical counts (1→7, 2→286, 114→6) |
| Metadata | `lib/data/quran_data.dart` | Surah names EN/AR; ayah lists empty until service load |
| Models | `lib/models/quran.dart` | Minimal `Surah` / `Ayah` (number, text, juz/page placeholders often 0) |
| Reader UI | `lib/screens/quran/quran_screen.dart` | Surah list + detail `ListView` of ayahs as **whole `Text` widgets** |
| Font | `GoogleFonts.amiri` | Not a dedicated mushaf/QPC font package |
| Word tap | — | **Absent** — no word tokenization / hit-testing |
| Ayah tap → tafsir | — | **Absent** — bookmark + play icons only |
| Last read | `QuranProvider` + SharedPreferences | Single last surah/ayah (“bookmark” UI reuses this) |
| Audio | `QuranAudioCatalog` + `IslamicAudioPlayer` | Surah + ayah streams; offline via `QuranOfflineStore` |
| Integrity stance | `QuranService` comment | Bundled Uthmani; reading works offline |

**Implication:** Tafsir and word-level explanation must **extend** this reader, not replace it.

---

## 6. Audio architecture (must reuse)

| Component | Path | Role |
|-----------|------|------|
| `IslamicAudioPlayer` | `lib/core/services/islamic_audio_player.dart` | Global ChangeNotifier player |
| `AlNoorAudioHandler` | `lib/core/services/alnoor_audio_handler.dart` | `audio_service` background handler; supports file / URI / **asset** |
| Mini player | `lib/widgets/audio/global_mini_player.dart` | Wrapped via `GlobalAudioShell` in `MaterialApp.builder` |
| Full player | `lib/screens/audio/full_audio_player_screen.dart` | Expand UI (speed chips removed previously) |
| Track model | `lib/models/islamic_audio.dart` | Shared for Quran + nasheed |

Quran and nasheed already share one player. **Do not create a second player.**

---

## 7. Closest existing content pattern (reuse for knowledge features)

**Hadith explanations** already implement:

- Bundled JSON with `_meta` license/limitation notes — `assets/hadith/explanations.json`
- Model with scholarly Arabic, vocabulary, lessons, unavailable fallback — `lib/models/hadith_explanation.dart`
- Service load + bookmarks — `lib/core/services/hadith_explanation_service.dart`
- Provider + screen — `HadithExplanationProvider`, `hadith_explanation_screen.dart`
- Honest “unavailable / no redistributable English” messaging

This is the strongest in-repo template for **source-aware educational content** (tafsir, surah sections, seerah chapters).

---

## 8. Storage summary

| Mechanism | Used for |
|-----------|----------|
| SharedPreferences | Settings, last Quran position, bookmarks/favorites across modules, audio positions, quiz, worship, etc. |
| File system (`path_provider`) | Offline Quran audio downloads (`QuranOfflineStore`), nasheed offline |
| Asset JSON | Quran text, hadith library seed + explanations |
| Firebase RTDB + Auth | Quran Race real-time rooms |
| Hive | Declared, **not used** |

---

## 9. Localization and theme

- **L10n:** Manual maps in `lib/l10n/app_localizations.dart` (`_en` / `_ar`), `Locale('ar'|'en')`, `context.tr` / `isArabic`. RTL via Flutter Material + Arabic locale.
- **Theme:** `AppTheme` — teal/emerald (`0xFF0D7377`), gold accent, light warm neutrals, dark surfaces; reward-driven theme variants; Material 3.

---

## 10. Gaps vs approved product scope (Features A–D)

| Approved feature | Present today? |
|------------------|----------------|
| A — Ayah tafsir in Quran reader | **No** |
| A — Word-level explanation | **No** |
| B — Complete surah explanations (More + Quran entry) | **No** |
| C — 25 prophets encyclopedia | **No** (quiz topic only) |
| D — Complete chronological Seerah section | **No** (quiz topic only) |
| Content approval workflow Draft→Published | **No** |
| Global cross-feature knowledge search | **No** (per-feature search only) |
| Egyptian colloquial + classical dual layer as content system | **No** (hadith has classical; not Egyptian dual-layer product model) |

---

## 11. Technical debt / risks observed

1. **Hive unused** while declared — dependency noise.
2. **Quran “bookmark”** conflated with **last-read position** (`QuranProvider`) — multi-bookmark / explanation bookmarks need a clearer model (Saved Library already has `quranBookmark` type).
3. **Ayah `juz`/`page` often 0** — mushaf navigation incomplete.
4. **Font sizing** in Quran reader reuses `adhkarFontSize` from settings — workable but not Quran-specific.
5. **Large Dart catalogs** (e.g. `asma_ul_husna.dart`, `nasheed_catalog.dart`) — content growth for A–D must **not** hardcode thousands of paragraphs in widgets; prefer asset/JSON/DB like hadith explanations.
6. **Firebase init at startup** — race feature needs it; knowledge content should remain offline-first and not depend on Firebase.
7. **Licensing gate** already practiced for hadith English — must be even stricter for tafsir/seerah redistribution.

---

## 12. Audit conclusion

AlNoor is a mature Provider-based Flutter Islamic app with a working offline Uthmani Quran reader, shared global audio, a rich More hub, and a proven **verified-content JSON + unavailable-state** pattern for Hadith explanations.

Features A–D are **net-new knowledge modules** that must integrate into the **existing Quran screen and More catalog**, reuse **IslamicAudioPlayer** and **SavedLibrary**, and introduce a **content repository layer** without rewriting the app.

---

## 13. Addendum — deeper scan findings (same Phase 0)

Additional evidence from focused read-only scans ([Quran/audio audit](60d0805d-74c1-4f35-aa9d-326d1b775730), [nav/storage audit](b9c03e51-fb8a-4ccd-9eb9-175c595255b8)):

### Quran reader internals

| Finding | Evidence |
|---------|----------|
| Reader classes live in one file | `QuranScreen`, `SurahDetailScreen`, `_QuranDownloadDialog` in `lib/screens/quran/quran_screen.dart` |
| Metadata helper exists but underused in reader | `lib/data/quran_metadata.dart` (`QuranMetadata` — ayah counts, juz); service still sets `juz: 0, page: 0` |
| Bookmark scroll restore is approximate | `jumpTo(targetIndex * 200.0)` in `SurahDetailScreen` |
| Opening a surah from the list stops global audio | `_stopAudio()` before `Navigator.push` to detail |
| Ayah offline cache is best-effort | `downloadAyah` not awaited in `_playAyah` path |
| Absolute ayah numbering duplicated | `QuranAudioCatalog` vs `QuranMetadata` both carry per-surah counts |
| Product docs already exclude tafsir/translation | `docs/superpowers/specs/2026-11-02-alnoor-website-design.md` |
| Reciters | 20 curated; default `mishary-alafasy`; 10 ayah-capable |

### Navigation / storage / debt

| Finding | Evidence |
|---------|----------|
| No named routes anywhere | Imperative `Navigator.push` / `PageRouteBuilder` / `MaterialPageRoute` only |
| More hub: 14 features, all available | `more_features_catalog.dart` |
| `FeatureComingSoonScreen` is dead code | Never imported/navigated |
| Dual journey systems | New: `SpiritualJourneyProvider` + `JourneysScreen`; legacy recovery: `JourneyProvider` + selection/dashboard still wired to gamification |
| L10n scale | ~701 keys × EN/AR in monolithic `app_localizations.dart` |
| Provider root size | 23 ChangeNotifiers + `IslamicAudioPlayer` at app root |
| Firebase scope confirmed | RTDB `/rooms` for Quran Race only (`quran_race_service.dart`) |
| Test inventory | ~24 files / ~149 cases; thin on Prayer/Qibla/Settings/Race/Firebase |

These items do not change the Phase 0 go/no-go recommendation; they sharpen Phase 2 (Quran gestures/audio) and Phase 1 (avoid new parallel catalogs / journey duplication).
