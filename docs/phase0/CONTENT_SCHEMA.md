# CONTENT_SCHEMA.md — Logical Content Model

**Phase:** 0  
**Note:** Logical entities adapted to AlNoor’s asset + repository style (not mandatory SQL tables).  
**Immutable source of Quran text:** `assets/quran/uthmani.json` via `QuranService` — never overwritten by knowledge packs.

---

## 1. Identifiers (stable)

| ID | Format | Example |
|----|--------|---------|
| `surah_id` | int 1–114 | `2` |
| `ayah_id` | `{surah}:{ayah}` | `2:255` |
| `word_id` | `{surah}:{ayah}:{wordIndex}` | `2:255:3` |
| `section_id` | `{surah}:sec:{n}` | `2:sec:04` |
| `prophet_id` | slug | `musa` |
| `prophet_chapter_id` | `{prophet_id}:ch:{n}` | `musa:ch:03` |
| `seerah_period_id` | slug | `hijrah` |
| `seerah_chapter_id` | `{period}:ch:{n}` | `hijrah:ch:02` |
| `source_id` | slug | `ibn_kathir` |
| `content_version` | semver string | `1.0.0` |

Display names are **never** unique keys.

---

## 2. Shared enums / metadata

### `ContentStatus`

`draft` → `in_review` → `approved` → `published`

**UI rule:** only `published` appears as verified religious content. Missing → honest unavailable state (clone HadithExplanation.unavailable pattern).

### `SourceReference`

| Field | Purpose |
|-------|---------|
| `source_id` | Stable key |
| `name_ar` / `name_en` | Display |
| `author_ar` / `author_en` | Author |
| `work_ar` / `work_en` | Book |
| `volume` / `page` | Optional |
| `url` | Optional citation page |
| `license_note` | Redistribution constraints |
| `hadith_collection` / `hadith_number` | When applicable |
| `hadith_grade` | e.g. sahih / hasan / weak / disputed |
| `reviewer_status` | mirrors ContentStatus |
| `content_version` | Pack version |

### Dual explanation layers (required product fields)

| Field | Meaning |
|-------|---------|
| `classical_ar` | MSA / classical scholarly layer |
| `egyptian_ar` | Clear Egyptian colloquial teacher layer |
| `en` | Optional; only if licensed |

---

## 3. Feature A — Tafsir & words

### `AyahTafsir`

- `ayah_id`, `surah_id`, `ayah_number`
- `quran_text_ref` (must match Uthmani; store reference, not alternate mushaf)
- `classical_ar`, `egyptian_ar`
- `vocabulary[]` `{ term, classical_ar?, egyptian_ar? }`
- `context_ar` / contextual meaning
- `asbab_al_nuzul` (nullable; only when established)
- `related_hadith[]` (`SourceReference` + text excerpts if licensed)
- `lessons[]`, `benefits[]`
- `sources[]`, `status`, `version`

### `WordExplanation`

- `word_id`, `ayah_id`
- `surface_ar` (exact selected form)
- `meaning_in_context_ar` (classical)
- `egyptian_ar`
- `linguistic_note_ar` (optional)
- `sources[]`, `status`
- **Rule:** if no independent entry → UI uses ayah-level context, never invents

---

## 4. Feature B — Surah explanations

### `SurahOverview`

- `surah_id`, names, `revelation_type` (Meccan/Medinan) + `revelation_source`
- `ayah_count` (must equal Uthmani count)
- `name_explanation_*`
- `historical_context_*` (nullable)
- `asbab_*` (nullable)
- `main_theme_*`, `objectives_*`
- `adjacent_surah_notes_*` (nullable)
- `sources[]`, `status`, `version`

### `SurahSection`

- `section_id`, `surah_id`, `order`
- `title_*`
- `ayah_from`, `ayah_to`
- `classical_ar`, `egyptian_ar`
- `vocabulary[]`
- `verse_connections_*`
- `historical_context_*`
- `narrations[]`
- `lessons[]`, `applications[]`
- `sources[]`, `status`

Both More and Quran entry resolve **the same** `surah_id`.

---

## 5. Feature C — Prophets

### `Prophet`

- `prophet_id`, `order_index` (chronological **where supported**; mark uncertainty)
- `name_ar`, `name_en`, `honorific`
- `introduction_*`
- `lineage_background_*` (established only)
- `mission_summary_*`
- `quran_passages[]` (`ayah_id` refs)
- `sources[]`, `status`

### `ProphetStoryChapter`

- `prophet_chapter_id`, `prophet_id`, `order`
- `title_*`
- `narrative_classical_ar`, `egyptian_ar`
- `source_context_*`
- `quran_refs[]`, `hadith_refs[]` (graded)
- `lessons[]`
- `certainty_notes` (disputed/weak flags)
- `status`, `version`

**Visuals:** symbolic only — never depict prophets.

---

## 6. Feature D — Seerah

### `SeerahPeriod`

- `seerah_period_id`, `order`, `title_*`, `summary_*`

### `SeerahChapter`

- `seerah_chapter_id`, `period_id`, `order`
- `title_*`
- `narrative_classical_ar`, `egyptian_ar`
- `chronology_notes_*` (no false precision)
- `personalities[]`
- `quran_refs[]`, `hadith_refs[]` (+ grades)
- `historical_background_*`
- `lessons[]`
- `sources[]`, `status`, `version`

Suggested period organization matches the product brief (lineage → farewell → death) as **navigation**, not invented content.

---

## 7. User data entities (local)

| Entity | Storage suggestion | Notes |
|--------|--------------------|-------|
| `Bookmark` | SharedPreferences / extend Saved Library | Types: ayahTafsir, word, surahSection, prophetChapter, seerahChapter |
| `ReadingProgress` | SharedPreferences JSON | last ids + timestamps per domain |
| `ContentReview` (editorial) | Outside app or future CMS | Not required in client for v1 if packs ship pre-published |

Reuse `SavedLibraryItem` composite keys: `type:sourceId`.

---

## 8. Validation rules (Phase 1 must implement)

1. `surah_id` ∈ 1..114; ayah counts match `uthmani.json`.
2. `ayah_id` parses and exists in Uthmani.
3. `wordIndex` within tokenized ayah length for that text snapshot/version.
4. Reject `published` records missing required classical **or** egyptian layer (product decision: both required for publish).
5. Reject records without ≥1 `SourceReference` when status=`published`.
6. Quran text fields in packs must equal Uthmani string for `(surah,ayah)` or omit text and load from `QuranService`.
7. Pack `manifest.json` version must be readable; corrupt packs → unavailable + error state, not crash.

---

## 9. Relationship to existing Hadith schema

`HadithExplanation` already has scholarly Arabic, vocabulary, lessons, license notes, unavailable factory. New knowledge models should **mirror field philosophy** while adding:

- Egyptian layer
- ContentStatus workflow
- Stronger hadith grading fields
- Quran cross-refs by `ayah_id`
