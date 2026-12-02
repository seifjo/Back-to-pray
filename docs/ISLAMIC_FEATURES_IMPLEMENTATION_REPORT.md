# Islamic Features Implementation Report

**Date:** 2026-11-17

## Findings (root cause)

Coming Soon / قريباً on Surah Explanations, Prophets, and Seerah was caused by **empty runtime packs** (`assets/knowledge/**` `items: []`) plus the publish gate (`status == published`). UI routes and catalogs (114 / 25 / 14) were already wired.

## What shipped

| Feature | UI | Data model | Runtime published | Scholarly certification |
|---------|----|------------|-------------------|-------------------------|
| Surah explanations | Complete | Complete | **114 overviews + 321 sections** | Pending continuous review |
| Prophets | Complete | Complete | **25 profiles + 75 chapters** | Pending |
| Seerah | Complete | Complete | **14 periods + 42 chapters** | Pending |
| Ayah/word tafsir packs | Complete scaffolds | Complete | **0** (honest empty) | — |
| Islamic Quiz | Upgraded | Extended | **361 educational questions** | Educational bank; pending continuous review |

## Licensing / publish path (honest)

- Classical Mukhtasar text promoted under Tafsir Center **CC BY 4.0** claim + attribution (`https://tafsir.net`).
- Egyptian teaching layer + prophets/Seerah scaffolding: **AlNoor originals**.
- **No fabricated APPROVAL.json / scholar identity.**
- In-app disclaimer: `knowledgeEduDisclaimer`.
- Manifest `published_count` updated; ayah tafsir remains 0.

## Scripts

- `content_production/scripts/promote_to_runtime_assets.py`
- `content_production/scripts/generate_quiz_bank.py`

## Tests

Focused knowledge + quiz suites: **passing** (see CI run log). Full suite run after this report.
