# SOURCE CATALOG

**Access date:** 2026-11-17  
**Purpose:** Track sources for research — not an approval to publish.

| source_id | Title | Author | Access | Redistribution (current assessment) | Use in AlNoor |
|-----------|-------|--------|--------|--------------------------------------|---------------|
| `uthmani_bundled` | Uthmani Quran text (existing) | — | Local `assets/quran/uthmani.json` | Already bundled; do not alter | Reference IDs / counts |
| `ibn_kathir_ar_pd` | تفسير القرآن العظيم | ابن كثير (d. 774 AH) | Classical Arabic work | Original work widely treated as PD; modern editions may carry rights | Thematic cite in drafts |
| `jalalayn_ar_pd_work` | تفسير الجلالين | المحلي والسيوطي | Classical; Wikisource PD scan of old print exists | Underlying work PD-like; modern editions copyrighted | Thematic cite only (no modern edition text bundled) |
| `saadi_ar` | تيسير الكريم الرحمن | السعدي | QUL / spa5k | Modern author (d. 1956 CE) — copyright likely active | Cite + original summary only |
| `muyassar_ar` | التفسير الميسر | لجنة / مجمع الملك فهد | King Fahd Complex | CC-BY-NC-ND reports | Do not bundle until cleared |
| `mukhtasar_ar` | المختصر في التفسير | مركز تفسير | spa5k + HF `tafsircenter/tafsir-mcp-data` | HF + LICENSE-DATA claim **CC BY 4.0** + attribution to tafsir.net | Full classical layer in **drafts**; confirm mirror=Center edition before Published |
| `original_pedagogical_summary` | ملخص تعليمي أصلي | AlNoor draft | Generated | AlNoor-owned; needs scholarly review | Egyptian layer + independent overviews |
| `seerah_classical_bib` | Classical Seerah bibliographic scaffold | ابن هشام / ابن إسحاق tradition | Research | Editions vary | Draft chapters with uncertainty flags |
| `bukhari` / `muslim` | صحيح البخاري / مسلم | البخاري / مسلم | App Hadith seed | Existing careful handling | Reference by number after review |
| `quran_com_api` | Quran Foundation APIs | Quran Foundation | api-docs.quran.com | No shipping raw API dumps as dataset | Live display under ToS only |
| `spa5k_tafsir_api` | Static tafsir JSON mirror | spa5k | jsDelivr / GitHub | MIT code; editions keep own licenses | Draft retrieval aid |

## Verified this session

- Tafsir Center dataset page + LICENSE-DATA: CC BY 4.0 for their packaged Quran/tafsir DB including Mukhtasar (attribution required).
- Jalalayn: classical authors deceased centuries ago; old print on Wikisource marked PD; modern revised editions treated separately (not bundled).

## Unresolved for shipping

- Exact identity match: spa5k `ar-tafsir-al-mukhtasar` ↔ Center CC BY release.
- Saadi / Muyassar redistribution for app stores.
- Edition pages for Seerah classical citations before Approved.
