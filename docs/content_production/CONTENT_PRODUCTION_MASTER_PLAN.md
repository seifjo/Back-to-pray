# CONTENT PRODUCTION MASTER PLAN

**Started:** 2026-11-17  
**Basis:** Phase 0–7 knowledge platform (COMPLETE) + this production track  
**Overall content status:** **IN PROGRESS** — UI ready; published packs still 0

---

## Phase A findings (system inspection)

### What already exists and must be reused

| Capability | Location | Notes |
|------------|----------|-------|
| Pack manifest | `assets/knowledge/manifest.json` | `published_count` gate |
| Ayah/word indexes | `assets/knowledge/tafsir/*.json` | Empty `items` |
| Surah packs | `assets/knowledge/surah/*.json` | Empty |
| Prophets / Seerah packs | `assets/knowledge/prophets|seerah/*.json` | Empty |
| Models | `lib/models/knowledge/*` | Dual-layer + sources + status |
| Publish filter | Repositories return only `ContentStatus.published` | Drafts safe in assets |
| Validator | `KnowledgeContentValidator` | IDs, dual Arabic, sources for publish |
| UI | Tafsir, Surah expl., Prophets, Seerah, Search, Saved, Continue | Honest unavailable |
| Quran text | `assets/quran/uthmani.json` | **Immutable** |

### Production capabilities (honest)

| Capability | Status |
|------------|--------|
| Schema + IDs + publish gate | COMPLETE |
| Ingestion of JSON packs | COMPLETE (asset load) |
| Automated structure validation | PARTIAL → extending with scripts |
| External source fetch automation | PARTIAL (network + license dependent) |
| Human review UI in-app | MISSING → review packs + guide first |
| Auto-publish | **FORBIDDEN** by product rules |

### Hard blockers

1. **Scholarly approval** — AI cannot mark Approved/Published.
2. **Licensing** — many modern tafsir editions (incl. Al-Muyassar CC-BY-NC-ND reports; Quran.com redistribution limits) cannot be blindly bundled.
3. **Public-domain classical Arabic** (e.g. Ibn Kathir original) is reusable in principle; **specific digital editions/translations** need per-file verification.

---

## Execution order (this track)

| Phase | Work | Status |
|-------|------|--------|
| A | Inspect Phase 0–7 + capabilities | **COMPLETE** |
| B | Source catalog + licensing report | IN PROGRESS |
| C | Automation scripts + review workflow docs | IN PROGRESS |
| D | Al-Fatihah draft tafsir + surah pilot | NEXT |
| E | Validate pilot; keep `published_count=0` until human approve | PENDING |
| F | Batch remaining surahs | PENDING |
| G | 25 prophets drafts | PENDING |
| H | Seerah drafts | PENDING |
| I | Integrate **approved** packs only + regression | PENDING |

---

## Working directories

```
content_production/
  drafts/          # review-ready JSON (not published)
  review/          # reviewer checklists / decisions
  scripts/         # validate / coverage / promote
  reports/         # machine-generated coverage dumps
docs/content_production/
  *.md             # governance docs
assets/knowledge/  # only published (or non-visible draft staging)
```

**Promotion rule:** `scripts/promote_approved_to_assets.py` may copy only items with `status=approved` into runtime packs and set `published` **only after** an explicit human `review/APPROVAL.json` signature. Default path never auto-publishes.

---

## Counts policy

Never report a domain complete because UI exists. Track:

- expected / researched / drafted / validated / in_review / approved / published / blocked

See `CONTENT_COVERAGE.md`.
