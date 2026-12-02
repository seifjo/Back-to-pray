# EXISTING_FEATURES.md — AlNoor Feature Inventory

**Phase:** 0 (audit only)  
**Evidence base:** `lib/screens`, `lib/providers`, `lib/data`, `lib/core/services`, `test/`

---

## 1. Primary navigation (Home)

| Feature | Screen | Provider / service | Notes |
|---------|--------|--------------------|-------|
| Prayer times | `screens/prayer_times/prayer_times_screen.dart` | `PrayerProvider`, `PrayerTimeService` (adhan) | Location + notifications |
| Quran | `screens/quran/quran_screen.dart` | `QuranProvider`, `QuranService`, audio settings | Offline Uthmani text + audio |
| Adhkar | `screens/adhkar/*` | `AdhkarProgressProvider`, catalogs | Reader + progress + favorites |
| Qibla | `screens/qibla/qibla_screen.dart` | compass / sensors | Also linked from More |
| More hub | `screens/more/more_features_screen.dart` | `MoreFeaturesCatalog` | Searchable feature cards |

---

## 2. More Features catalog (all available today)

Evidence: `lib/data/more_features_catalog.dart`, routing in `more_features_screen.dart`.

### Worship

- Adhkar (duplicate entry path from tab)
- Digital Tasbeeh — `tasbeeh/*`, `TasbeehProvider`
- Dua library — `dua/*`, `DuaProvider`
- Worship tracker — `worship/*`, `WorshipTrackerProvider`
- Spiritual journeys — `journeys/*`, `SpiritualJourneyProvider` / `JourneyProvider`
- Quran Race — `quran_race/*`, `QuranRaceProvider` + Firebase
- Achievements — `achievements/*`, gamification providers

### Knowledge

- Hadith library + explanations — `hadith/*`, `HadithProvider`, `HadithExplanationProvider`
- Names of Allah (Asma) — `asma/*`, `AsmaProvider`, `asma_ul_husna.dart`
- Islamic quiz — `quiz/*`, `IslamicQuizProvider` (includes Seerah/Prophets **quiz topics**, not encyclopedias)
- Nasheed library — `nasheed/*`, `NasheedLibraryProvider`, bundled `assets/Anashed/`

### Tools

- Hijri calendar — `hijri/*`, `HijriCalendarProvider`
- Saved library — `saved/*`, `SavedLibraryProvider`
- Qibla (again)

---

## 3. Quran feature detail (preserve)

**Implementation note:** list + reader + bulk download live in one file — `QuranScreen`, `SurahDetailScreen`, `_QuranDownloadDialog` (`lib/screens/quran/quran_screen.dart`). Metadata helper: `lib/data/quran_metadata.dart`.

**What works today**

- Surah list from `QuranData.surahs`
- Full surah text from `assets/quran/uthmani.json` (6236 ayahs)
- Continue last read (`QuranProvider`)
- Per-ayah bookmark toggle (currently maps to last-read)
- Per-ayah / surah audio via global `IslamicAudioPlayer` (20 reciters; default Mishary)
- Reciter selection + offline download (`QuranAudioSettingsProvider`, `QuranOfflineStore`, `quran_reciters_catalog.dart`)
- Race room bookmark broadcast hooks

**Known limitations (preserve behavior carefully when extending)**

- Opening a surah from the list currently stops global audio
- Scroll restore to last ayah uses a fixed ~200px estimate
- `Ayah.juz` / `page` not populated from `QuranMetadata` in the reader path

**What does not exist**

- Tafsir sheet / screen
- Word-level taps
- Surah explanation entry from reader
- Multi-bookmark list independent of last-read (Saved Library aggregates a single Quran bookmark path)
- Translation (intentionally omitted in existing product/design notes)

---

## 4. Audio / media (global)

- Shared player: `IslamicAudioPlayer` + `AlNoorAudioHandler`
- Mini player shell: `GlobalAudioShell` / `global_mini_player.dart`
- Full expand player: `full_audio_player_screen.dart`
- Intro splash audio: `intro_audio.dart` (starts before AudioService)
- Nasheed assets + Quran streams share the same queue/player model (`IslamicAudioTrack`)

---

## 5. Saved Library content types

Evidence: `lib/models/saved_library.dart`

```
hadith | hadithExplanation | adhkar | dua | quranBookmark | namesOfAllah
```

Extendable for future: tafsir, word, surahSection, prophetChapter, seerahChapter — **must extend this enum + repository**, not invent a parallel favorites system.

---

## 6. Settings / preferences

- App language, theme mode, haptics, font size — `AppSettingsProvider`
- Adhan / notification prefs — notification + prayer screens
- Quran audio prefs — `QuranAudioSettingsScreen`
- Theme cosmetics via rewards — `RewardsProvider` + `AppTheme.getThemeById`

---

## 7. Content already treated as “verified / licensed carefully”

| Domain | Approach |
|--------|----------|
| Quran text | Bundled Uthmani JSON; no AI generation |
| Hadith explanations | Classical public-domain commentary; English modern books explicitly **not** bundled |
| Asma | SurahQuran ranking + attributions |
| Nasheed | Owner-bundled Anashed only (no fake URLs) |
| Quiz Seerah/Prophets | Short Q&A with source notes — **not** full stories |

---

## 8. Test coverage map (existing)

Under `test/` (24 files), including:

- `quran_reciters_test.dart`, `global_audio_player_test.dart`
- `hadith_library_test.dart`, `hadith_explanation_test.dart`
- `asma_ul_husna_test.dart`, `nasheed_library_test.dart`
- `saved_library_test.dart`, `more_features_test.dart`
- `features_integration_test.dart`, adhkar/tasbeeh/dua/worship/hijri/quiz/journeys tests

**Gap:** no tafsir / surah-explanation / prophets / seerah tests (features absent).

---

## 9. Explicit non-features (do not confuse with existing)

- Complete Surah Explanations product
- Quran-integrated classical + Egyptian tafsir system
- Word-by-word Quran lexicon product
- 25 Prophets encyclopedia
- Full chronological Seerah section in More
- Global knowledge search across those domains
- Content CMS / Draft→Published workflow UI

These are approved **new** scope for later phases.
