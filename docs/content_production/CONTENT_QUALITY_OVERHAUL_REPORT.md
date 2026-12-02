# Content Quality & Storytelling Overhaul — Progress Report

**Date:** 2026-11-18  
**Gate:** Drafts remain `validation_required` / `scholarly_approval: none`. Educational runtime promote does **not** invent scholarly certification (`scholarly_certification: pending`).

## Current status (end of session)

| Pack | Count | Scaffold markers | Notes |
|------|------:|-----------------:|-------|
| Prophets profiles | 25 | 0 | All Egyptian teaching intros |
| Prophets chapters | **130** | 0 | Full expansion beyond 3-template chapters |
| Seerah periods / chapters | 14 / **42** | 0 | Full narrative pass lineage → final days |
| Surah overviews | **114** | 0 | Teaching themes (not research stubs) |
| Surah sections | **321** | 0 | Thematic Egyptian sections |
| Ayah / word tafsir packs | **0** published | — | Still gated; Fatihah ayah drafts improved only |

**Depth honesty:** Adam, Nuh, Ibrahim, Musa, Yusuf, Isa, Al-Fatihah, and core teaching surahs (Baqarah, Kahf, Yasin, Mulk, etc.) are the richest storytelling benchmarks. Other surahs/chapters are educational Egyptian teaching quality and still **await human scholarly review** — not a finished certified tafsir library.

**UI:** Knowledge reading uses calmer body size, paragraph breaks, Egyptian-first layer.

## Audit findings (before)

| Area | Problem |
|------|---------|
| Prophets | Template lines like «نبذة مسوّدة…» / «مقدمة تعليمية… محتاجة مراجعة…» inside narrative fields |
| Surah overviews/sections | Scaffolding: «محاور…»، «شرح موضوعي مسوّدة…» |
| Seerah | Near-identical template chapters per period |
| UI | Knowledge prose used Adhkar display size (~26) → oversized long reading |

## Benchmarks completed

### 1. Prophet Adam عليه السلام
- Profile rewritten (Egyptian storytelling + clear classical layer)
- Expanded **3 → 7** teaching chapters (creation → names → sajda → garden → whisper → tawbah → lessons)
- Quran-anchored refs; no invented dialogue
- Runtime: `assets/knowledge/prophets/*`

### 2. Al-Fatihah
- Overview rewritten («السورة بتتكلم عن إيه؟»)
- **3** teaching sections (1–3, 4–5, 6–7) with vocabulary + lessons
- 7 ayah Egyptian teaching layers improved in `fatihah_ayah_draft.json`
- Promote keeps quality section bodies (no longer overwritten by ayah stitch when non-scaffolding)

### 3. Seerah chapter
- `lineage:ch:02` rewritten: نسب النبي ﷺ في إطار قريش وبني هاشم
- Linked to Surat Quraysh; distinguishes fixed framework vs disputed genealogy detail

## Additional batch (same standards)

| Batch | Result |
|-------|--------|
| Short surahs | 108, 103, 106, 112, 113, 114 overviews + sections rewritten |
| Juz Amma batch 2 | 99–102, 104–105, 107, 109–111 overviews + sections (Egyptian teaching) |
| Prophet Nuh | Profile + **6** storytelling chapters |
| Prophet Ibrahim | Profile + **6** storytelling chapters (tawhid → fire → Kaaba → guests → lessons) |
| Prophet Musa | Profile + **8** storytelling chapters (birth → Midian → signs → sea → lessons) |
| Seerah `birth_youth` | **3** chapters rewritten (birth/care, orphanhood/Abu Talib, al-Amin youth) + period summary |

## UI reading fixes

| Change | File(s) |
|--------|---------|
| Comfortable knowledge body size (`adhkarFontSize * 0.62`, clamped 15–20) | `knowledge_reading_text.dart` |
| Paragraph splitting on `\n\n` | `KnowledgeReadingText` |
| Egyptian teaching layer first, classical second | narrative / surah / ayah screens |
| Calmer titles & separators | `knowledge_narrative_chapter.dart` |

## Counts after promote

| Pack | Published count | Notes |
|------|-----------------|-------|
| Surah overviews | 114 | Fatihah + 16 Juz Amma-related surahs quality-rewritten; others still mostly scaffolding |
| Surah sections | **317** | Quality bodies preserved where rewritten; consolidated ayah ranges where noted |
| Prophets index | 25 | Adam, Nuh, Ibrahim, Musa quality profiles; 21 still template |
| Prophets chapters | **90** | Adam 7 + Nuh 6 + Ibrahim 6 + Musa 8 + others 3 each |
| Seerah periods / chapters | 14 / 42 | lineage:ch:02 + birth_youth ×3 quality; rest template |
| Tafsir ayah/words | **0** published | Intentionally gated; Fatihah ayah drafts improved but not promoted as ayah pack |

