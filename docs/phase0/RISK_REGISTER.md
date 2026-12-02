# RISK_REGISTER.md — Phase 0

Severity: **Critical / High / Medium / Low**  
Likelihood: **High / Medium / Low**

---

## R1 — Religious content fabrication pressure

| | |
|--|--|
| **Severity** | Critical |
| **Likelihood** | High (scope is huge) |
| **Description** | Pressure to “fill” 6236 ayahs, 114 surahs, 25 prophets, full Seerah quickly with AI-generated unverified text. |
| **Evidence** | Product requires classical + Egyptian depth; hadith module already refuses unlicensed English. |
| **Mitigation** | ContentStatus gate; unavailable UI; pilot packs; never mark unfinished as COMPLETE. |
| **Owner phase** | All |

---

## R2 — Quran text integrity / word tokenization errors

| | |
|--|--|
| **Severity** | Critical |
| **Likelihood** | Medium |
| **Description** | Word tapping or alternate text sources could alter Uthmani strings, diacritics, or ayah boundaries. |
| **Evidence** | Single source `assets/quran/uthmani.json` (6236 ayahs); reader renders whole-ayah `Text` today. |
| **Mitigation** | Read-only QuranService; validators compare packs to Uthmani; no AI verse generation; tokenization tests. |
| **Owner phase** | 1–2 |

---

## R3 — Breaking existing Quran audio / gestures

| | |
|--|--|
| **Severity** | High |
| **Likelihood** | Medium |
| **Description** | New tap targets compete with scroll, bookmark, play, and mini player. |
| **Evidence** | `quran_screen.dart` ayah rows already have IconButtons + ListView scroll. |
| **Mitigation** | Gesture design spike; regression tests for play + last-read; reuse IslamicAudioPlayer only. |
| **Owner phase** | 2, 7 |

---

## R4 — Copyright / redistribution of tafsir & seerah sources

| | |
|--|--|
| **Severity** | Critical |
| **Likelihood** | High |
| **Description** | Modern tafsir translations, Egyptian adaptations, and seerah compilations may not be redistributable. |
| **Evidence** | Hadith `_meta.limitation` already documents this class of problem. |
| **Mitigation** | License review before import; prefer public-domain classical Arabic + original Egyptian explanations under clear rights; attribution fields mandatory. |
| **Owner phase** | 1–5 |

---

## R5 — Performance with large Arabic content

| | |
|--|--|
| **Severity** | High |
| **Likelihood** | High |
| **Description** | Loading entire encyclopedias or huge JSON into memory will jank lists. |
| **Evidence** | `uthmani.json` ~1.3MB; hadith explanations already substantial; asma/nasheed catalogs are large Dart files. |
| **Mitigation** | Lazy per-surah/chapter packs; pagination; avoid widget-hardcoded prose. |
| **Owner phase** | 1–6 |

---

## R6 — Architecture churn temptation

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | Medium |
| **Description** | Rewriting to Riverpod/Bloc/Hive/new router mid-feature delays delivery and risks regressions. |
| **Evidence** | Provider deeply embedded in `main.dart`; Hive declared but unused. |
| **Mitigation** | Keep Provider; justify any new storage; no second audio stack. |
| **Owner phase** | 1 |

---

## R7 — Bookmark model ambiguity

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | High |
| **Description** | Quran UI bookmark currently equals last-read position; Saved Library has separate `quranBookmark`. New tafsir bookmarks could confuse users. |
| **Evidence** | `QuranProvider` + `quran_screen.dart` `_toggleBookmark`; `SavedContentType.quranBookmark`. |
| **Mitigation** | Separate “last read” vs “saved items”; extend Saved Library types clearly in UX copy. |
| **Owner phase** | 2, 6 |

---

## R8 — Dual-entry content duplication (Surah explanations)

| | |
|--|--|
| **Severity** | High |
| **Likelihood** | Medium |
| **Description** | More path and Quran path accidentally fork data or IDs. |
| **Evidence** | Product explicitly requires one repository. |
| **Mitigation** | Single `surah_id` repository; integration test both entry points. |
| **Owner phase** | 3 |

---

## R9 — Isra'iliyyat and weak narrations presented as fact

| | |
|--|--|
| **Severity** | Critical |
| **Likelihood** | Medium |
| **Description** | Prophet stories / Seerah often include disputed material. |
| **Evidence** | Product rules forbid presenting weak/disputed as established; quiz already careful with “established events.” |
| **Mitigation** | Mandatory grade + certainty fields; UI badges; editorial review. |
| **Owner phase** | 4–5 |

---

## R10 — Firebase coupling / offline failure

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | Low–Medium |
| **Description** | Knowledge features wrongly depend on Firebase init/auth timeouts seen at startup. |
| **Evidence** | `main.dart` Firebase init with timeouts; Race uses RTDB. |
| **Mitigation** | Knowledge packs fully local; no Firebase requirement for tafsir/seerah. |
| **Owner phase** | 1–6 |

---

## R11 — Localization / RTL regressions

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | Medium |
| **Description** | New screens break Arabic shaping, mixed LTR source refs, or English-only chrome. |
| **Evidence** | Manual `app_localizations.dart`; Amiri via Google Fonts. |
| **Mitigation** | Widget tests with `Locale('ar')`; source refs bilingual; chrome via `tr()`. |
| **Owner phase** | 2–7 |

---

## R12 — Scope / schedule overrun

| | |
|--|--|
| **Severity** | High |
| **Likelihood** | High |
| **Description** | Full content for A–D is multi-release work; treating Phase 2 UI as “feature complete” without content is dishonest. |
| **Mitigation** | Phase reports with honest coverage %; pilot packs; roadmap separates code phases from content track. |
| **Owner phase** | Reporting (every phase) |

---

## R13 — Opening surah detail clears audio

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | High (current behavior) |
| **Description** | List → `SurahDetailScreen` calls `_stopAudio()`, interrupting Quran/nasheed playback when entering a surah. |
| **Evidence** | [Quran/audio audit](60d0805d-74c1-4f35-aa9d-326d1b775730); `quran_screen.dart` |
| **Mitigation** | Phase 2: preserve queue unless user starts a different track; regression test. |
| **Owner phase** | 2, 7 |

---

## R14 — Dual journey / legacy recovery stack

| | |
|--|--|
| **Severity** | Medium |
| **Likelihood** | High (already present) |
| **Description** | Parallel `SpiritualJourneyProvider` and legacy `JourneyProvider`/urge/gamification paths increase maintenance cost while adding Features A–D. |
| **Evidence** | [nav/storage audit](b9c03e51-fb8a-4ccd-9eb9-175c595255b8) |
| **Mitigation** | Do not add a third journey system; knowledge features stay separate; optional later consolidation (out of A–D critical path). |
| **Owner phase** | 1 (avoid), 7 (optional cleanup) |

---

## Risk summary for go / no-go

Safe to proceed to Phase 1 **only if** stakeholders accept:

1. Content will ship incrementally with unavailable states.  
2. Licensing review is a hard gate.  
3. Existing Quran reader + global audio are preserved.  
4. Provider/architecture remains unless a later risk forces a justified change.
