# Technical Findings — Knowledge Activation (2026-11-17)

## Root cause of «قريباً / Coming Soon»

| Layer | Finding |
|-------|---------|
| UI | Library rows badge `*Pending` when ID ∉ repository published set |
| Detail | `KnowledgeUnavailableView` when no `isPublishedVerified` record |
| Runtime assets | `assets/knowledge/**` packs have `items: []`, manifest `published_count: 0` |
| Gate | `available && status == published` (+ validator for surah/tafsir) |
| Drafts | `content_production/drafts/**` status `validation_required` — **not loaded by app** |
| Promote script | Documented but **missing** |

Not a broken route. Catalogs (114 / 25 / 14) already list all entries.

## Quiz baseline

- 36 MCQs in Dart (`islamic_quiz_catalog.dart`), 6 topics, 3 difficulties
- Modes: practice / retryIncorrect / revision
- No adaptive difficulty, fixed-length modes, JSON bank, or 10 categories

## Constraints applied

- Do not invent religious facts or fake APPROVAL.json scholarly signatures
- Mukhtasar classical text: Tafsir Center CC BY 4.0 (attribution required); confirm spa5k mirror
- Egyptian / prophets / Seerah narrative: AlNoor original educational scaffolding
- Publish to runtime only with explicit licensing attribution + educational disclaimer; scholarly certification remains pending in reports