## Validation

- `validate_draft_packs.py` → ok
- Promote summary → `content_production/reports/promote_summary.json`
- Benchmark report → `content_production/reports/quality_benchmark_rewrite.json`

## Still awaiting scholarly approval

All AI-assisted quality rewrites. Do **not** treat educational publish as classical certification.

## Remaining work (next batches)

1. Remaining 23 prophets (expand beyond 3-template chapters)
2. Remaining Seerah chapters (birth → final days) as real narrative
3. Remaining 97 surah overviews/sections
4. Curated ayah/word Egyptian explanations + separate ayah promote when ready
5. Strip residual scaffolding phrases from any non-rewritten packs before calling the library “complete”

## Scripts added

- `content_production/scripts/rewrite_quality_benchmarks.py`
- `content_production/scripts/rewrite_quality_batch_short_surahs.py`
- `content_production/scripts/rewrite_quality_prophet_nuh.py`
- `content_production/scripts/rewrite_quality_prophet_ibrahim.py` (Ibrahim + `birth_youth` Seerah)
- `content_production/scripts/rewrite_quality_prophet_musa.py` (Musa 8 chapters)
- `content_production/scripts/rewrite_quality_batch_juzamma2.py` (surahs 99–111 subset)
- Promote: skip overwriting non-scaffolding section bodies

### Batch 2026-11-18 (Ibrahim + birth_youth)

