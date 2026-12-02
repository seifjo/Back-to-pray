# PROPOSED_ARCHITECTURE.md — Knowledge Platform Extension

**Phase:** 0 proposal only — **awaiting explicit user approval before Phase 1**  
**Principle:** Extend AlNoor; do not rewrite.

---

## 1. Architectural decision summary

| Decision | Choice | Justification |
|----------|--------|---------------|
| State management | Keep **Provider** | Already wired for entire app; rewriting to Riverpod/Bloc is unjustified churn |
| Navigation | Keep imperative Navigator + More catalog enums | Matches current `MoreFeatureRoute` pattern; add routes carefully |
| Quran reader | **Extend** `quran_screen.dart` | Mandatory: preserve reading + audio; add ayah/word gestures |
| Audio | Reuse **single** `IslamicAudioPlayer` | Explicit product rule; already shared |
| Content storage | Bundled **JSON/NDJSON assets** (+ optional later remote cache) | Matches hadith explanations; Hive unused — do not introduce Hive unless SharedPreferences/files prove insufficient |
| Content vs UI | Repositories + models + asset packs | Never hardcode encyclopedic prose in widgets |
| Religious publish gate | `ContentStatus` + only `published` in UI | Aligns with Draft→Review→Approved→Published requirement |
| Dual language layers | Fields: `classicalAr` + `egyptianAr` (+ optional `en`) | Product requirement; English optional where licensed |

---

## 2. Layered design

```
UI (screens/widgets)
    ↓
Providers (ChangeNotifier) — session, bookmarks, progress, search queries
    ↓
Repositories — TafsirRepository, SurahExplanationRepository,
               ProphetStoryRepository, SeerahRepository, KnowledgeSearchRepository
    ↓
Content stores — asset loaders + validators + local progress/bookmark prefs
    ↓
Immutable Quran text — QuranService / uthmani.json (read-only)
```

Firebase remains **out of band** for religious knowledge packs (Race-only), unless a future approved CMS is designed separately.

---

## 3. Integration points (exact existing files)

### Feature A — Quran-integrated tafsir

- **Host UI:** `lib/screens/quran/quran_screen.dart` (surah detail list)
- **Gesture plan:**
  - Long-press or dedicated “تفسير” action on ayah row → tafsir bottom sheet / route
  - Word interaction: introduce a **word-aware ayah renderer** widget that does not break scroll/audio
- **Preserve:** play button, last-read bookmark, Amiri/RTL rendering, offline text
- **Pattern clone:** `HadithExplanationScreen` section layout + unavailable state

### Feature B — Surah explanations (unified)

- **Entry 1:** More → new `MoreFeatureRoute.surahExplanations`
- **Entry 2:** Quran surah detail AppBar / header action → same `surahId`
- **Single repository** keyed by `surah_id` (1–114)

### Feature C — Prophets

- More → `MoreFeatureRoute.prophets`
- Chapter reader reusable with Seerah

### Feature D — Seerah

- More → `MoreFeatureRoute.seerah`
- Chronological periods → chapters; progress store

### Cross-cutting (Phase 6)

- Extend `SavedContentType` in `saved_library.dart`
- Extend `SavedLibraryRepository`
- Optional Knowledge Search screen from More / Quran tools
- Reading progress prefs keys namespaced (`tafsir_progress_v1`, `seerah_progress_v1`, …)

---

## 4. Quran word interaction (technical approach)

**Do not** invent a second mushaf engine.

Recommended approach after Phase 1 spike:

1. Tokenize ayah text into display units **without altering Unicode code points** (split on spaces / confirmed orthography rules).
2. Stable `word_id = surah:ayah:wordIndex` (0-based within ayah).
3. Wrap tokens in `WidgetSpan` / custom rich text with large hit targets.
4. On tap: resolve `WordExplanation` by id; if missing → fall back to **verse-context** explanation for that ayah (never invent standalone meanings).
5. Gesture arena: ensure ayah scroll and audio buttons remain primary; word tap secondary.

Validation: surah/ayah counts must continue to match `uthmani.json`.

---

## 5. Content packaging strategy

```
assets/knowledge/
  manifest.json                 # versions, licenses, pack statuses
  tafsir/
    ayah/{surah}_{ayah}.json    # or chunked packs per juz/surah
    words/{surah}.json          # sparse word entries
  surah_explanations/
    {surah_id}/overview.json
    {surah_id}/sections.json
  prophets/
    index.json
    {prophet_id}/chapters.json
  seerah/
    periods.json
    chapters/{chapter_id}.json
```

Lazy-load by surah/prophet/chapter. Never load entire encyclopedia into memory at startup.

---

## 6. Provider additions (proposed — Phase 1+)

| Provider | Responsibility |
|----------|----------------|
| `TafsirProvider` | Load ayah/word content, nav prev/next, text size |
| `SurahExplanationProvider` | Overview + sections + progress |
| `ProphetStoriesProvider` | Index + chapter progress |
| `SeerahProvider` | Periods + chapters + progress |
| `KnowledgeSearchProvider` | Cross-index query (Phase 6) |

Keep providers thin; heavy parsing in repositories/services.

---

## 7. UI system alignment

Reuse:

- `AppTheme` emerald/gold/neutrals
- `IslamicPatternPainter` / motif widgets
- More `FeatureCard` pattern
- Bottom sheets / Material 3 cards consistent with Hadith explanation & Asma detail
- `AppLocalizations` keys for all chrome strings (content body stays in content packs)

Avoid a disconnected “new product” visual language.

---

## 8. Explicit non-goals for architecture

- Replacing Provider
- Replacing Quran reader with a third-party mushaf SDK unless later approved
- Second audio service
- Storing approved tafsir only on Firebase with no offline pack
- AI-generated text marked `published` without human review metadata

---

## 9. Expected Phase 1 file footprint (preview)

**Create (typical):**

- `lib/models/knowledge/*`
- `lib/core/services/knowledge/*_repository.dart`
- `lib/core/services/knowledge/content_validator.dart`
- `assets/knowledge/manifest.json` (+ empty/skeleton packs)
- `test/knowledge/*`

**Modify:**

- `pubspec.yaml` (assets path only if needed)
- `more_features_catalog.dart` / `more_features_screen.dart` (later phases for routes)
- `saved_library.dart` / repository (Phase 6 primarily; foundation hooks in Phase 1)

**Do not modify in Phase 1 unless required for foundation hooks:** Quran UI gestures (Phase 2), full More entries for C/D (Phases 3–5).
