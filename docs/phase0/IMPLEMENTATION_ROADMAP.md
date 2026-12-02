# IMPLEMENTATION_ROADMAP.md — Phased Delivery Plan

**Phase 0 status:** COMPLETE (this audit)  
**Gate:** No Phase 1 work until **explicit user approval** of this audit package.

---

## Phase 0 — Technical audit (DONE)

**Deliverables**

- `docs/phase0/PROJECT_AUDIT.md`
- `docs/phase0/EXISTING_FEATURES.md`
- `docs/phase0/PROPOSED_ARCHITECTURE.md`
- `docs/phase0/CONTENT_SCHEMA.md`
- `docs/phase0/IMPLEMENTATION_ROADMAP.md`
- `docs/phase0/RISK_REGISTER.md`

**App code changes:** none  
**Dependencies installed:** none

---

## Phase 1 — Foundation (after approval)

**Goal:** Content architecture without shipping unfinished encyclopedias as “complete.”

| Work | Detail |
|------|--------|
| Models | Knowledge models per CONTENT_SCHEMA |
| Repositories | Load/validate/lazy-read asset packs |
| Manifest | `assets/knowledge/manifest.json` + license stubs |
| Validator | Surah/ayah integrity vs `uthmani.json` |
| Status gate | Only `published` surfaces as verified |
| Unavailable UX helpers | Shared empty/missing widgets |
| Progress/bookmark key design | Prefs schema (implementation can be stubbed) |
| Tests | Parsing, validation, unavailable behavior |

**Not in Phase 1:** Full Quran gesture UI, full 114 surah texts, full seerah prose.

**Exit criteria:** Tests green; packs load; invalid content rejected; no regression in existing features.

---

## Phase 2 — Quran tafsir (Feature A)

| Work | Detail |
|------|--------|
| Ayah action | Open tafsir sheet/screen from existing reader |
| Content UI | Classical + Egyptian + vocabulary + sources |
| Prev/next ayah | Same surah navigation |
| Word renderer | Token tap → word sheet → link to ayah tafsir |
| Preserve audio | Play/pause + global mini player unchanged |
| Bookmarks | Wire to Saved Library type(s) |
| Text size | Prefer Quran-specific or reuse settings carefully |
| Tests | Widget + repository; Quran reader still opens |

**Content coverage expectation:** Start with a **pilot surah set** of published ayahs; remainder show unavailable — never fabricate.

---

## Phase 3 — Surah explanations (Feature B)

| Work | Detail |
|------|--------|
| Repository | Overview + thematic sections |
| More entry | New More feature card |
| Quran entry | Same IDs from surah screen |
| Reader UX | Section nav, progress, search-in-surah, themes |
| Tests | Dual entry points resolve identical content |

---

## Phase 4 — Prophets (Feature C)

| Work | Detail |
|------|--------|
| Index of 25 | Chronological where supported + uncertainty notes |
| Chapter reader | Reusable chapter UI |
| Quran refs | Deep-link to existing Quran reader where possible |
| Visuals | Symbolic only |
| Tests | Navigation + progress + source display |

---

## Phase 5 — Seerah (Feature D)

| Work | Detail |
|------|--------|
| Periods + chapters | Full chronological structure |
| Narrative layers | Classical + Egyptian |
| Hadith grades | Display authenticity clearly |
| Progress | Continue reading |
| Tests | Period order + chapter persistence |

---

## Phase 6 — Unified experience

| Work | Detail |
|------|--------|
| Global search | Surahs, ayahs, tafsir, words, prophets, seerah |
| Bookmarks | All new types in Saved Library |
| Continue reading | Cross-module home/More affordances |
| Share/copy | With attribution |
| Accessibility | Text scale, contrast, semantics |
| Offline | Packs bundled or cached explicitly |

---

## Phase 7 — Final QA

| Work | Detail |
|------|--------|
| Regression | Prayer, Adhkar, Qibla, More, audio, Race, Hadith, Asma, Nasheed |
| Quran integrity | Counts + sample ayah hashes/strings |
| Performance | Scroll large Arabic; lazy load |
| Release report | Honest COMPLETE / PARTIAL / BLOCKED statuses |

---

## Recommended implementation order (why)

1. Foundation first → prevents UI filled with fake content.  
2. Tafsir next → highest priority; touches most sensitive Quran UX.  
3. Surah explanations → shares tafsir content muscles + dual entry.  
4. Prophets then Seerah → large narrative packs; reuse chapter shell.  
5. Search/bookmarks → after content types exist.  
6. QA last → meaningful only with integrated features.

---

## Content production track (parallel, non-code)

Religious content authoring/review is the long pole:

| Pack | Pilot suggestion | Full coverage |
|------|------------------|---------------|
| Ayah tafsir | Al-Fatiha + selected ayat | 6236 (multi-release) |
| Words | Sparse high-value tokens | Incremental |
| Surah explanations | Short surahs first | 114 |
| Prophets | Adam, Nuh, Ibrahim, Musa, Isa, Muhammad ﷺ | 25 |
| Seerah | Makkah period pilots | Full chronology |

**Rule:** ship UI with unavailable states rather than unverified filler.

---

## Dependency policy for later phases

Add a package only if:

1. Existing stack cannot solve the problem.  
2. Compatible with current Flutter/Dart.  
3. License OK.  
4. Documented in phase report.

Likely **no new state-management package**. Possible later: SQLite/Isar **only if** JSON packs + prefs become insufficient (justify then). Prefer not reactivating unused Hive without a migration plan.
