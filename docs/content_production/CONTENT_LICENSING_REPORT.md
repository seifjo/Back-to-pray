# CONTENT LICENSING REPORT

**Date:** 2026-11-17  
**Rule:** unclear rights → draft + bibliography only; never Published until cleared.

## Summary

| Source | Bundle full text for Published? | Current assessment |
|--------|----------------------------------|--------------------|
| Classical Ibn Kathir Arabic (original work) | Conditionally | PD commonly asserted for the work; modern editions may differ. Used as **thematic cite** in drafts. |
| Tafsir al-Jalalayn (classical work) | Conditionally | Underlying work PD-like; modern typesetting may be copyrighted. **Thematic cite only** in drafts. |
| Modern English Ibn Kathir abridgements | No | Typically copyrighted |
| Al-Saadi (d. 1956 CE) | No (for now) | Modern copyright likely active |
| Al-Muyassar (King Fahd Complex) | No (for now) | RATQ lists CC-BY-NC-ND reports |
| Al-Mukhtasar (Tafsir Center) | Draft OK; Published pending confirmation | Official HF `tafsircenter/tafsir-mcp-data` + `LICENSE-DATA` claim **CC BY 4.0** with attribution to Tafsir Center (https://tafsir.net). spa5k mirror used for drafts — **confirm edition identity match** before shipping. |
| Quran.com API dumps | No as shipped dataset | ToS restrict redistributing raw API data as a package |
| spa5k/tafsir_api | Retrieval aid | MIT code; edition licenses vary |
| Original Egyptian teaching paraphrase | Yes (AlNoor-owned draft) | Still requires scholarly review before Published |
| Original prophet/Seerah educational scaffolding | Yes (AlNoor-owned draft) | Requires scholarly + historical review |

## Source independence measures

1. Parallel bibliographic cites: Ibn Kathir + Jalalayn (no modern verbatim dumps).
2. Independent overview/section packs for 112/114 without relying solely on Mukhtasar for structure.
3. Prophets/Seerah drafts are original scaffolding with Quran refs — not copied modern Seerah books.
4. Where licensing is unclear, prefer original summaries + citations over protected passages.

## Required human actions before any Published promotion

1. Confirm spa5k Mukhtasar Arabic matches the Center’s CC BY 4.0 licensed edition.
2. Apply required CC BY attribution string in-app if shipping Mukhtasar text.
3. Scholarly review of classical + Egyptian layers.
4. Sign `content_production/review/APPROVAL.json` (human only).

## Current shipping state

- **Published runtime count: 0**
- Draft classical Mukhtasar text remains under `content_production/drafts/` only.
