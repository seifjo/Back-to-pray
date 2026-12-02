# AlNoor — Quality, Quran Integration & Recovery Improvements

**Date:** 2026-11-19  
**Scope:** Prophets/Seerah content quality, Quran deep links, in-reader tafsir, Recovery reminders

---

## 1. Root causes of reported problems

| Report | Root cause |
|--------|------------|
| Prophets repetition / weak flow | Batch rewrite scripts reused identical `source_context` and one-word `lessons_ar` across chapters |
| Seerah too thin | Early batch chapters had short Egyptian layers (~100–140 chars) without real teaching depth |
| Quran topics don’t open ayah | `_openQuranRef` and related callers pushed `SurahDetailScreen(surah)` only — ayah id ignored |
| Tafsir missing in reader | UI opened `AyahTafsirScreen`, but runtime `tafsir_ayah` pack had `published_count: 0` |
| Recovery reminders missing | Recovery `JourneyProvider` never called `NotificationService`; `scheduleEndOfDayReminder` existed unused |

---

## 2. Files changed (high level)

### Content pipeline
- `content_production/scripts/detect_prophet_seerah_quality.py`
- `content_production/scripts/rewrite_quality_prophets_dedupe.py`
- `content_production/scripts/rewrite_quality_seerah_deepen.py`
- `content_production/scripts/promote_to_runtime_assets.py` (adds `promote_tafsir_ayah`)
- Drafts + runtime under `content_production/drafts/**` and `assets/knowledge/**`
- `docs/quality_improvements/PROPHETS_SEERAH_CONTENT_FIXES.md`

### Quran navigation & tafsir UI
- `lib/core/navigation/quran_navigation.dart` (**new**)
- `lib/screens/quran/quran_screen.dart` (`SurahDetailScreen` deep-link args + highlight)
- `lib/screens/quran/ayah_tafsir_sheet.dart` (**new** in-reader sheet)
- Prophets / Seerah / search / saved / continue-reading call sites

### Recovery reminders
- `lib/models/active_journey.dart`
- `lib/core/services/recovery_reminder_planner.dart`
- `lib/core/services/recovery_reminder_notifications.dart`
- `lib/core/services/notification_service.dart`
- `lib/providers/journey_provider.dart`
- `lib/screens/journeys/active_journey_dashboard.dart`
- `lib/screens/settings/settings_screen.dart`
- `lib/screens/stats/advanced_stats_screen.dart`
- `lib/l10n/app_localizations.dart`

### Tests
- `test/quran_navigation_test.dart`
- `test/recovery_reminders_test.dart`
- `test/phase7_qa_integrity_test.dart`
- `test/knowledge_foundation_test.dart`

---

## 3. Content corrections (Prophets)

- Removed **99** duplicate within-prophet `source_context` blocks → **0**
- Expanded short/generic lessons (180 short tags → sentence-level lessons)
- Unique per-chapter source context from `quran_refs`
- Certainty notes reinforced: Quranic vs non-Quranic disclaimers
- No invented dialogue / Isra’iliyyat as facts

See `PROPHETS_SEERAH_CONTENT_FIXES.md` for before/after quotes.

---

## 4. Examples of duplicate content removed

**Before (many prophets):**  
`source_context.egyptian_ar` = «بنرجع لآيات القرآن من غير قصص زيادة.» on every chapter.

**After (example Hud):**  
Chapter-specific context referencing that chapter’s Quran refs / theme.

**Before lessons:** `["التوحيد", "الصبر"]` repeated across prophets.  
**After:** Distinct sentence lessons tied to chapter purpose.

---

## 5. Seerah improvements

- Deepened chapters where Egyptian &lt; 280 or classical &lt; 180
- Thin Egyptian (&lt; 140): **5 → 0**
- Dual layers: classical historical narration + deeper Egyptian teaching (not literal paraphrase)
- Chronology / disputed notes preserved in `chronology_notes`
- Still `scholarly_approval: none` / educational runtime

---

## 6. Quran topic → reader deep links

Reusable API: `QuranNavigation.openRef` / `validateRef` / `openAyah`

Supports:
- `2:255` single ayah  
- `1:1-3` ranges  
- Multiple chips (each validated)  
- Invalid refs → snackbar + debug log, **no wrong navigation**

`SurahDetailScreen` now accepts:
- `initialAyahNumber`
- `highlightAyahNumber` / `highlightAyahTo`
- `openTafsirOnArrive`

Wired from: prophets, seerah, knowledge search, saved library, continue reading.

---

## 7. Tafsir inside Quran reader

