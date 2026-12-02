# AlNoor — Feature Illustration Mapping

Source sheets (preserved, not modified):

| Sheet | Path |
|-------|------|
| Reference 1 (arched tiles) | `assets/feature_illustrations/source/reference_sheet_01.jpg` |
| Reference 2 (rounded tiles) | `assets/feature_illustrations/source/reference_sheet_02.jpg` |

Original chat uploads (Cursor assets folder) are also kept outside this tree.

Extraction tool: `tools/extract_feature_illustrations.py`  
Canonical Flutter registry: `lib/data/more_features_catalog.dart` (`MoreFeature.imageAsset`)

Grid coordinates are **0-based** row/column (row-major left→right, top→bottom).

---

## Matched features (18 / 18 catalog features)

| Feature ID | Name | Route | Sheet | Grid | Asset | Reason | Extraction | Integration |
|------------|------|-------|-------|------|-------|--------|------------|-------------|
| `adhkar` | Adhkar | `adhkar` | 1 | r0 c4 | `adhkar.webp` | Wooden misbaha — general remembrance; distinct from digital tasbeeh | OK | OK |
| `tasbeeh` | Digital Tasbeeh | `tasbeeh` | 2 | r0 c0 | `digital_tasbeeh.webp` | Amber beads with leaves — counter / tasbeeh | OK | OK |
| `dua_library` | Dua Library | `duaLibrary` | 2 | r0 c1 | `dua_library.webp` | Open hands in dua with light | OK | OK |
| `worship_tracker` | Worship Tracker | `worshipTracker` | 2 | r2 c1 | `worship_tracker.webp` | Checklist clipboard for daily worship | OK | OK |
| `race` | Quran Race | `race` | 2 | r0 c2 | `quran_race.webp` | Open mushaf on rehal — reading race | OK | OK |
| `hadith` | Hadith Library | `hadith` | 2 | r1 c0 | `hadith_library.webp` | Ornate stacked books | OK | OK |
| `names_of_allah` | Names of Allah | `namesOfAllah` | 2 | r2 c4 | `allah_names.webp` | Gold Allah calligraphy medallion | OK | OK |
| `surah_explanations` | Surah Explanations | `surahExplanations` | 2 | r1 c2 | `surah_explanations.webp` | Blue book with Rub el Hizb — surah study (not verse tafsir UI) | OK | OK |
| `prophets` | Prophets Stories | `prophets` | 2 | r1 c1 | `prophets_stories.webp` | Scroll + quill — symbolic manuscripts; **no prophetic portrait** | OK | OK |
| `seerah` | Prophet’s Seerah | `seerah` | 2 | r1 c4 | `prophet_seerah.webp` | Al-Masjid an-Nabawi architecture | OK | OK |
| `knowledge_search` | Knowledge Search | `knowledgeSearch` | 2 | r2 c3 | `knowledge_search.webp` | Magnifier over open book | OK | OK |
| `quiz` | Islamic Quiz | `quiz` | 2 | r2 c2 | `islamic_quiz.webp` | Lightbulb + question cards | OK | OK |
| `nasheed_library` | Nasheed Library | `nasheedLibrary` | 2 | r2 c0 | `nasheed_library.webp` | Headphones + play motif | OK | OK |
| `hijri_calendar` | Hijri Calendar | `hijriCalendar` | 2 | r3 c1 | `hijri_calendar.webp` | Calendar + crescent + clock | OK | OK |
| `qibla` | Qibla | `qibla` | 2 | r3 c2 | `qibla.webp` | Compass with mosque dial | OK | OK |
| `journeys` | Islamic Journeys | `journeys` | 2 | r3 c3 | `islamic_journeys.webp` | Map with path + pin (includes recovery journeys entry) | OK | OK |
| `achievements` | Achievements | `achievements` | 2 | r0 c4 | `achievements.webp` | Trophy + laurel | OK | OK |
| `saved_library` | Saved Library | `savedLibrary` | 2 | r4 c1 | `saved_library.webp` | Starred folder for saved content | OK | OK |

There is **no separate** “Recovery Journey” More card — recovery content opens via `journeys`.

There is **no separate** verse-level Tafsir More card — tafsir opens from the Quran reader.

---

## Unmatched catalog features

None. All 18 `MoreFeaturesCatalog` features have a dedicated illustration.

---

## Unused / spare illustrations (not assigned to a catalog feature)

Do **not** invent features for these. Kept under `raw/` for future use.

### Sheet 2 unused
| Grid | Raw label | Why unused |
|------|-----------|------------|
| r0 c3 | `mosque_dome` | No mosque-finder feature |
| r1 c3 | `prophets_journey` (camel landscape) | Avoided for Prophets — human silhouettes; scroll used instead |
| r3 c0 | `kaaba` | No Hajj/Umrah feature |
| r3 c4 | `notes_pad` | No standalone notes feature |
| r4 c0 | `library_books` | Library category uses icons; saved uses folder |
| r4 c2 | `progress_chart` | Overlaps achievements/journeys |
| r4 c3 | `heart_growth` | No dedicated health/spiritual-growth card |
| r4 c4 | `settings_gear` | Settings is not a More feature card |

### Sheet 1 unused (except adhkar)
Most arched-tile illustrations are alternates (qibla, hijri, quiz, nasheed, settings, notifications, language, logout, etc.) without matching More cards. Full set: `assets/feature_illustrations/raw/img1_*.webp`.

---

## Ambiguous assignments (confirmation welcome)

1. **`race` vs `surah_explanations`** — both could use a mushaf visual. Assigned open rehal glow → Race; Rub el Hizb book → Surah Explanations.
2. **`journeys`** — map pin used for all spiritual/recovery journeys (no separate recovery artwork in catalog).
3. **`prophets`** — camel landscape (sheet 2 r1 c3) is a strong narrative match but includes human silhouettes; manuscript scroll preferred for religious safety.

---

## Integration surfaces

Same `MoreFeature.imageAsset` is used by:

- More dashboard feature cards / search results  
- Category feature grids  
- Quick Access feature cards  

Category dashboard tiles still use Material icons (category identity, not feature artwork).