- **Ibrahim:** `prophets_index_draft` profile v0.4.0-draft-quality; chapters **3 → 6**, Quran refs through An`am, Anbiya, Baqarah, Hud; ibn_kathir source; `scholarly_approval` unchanged (`none`).
- **birth_youth:** meaningful chapter titles; disputed chronology in `chronology_notes`; `seerah_periods_draft` summary refreshed.
- **Promote:** `prophets_chapters` **85**; validation `ok`.
- **Tests:** `phase7_qa_integrity_test.dart` expects **85** prophet chapters.

### Batch 2026-11-18 (Musa + Juz Amma 2)

- **Musa:** profile v0.4.0-draft-quality; chapters **3 → 8** (birth/box → palace → fleeing → Madyan → signs → Pharaoh → sea → lessons); `quran_uthmani_ref` + ibn_kathir; no invented dialogue.
- **Juz Amma 2:** 10 surahs (99–102, 104–105, 107, 109–111); `ayah_count` from Uthmani metadata; 1–2 sections per surah where possible.
- **Promote:** `prophets_chapters` **90**; `surah_sections` **317**; validation `ok`.
- **Tests:** `phase7_qa_integrity_test.dart` expects **90** prophet chapters and **317** surah sections.

### Batch 2026-11-18 (Profile scrub + Yusuf + Isa + revelation_begins)

- **Prophet index scrub:** **21** profiles rewritten (`idris` → `muhammad`, excluding quality Adam/Nuh/Ibrahim/Musa); v0.4.0-draft-quality; `validation_required`; scaffold phrases removed from `assets/knowledge/prophets/index.json`.
- **Yusuf:** profile + chapters **3 → 7** (dream → brothers/well → Egypt → prison → king → reunion → lessons); Quran refs in Surat Yusuf only.
- **Isa:** profile + chapters **3 → 6** (glad tidings → birth → mission → table/disciples per Quran → crucifixion/divinity denial → lessons); strict Quran-only; no Gospel facts.
- **Seerah `revelation_begins`:** **3** chapters rewritten (Hira worship → first revelation → pause/Muzzammil/Muddaththir); period summary refreshed.
- **Promote:** `prophets_chapters` **97**; `prophets_index` **25**; `seerah_chapters` **42**; validation `ok`.
- **Tests:** `phase7_qa_integrity_test.dart`, `prophets_encyclopedia_test.dart`, `seerah_encyclopedia_test.dart` — **19** passed; phase7 expects **97** prophet chapters.
- **Residual scaffold scan (assets/knowledge):**
  - Index markers (`نبذة مسوّدة` / `مقدمة تعليمية` / `محاور الدعوة ظاهرة` / `محتاجة مراجعة علمية قبل النشر`): **0**
  - Prophet chapter template bodies (`فصل مسوّدة` / `فصل تعليمي (محاور الدعوة…)`): **72** string hits in `prophets/chapters.json` (19 prophets still on 3-chapter template bodies)
  - Seerah `محتاجة مراجعة` (disclaimer phrasing, not index scaffolding): **2** in `seerah/chapters.json`

## Scripts added (this batch)

- `content_production/scripts/rewrite_quality_prophet_profiles_scrub.py`
- `content_production/scripts/rewrite_quality_prophet_yusuf.py` (includes `revelation_begins` Seerah)
- `content_production/scripts/rewrite_quality_prophet_isa.py`
- `content_production/scripts/rewrite_quality_seerah_remaining.py` (+ `rewrite_quality_seerah_remaining_data.py`)

### Batch 2026-11-18 (Remaining prophets + Seerah pre/makkah/boycott)

- **Prophets rewritten:** idris, hud, salih, lut, ismail, ishaq, yaqub, ayyub, shuayb, harun, dhul_kifl, dawud, sulayman, ilyas, al_yasa, yunus, zakariya, yahya, muhammad
- **New prophet chapters total:** 130
- **Seerah periods:** pre_prophethood, early_mission_makkah, hardship_boycott
- **Prophet chapter scaffold hits (assets):** 0
- **Validation:** True
- **Tests:** phase7 + prophets + seerah — see report JSON

### Batch 2026-11-18 (Remaining Seerah periods)

- **Seerah periods rewritten:** lineage, isra_miraj, hijrah, madinah_community, major_expeditions, treaties_openings, conquest_aftermath, farewell, final_days
- **Seerah chapters patched:** 26
- **Template phrase hits (`assets/knowledge/seerah/chapters.json`):** 0 ({"فصل (الإطار والمراجع)": 0, "فصل (الأحداث الثابتة)": 0, "فصل (ما فيه خلاف": 0, "الإطار والمراجع": 0, "الأحداث الثابتة": 0, "فصل (": 0, "ما فيه خلاف أو تفصيل زائد": 0, "ملخص مسوّدة": 0, "ملخص تعليمي لفترة": 0})
- **Validation:** True
- **Promote:** True
- **Flutter tests:** True (exit 0); phase7 + seerah — **12** passed

### Batch 2026-11-18 (Core teaching surahs)

- **Surahs rewritten:** 2, 12, 14, 16, 17, 18, 19, 20, 24, 25, 28, 32, 33, 36, 48, 49, 55, 56, 57, 67 (20 total)
- **Skipped (already quality):** —
- **Surah sections (runtime):** 336
- **Overview scan needing rewrite (all drafts):** 97
- **Validation:** True
- **Tests:** phase7 + surah_explanations — exit None

### Batch 2026-11-18 (Remaining surah overviews)

- **Surahs rewritten:** 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 21, 22, 23, 26, 27, 29, 30, 31, 34, 35, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 50, 51, 52, 53, 54, 58, 59, 60, 61, 62, 63, 64, 65, 66, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98 (77 total)
- **Skipped (already quality):** —
- **Quality overview count:** 114 / 114
- **Scaffold overview count:** 0
- **Surah sections (runtime):** 321
- **Validation:** True
- **Tests:** phase7 + surah_explanations — exit None

### Batch 2026-11-18 (Fix remaining surah overview dumps)

- **Problem:** `rewrite_quality_batch_surahs_remaining*.py` pasted Mukhtasar ayah fragments into `main_theme` / sections (markers: «تقدم الكلام على نظائرها», «يعني مش عنوان بس»).
- **Surahs fixed:** 77 (IDs: 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 21, 22, 23, 26, 27, 29, 30, 31, 34, 35, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 50, 51, 52, 53, 54, 58, 59, 60, 61, 62, 63, 64, 65, 66, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98)
- **Skipped (already teaching prose):** —
- **Bad overviews before → after:** 77 → 0
- **Surah sections (runtime):** 321
- **Validation:** True
- **Promote:** True
- **Tests:** phase7 + surah_explanations — exit 0
- **Note:** Thematic Egyptian/MSA overviews hand-curated; still `validation_required` for scholarly sign-off.

### Batch 2026-11-19 (Prophets dedupe + Seerah deepen)

- **Detect:** `detect_prophet_seerah_quality.py` → `narrative_duplicates.json`
- **Prophets:** `rewrite_quality_prophets_dedupe.py` — unique `source_context` per chapter from `quran_refs`; short lessons expanded; `certainty_notes` strengthened (**105** chapters)
- **Seerah:** `rewrite_quality_seerah_deepen.py` — **35** chapters deepened (dual layer; Egyptian longer than classical); `chronology_notes` preserved
- **Duplicate `source_context` hits:** **99 → 0** | **thin Seerah (eg &lt; 140):** **5 → 0**
- **Validation:** ok | **Promote:** prophets **130**, seerah **42**, ayah bodies **6236**
- **Detail doc:** `docs/quality_improvements/PROPHETS_SEERAH_CONTENT_FIXES.md`
