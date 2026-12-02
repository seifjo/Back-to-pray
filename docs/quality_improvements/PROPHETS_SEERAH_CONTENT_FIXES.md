# Prophets & Seerah content quality fixes (2026-11-19)

Educational draft packs only — all items remain `validation_required`; no scholarly certification implied.

## Problem

Remaining prophet chapters (batch 2026-11-18) reused one **template** `source_context` per prophet, carried **short lesson** phrases, and left several **thin Seerah** Egyptian narratives under teaching depth targets.

## Scripts

| Script | Role |
|--------|------|
| `content_production/scripts/detect_prophet_seerah_quality.py` | Scan drafts; writes `content_production/reports/narrative_duplicates.json` |
| `content_production/scripts/rewrite_quality_prophets_dedupe.py` | Per-chapter Quran-anchored `source_context`, lesson expansion, certainty notes |
| `content_production/scripts/rewrite_quality_seerah_deepen.py` | Dual-layer Seerah narratives (shorter classical, richer Egyptian) |

## Duplicate `source_context` removed — examples

### Before (repeated on every `idris` chapter)

- **classical_ar:** المعتمد آيات قصة idris في القرآن؛ لا إسرائيليات كحقائق.
- **egyptian_ar:** بنرجع لآيات القرآن من غير قصص زيادة.

### After (`idris:ch:01` — إدريس في القرآن)

- **classical_ar:** مرجع هذا الفصل («إدريس في القرآن») عن إدريس عليه السلام: آيات 19:56، 19:57 في مريم…
- **egyptian_ar:** في فصل «إدريس في القرآن» بنركّز على آيات القرآن (19:56، 19:57) من سور مريم…

### Before (repeated on `hud` chapters 1–5)

Same template with `hud` Latin slug in classical text.

### After (`hud:ch:02`)

Unique context listing that chapter’s `quran_refs` and surah names (هود، الأعراف، etc.).

## Lessons

**Before:** `الصدق مع النبوة` (9 chars)  
**After:** `من فصل «إدريس في القرآن» نستفيد أن الصدق مع النبوة — بما يثبته القرآن في آيات 19:56، 19:57 دون اختراع تفاصيل.`

## Seerah depth

Chapters under **140** Egyptian characters (e.g. `early_mission_makkah:ch:03`) were expanded with Quran-anchored scaffolding, preserved `chronology_notes`, and explicit “no invented dialogue” reminders. Egyptian text is longer than the classical paraphrase on every chapter.

## Counts

| Metric | Before | After |
|--------|--------|-------|
| Duplicate `source_context` chapter hits (within prophet) | **99** | **0** |
| Short lessons (&lt; 15 chars) | **180** | **0** |
| Identical `lessons_ar` arrays (within prophet) | **2** chapters | **0** |
| Thin Seerah (Egyptian &lt; 140) | **5** | **0** |
| Seerah needing deepen (&lt; 280 eg or &lt; 180 cl) | **35** | **0** |

## Promote summary (runtime)

After `validate_draft_packs.py` → `promote_to_runtime_assets.py`:

- `prophets_chapters`: **130**
- `prophets_index`: **25**
- `seerah_chapters`: **42**
- `seerah_periods`: **14**
- `surah_overviews`: **114**
- `surah_sections`: **321**
- `ayah_bodies_used`: **6236**
- Validation: **ok** (no errors)

## Editorial guardrails

- No invented Isrāʾīliyyāt or dialogue
- Quranic vs non-Quranic boundaries strengthened in `certainty_notes` where missing
- `chronology_notes` untouched on disputed Seerah items