- Ayah chip / book icon / long-press → **`AyahTafsirSheet`** (bottom sheet) using **same** `TafsirProvider` / `TafsirRepository`
- Full-screen `AyahTafsirScreen` still available via “Open tafsir”
- Word tap → existing `WordExplanationSheet` (word pack still empty / honest unavailable)
- Educational promote: **6236** ayah records
  - Thin `ayah_index.json` (`storage: per_surah`) + lazy packs `tafsir/ayah_by_surah/{NNN}.json`
  - Classical: Mukhtasar (CC BY attribution path)
  - Egyptian: AlNoor teaching layer
  - Manifest: `scholarly_certification: pending` — **not** labeled as verified classical certification
- UI shows educational disclaimer when content is shown

---

## 8. Recovery reminder architecture

```
JourneyProvider._syncRecoveryReminders()
  ├─ active + dailyCheckInEnabled → scheduleRecoveryDailyCheckIn
  ├─ active + motivationRemindersEnabled → scheduleRecoveryMotivationSlots (IDs 4200–4299)
  └─ paused/ended/disabled → cancelAllRecoveryReminders
```

- Interval: **2h or 3h** within user active window  
- Quiet hours respected via `RecoveryReminderPlanner`  
- Daily check-in independent of interval  
- Privacy: notifications never include `journeyId` / habit name  
- Stats: `unrecordedDays` ≠ failure; success rate uses recorded days only  
- Optional check-in fields: notes / challenges / triggers (nullable)

---

## 9. Notification permissions & platform limits

- Reuses `NotificationService.requestPermissions()` (Android POST_NOTIFICATIONS + exact alarms; iOS alert)
- Channel: `recovery_support` (default importance)
- Boot reschedule: existing `flutter_local_notifications` boot receiver
- Exact times not guaranteed under Android Doze / OEM battery optimizations
- iOS: local notifications only; no background fetch mode required for scheduled locals
- Permission denied: dashboard snackbar directs user to device settings

---

## 10. Tests executed

| Suite | Result |
|-------|--------|
| `test/recovery_reminders_test.dart` + spiritual journeys | **15 passed** (earlier run) |
| `test/quran_navigation_test.dart` | run with knowledge suite below |
| `test/phase7_qa_integrity_test.dart` | updated for `tafsir_ayah: 6236` |
| `test/knowledge_foundation_test.dart` | updated for published educational ayah |

Full regression command used in delivery:

```bash
flutter test test/quran_navigation_test.dart test/recovery_reminders_test.dart test/phase7_qa_integrity_test.dart test/knowledge_foundation_test.dart test/prophets_encyclopedia_test.dart test/seerah_encyclopedia_test.dart test/surah_explanations_test.dart
```

**Local results (2026-11-19):** `quran_navigation` + `recovery_reminders` + `phase7` + `knowledge_foundation` → all green after lazy tafsir pack switch (see latest `flutter test` run).

---

## 11. Remaining blockers

1. **Scholarly review** still required for all educational religious content (prophets, seerah, surah, ayah).  
2. **Word-level tafsir pack** still `published_count: 0`.  
3. **Hadith refs** on prophets/seerah largely empty — authentic hadith linking needs curated scholarly pass.  
4. Prophets narrative depth still uneven for minor prophets vs Adam/Musa benchmarks.  
5. Recovery motivation messages are privacy-safe generics; optional “religious style” toggle not implemented.  
6. Device-level exact notification delivery depends on OEM settings.

---

## 12. Manual device-testing instructions

### Quran deep link
1. Open Prophets → Adam → tap a Quran ref chip (e.g. `2:30`).  
2. Confirm reader opens Al-Baqarah near ayah 30 with green highlight.  
3. Back returns to prophet chapter.  
4. Tap an invalid chip path (if testing via debug) → snackbar, no wrong ayah.

### In-reader tafsir
1. Open Al-Fatihah → tap ayah number or book icon.  
2. Bottom sheet shows Egyptian then classical layers (educational disclaimer).  
3. Long-press ayah text → same sheet.  
4. Word tap → sheet; word meaning may be unavailable until word pack curated.

### Recovery reminders
1. Start a Recovery Journey → enable motivation (2h) + daily check-in.  
2. Grant notification permission.  
3. Confirm discreet notification text (no habit name).  
4. Pause/end journey → confirm reminders cancel.  
5. Skip a day → stats treat as “not recorded”, not automatic failure.  
6. Complete daily check-in from notification / dashboard.

### Content sanity
1. Compare Adam vs a previously template prophet — chapters should not share identical source_context.  
2. Seerah early Makkah chapters should read as fuller Egyptian explanations.
