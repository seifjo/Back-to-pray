# AlNoor Quran Hifz Assistant — Product Specification

- **Arabic name:** مساعد حفظ القرآن الكريم
- **English identifier:** Quran Hifz Assistant
- **Status:** Approved design for implementation
- **Date:** 2026-11-29
- **Host application:** Existing AlNoor Flutter application

## 1. Product purpose

AlNoor Quran Hifz Assistant is a local-first memorization coach that helps a user define realistic goals, follow an adaptive daily plan, memorize and revise selected Quran ranges, record private recitations, self-evaluate, and track long-term progress.

The feature must feel native to AlNoor and must reuse the application's verified Quran text, reader, reciter catalog, audio player, theme, localization, navigation, persistence conventions, and notification infrastructure.

The assistant is not a substitute for a qualified Quran teacher. It must not claim to evaluate Tajweed, makharij, sifat of letters, scholarly correctness, or certification.

## 2. Approved product decisions

1. The first release uses a **manual-first recognition boundary**. Recording, replay, manual evaluation, and Quran word comparison are implemented. The speech-recognition adapter reports that no validated Arabic/Quran recognition engine is configured. It never fabricates a transcript or confidence score.
2. Metadata uses a **schema-versioned JSON document in SharedPreferences**. Audio is stored as one private file per recording in the application documents directory. Hive is not activated for this feature because the application currently has no Hive runtime or conventions.
3. **Page-based memorization is unavailable in v1.** AlNoor has accurate ayah and Juz metadata but no verified ayah-to-page mapping. The existing page estimate must not be used for memorization boundaries.
4. Ayah-by-ayah and grouped-ayah modes are supported. The interface language follows AlNoor's existing Arabic/English setting.
5. No backend, account dependency, cloud synchronization, external audio upload, analytics collection, or public sharing is added.
6. The feature is implemented in phases, but planning is not a terminal deliverable. Each phase includes implementation and verification.

## 3. Existing infrastructure reused

| Concern | Existing AlNoor implementation | Hifz use |
|---|---|---|
| State management | Provider / `ChangeNotifier` | One Hifz feature provider; no competing state solution |
| Quran text | `assets/quran/uthmani.json` through `QuranService` | Canonical display and comparison source |
| Quran structure | `QuranData`, `QuranMetadata`, `KnowledgeContentValidator` | Surah, ayah, Juz, and range validation |
| Reader | `SurahDetailScreen` through `QuranNavigation.openAyah` | Open exact target surah/ayah/range |
| Reciter catalog | `QuranAudioCatalog`, `QuranReciterCatalog`, `QuranAudioSettingsProvider` | Select existing reciter and build ayah tracks |
| Reciter playback | `IslamicAudioPlayer`, `AlNoorAudioHandler`, `just_audio`, `audio_session` | Existing reciter queue, speed, offline tracks, and media session |
| Local playback | Existing `just_audio` dependency | Separate player instance for private user recordings |
| Persistence | Versioned SharedPreferences keys and JSON models | Hifz state schema and migrations |
| File storage | `path_provider` | App-private recording files |
| Permissions | `permission_handler` | Microphone permission and denial states |
| Notifications | `NotificationService`, `flutter_local_notifications`, `timezone` | Hifz reminder scheduling through an extended service API |
| Theme | `AppTheme`, Material 3 themes | Teal/gold identity, light/dark compatibility |
| Typography | Amiri via `AppTheme.quranArabic` | Quran text and Arabic UI |
| Localization | `AppLocalizations`, Arabic/English locales | All Hifz strings and notification copy |
| Feature entry | `MoreFeatureRoute`, `MoreFeaturesCatalog`, `MoreFeatureNavigator` | More-screen entry and quick access |
| Tests | `flutter_test`, existing Quran integrity and regression suites | New domain, repository, widget, and regression tests |

## 4. Scope

### 4.1 Included

- First-time six-step onboarding and later editing.
- Existing memorization selection by surah, Juz, and custom ayah range.
- Revise-first selections that are independent from new-memorization selections.
- Daily availability, study days, preferred time, goal, target period, portion preference, reciter, and listening repetitions.
- Deterministic adaptive planning with persisted plan versions and adjustment reasons.
- Daily session with new memorization, recent revision, older revision, listening/repetition, and recitation tasks.
- Ayah-by-ayah and grouped-ayah memorization.
- Existing-reader navigation to exact references.
- Existing reciter playback with finite ayah/range repetition coordination.
- Private recording with start, pause, resume, stop, waveform, duration, playback, deletion, and metadata.
- Manual self-evaluation and evaluation history.
- Pure Quran text normalization and word comparison for future or test-provided transcripts.
- Honest unavailable recognition state in v1.
- Verse/segment mastery, weak-verse tracking, and spaced revision.
- Seven recitation/test modes restricted to memorized or explicitly selected test content.
- Progress dashboard with derived, non-misleading metrics.
- Memorization and revision reminders with active days and quiet hours.
- Arabic/English strings, RTL Quran presentation, light/dark themes, accessible controls, and responsive layouts.
- Automated tests and the eight requested technical documents.

### 4.2 Excluded or blocked

- Real speech recognition until a validated engine is selected and configured.
- Tajweed, articulation, pronunciation, or scholarly certification claims.
- Page-based memorization until verified page-boundary metadata is available.
- Cloud synchronization, external transcription, audio upload, public sharing, and backend accounts.
- Automatic mastery based on one recording or transcription alone.
- Any second Quran text database or modified canonical Quran text.
- Approximate page boundaries derived from ayah counts.

## 5. User experience

### 5.1 Entry and onboarding

The feature appears in More under the Quran/memorization category. A first-time user sees a polished Arabic-first onboarding flow with a step indicator, back navigation, and editable answers.

Onboarding steps:

1. **Personal profile:** optional display name. Interface language follows AlNoor settings. Age is not collected because it does not affect planning.
2. **Current memorization:** beginner, selected surahs, selected Juz, or large existing memorization. Users can select memorized surahs/Juz, custom ranges, and revise-first content. Memorization is never assumed to be continuous from Al-Fatiha.
3. **Daily availability:** 10–15, 20–30, 45, 60, or custom minutes; study days per week; preferred time; separate memorization/revision sessions.
4. **Goal:** specific surah, Juz, multiple Juz, complete Quran, or maintain/strengthen existing memorization; optional target period where realistic.
5. **Preferences:** ayah-by-ayah, small groups, or custom portions; existing reciter; repetitions per ayah. Page mode is displayed as unavailable with an explanation.
6. **Plan review:** daily new/revision workload, expected time, weekly targets, estimated completion range, and adaptation explanation. The plan is activated only after approval.

All answers remain editable. Changing time, goal, memorization selections, reciter, or repetitions triggers the appropriate plan recalculation or reminder update.

### 5.2 Main navigation

The Hifz shell contains five destinations:

- الرئيسية
- خطة اليوم
- التسميع
- المراجعة
- إحصائياتي

An `IndexedStack` preserves screen state across tab changes. Recording and session state live above the screens in the provider/services so navigation cannot silently discard them.

### 5.3 Daily session

The daily screen shows today's targets, surah/ayah references, estimated duration, task types, and session progress. Tasks open the existing Quran reader at the exact validated reference. The session itself supports:

- One ayah at a time or a selected group.
- Canonical text display with hide/reveal.
- Reciter playback and configurable finite repetition.
- Previous/next navigation within the selected range.
- Recording and replay.
- Manual evaluation and optional notes.
- Clear completion and incomplete states.

### 5.4 Recitation and evaluation

After recording, the user can replay, delete, record again, submit assisted comparison, or self-evaluate. V1 assisted comparison explains that recognition is unavailable and does not display a fake result.

Manual evaluation options are:

- متقن
- جيد ويحتاج مراجعة
- غير متقن
- لم أتم التسميع

The user can add notes and override any future assisted suggestion. Evaluation history is preserved.

### 5.5 Revision and tests

Revision areas show today's revision, overdue revision, weak verses, recently memorized passages, and completed sessions. Overdue work never disappears merely because a date passed.

Test modes:

1. Open-book recitation.
2. Closed-book recitation.
3. Complete the missing ayah.
4. Random memorized ayah.
5. Full surah recitation.
6. Random range test.
7. Weak-verses test.

A test can select only content marked memorized or explicitly included in the test scope. Unmemorized content is never scored as a failure.

### 5.6 Progress dashboard

The dashboard derives its values from stored segments, mastery, tasks, recordings, evaluations, and revision sessions. It shows:

- Memorized surahs, Juz, and ayahs.
- Current goal progress.
- Memorized, practiced, needs-revision, mastered, and not-assessed distributions.
- Weak-verse count.
- Revision completion and overdue count.
- Recording-session count and total practice time.
- Weekly and monthly activity.
- Current and best consistency streaks.

Metric definitions are explicit:

- A surah or Juz counts as fully memorized only when every ayah in its validated boundary has at least memorized status; partial ranges are shown separately.
- Memorized ayah count is the number of distinct canonical ayahs marked memorized or mastered, without double-counting overlapping selections.
- Goal progress is distinct goal ayahs marked memorized or mastered divided by all distinct ayahs in the approved goal, displayed with both counts.
- Revision completion is completed due revision tasks divided by all tasks due in the selected period; overdue work is reported separately.
- Practice time is accumulated active session time from the session timer. Recording duration is reported separately and is not added again.
- A consistency streak counts distinct local calendar days with at least one completed Hifz task. A missed day resets the current streak but never deletes history.

Percentages always display their denominator or scope. Task completion alone never implies mastery.

## 6. Adaptive planning engine

The planner is a pure, deterministic domain component. Inputs include profile, goal, existing memorization, available minutes, study days, recent completion, assessments, weak verses, revision backlog, reported difficulty, and current workload.

A daily plan may contain:

1. New memorization.
2. Recent memorization revision.
3. Older memorization revision.
4. Listening and repetition.
5. Recitation test.

Planning rules:

- Reserve time for due, overdue, and weak revision before adding new material.
- Reduce new memorization when revision difficulty or weak-verse pressure rises.
- Increase workload gradually only after sustained comfortable completion and within the available minute budget.
- Redistribute unfinished work realistically after a missed day.
- Recalculate future workload after several days off without creating punitive backlog.
- Regenerate future tasks when time or goals change.
- Preserve completed historical tasks and evaluations.
- Persist plan version, generation date, preferences snapshot, tasks, completion state, and adjustment reasons.
- Use explicit range boundaries from validated Quran references; never infer page boundaries.

Completion estimates are ranges based on workload and observed completion, not guaranteed dates.

## 7. Mastery, weak verses, and spaced revision

Each ayah or memorization segment stores status, successful attempts, attempts requiring revision, last practice date, last evaluation, mastery level, next revision date, and notes.

Mastery updates consider:

- Manual evaluation.
- Assisted comparison when a real engine is later available.
- Previous performance.
- Repeated results over time.
- User override.

A single success cannot permanently mark a difficult passage mastered. Recognition uncertainty is tracked separately from a definite user-reported error.

Weak verses include frequently missed passages, repeated recognition uncertainty, user-marked revision items, and passages not reviewed recently.

Initial revision intervals are same day, next day, three days, one week, two weeks, and one month. Struggle shortens the interval; sustained strength gradually lengthens it. These are configurable learning defaults, not scientific guarantees. Historical revision records are immutable.

## 8. Recording and audio

The recording workflow supports range selection, microphone permission, start, pause, resume, stop, duration, amplitude waveform, playback, replay, deletion, and reevaluation.

Recording metadata includes:

- Recording ID.
- Surah and starting/ending ayah.
- Duration.
- Creation date.
- Relative private-file reference.
- Evaluation status.

Storage rules:

- One audio file per recording in an app-private Hifz directory.
- No unnecessary duplicate files.
- Relative filenames in metadata; absolute paths are resolved at runtime.
- User deletion removes the file and all related metadata.
- Missing or corrupt files produce a recoverable error state.
- Microphone denial produces an explanation and settings path, not a fake recording.

Reciter audio uses the existing global player and catalog. A Hifz repetition coordinator builds a finite queue by repeating the selected existing ayah tracks the configured number of times and stops after the final track. Private recording playback uses a separate `just_audio` player so it does not replace the reciter queue. Playback is paused or coordinated before recording to avoid microphone/speaker interference.

## 9. Speech recognition and text comparison

### 9.1 Recognition boundary

`SpeechRecognitionService` is an abstraction with explicit availability and consent states. V1 provides `UnavailableSpeechRecognitionService`, which reports that no validated Arabic/Quran engine is configured. It returns no transcript and no confidence data.

A future adapter must declare:

- Engine identity and version.
- On-device versus external processing.
- Internet requirement.
- Privacy/consent behavior.
- Supported platforms.
- Known Quranic limitations.

No future adapter may silently upload audio. External processing requires separate explicit consent each time the user chooses it.

### 9.2 Comparison engine

The comparison engine accepts canonical text from `QuranService` and a transcription supplied by a real engine or deterministic test fixture. It preserves the original Quran text for display and creates a separate normalized representation for comparison.

Normalization may remove diacritics and tatweel, standardize recognition punctuation/tokenization, and handle documented hamza/orthographic variants. It must not silently remove meaningful words or alter canonical display text.

The engine identifies possible:

- Omitted words.
- Substitutions.
- Additional or repeated words.
- Ordering differences.
- Uncertain recognition segments.

Output is a set of reviewable possible differences, not a verdict. Missing transcription is never proof of a memorization mistake.

## 10. Persistence and migrations

The Hifz repository stores one schema-versioned JSON document under a namespaced SharedPreferences key. Writes are serialized to prevent lost updates. Reads tolerate missing fields, unknown enum values, and malformed optional records without discarding valid history.

The document contains:

- Schema version.
- Profile and onboarding-completion state.
- Memorization and revise-first selections.
- Goal and preferences.
- Current and historical plans/tasks.
- Segments and mastery.
- Recording metadata.
- Recognition results.
- Evaluations.
- Revision schedules and sessions.
- Reminder preferences.
- Derived-statistics inputs required for historical reporting.

Audio binaries are not stored in SharedPreferences. Migrations are deterministic, versioned, and covered by tests. A failed save is surfaced to the user and does not silently claim success.

## 11. Notifications

The existing notification service is extended with a generic zoned scheduling API for Hifz reminders and a dedicated non-overlapping notification ID range.

Users can independently configure:

- Daily memorization reminder.
- Revision reminder.
- Preferred time.
- Active days.
- Quiet hours.
- Enable/disable controls.

Changing preferences cancels and reschedules affected reminders. Disabled reminders are cancelled. Permission denial and platform exact-alarm limitations are shown honestly. Notification copy is encouraging and never guilt-based.

## 12. Privacy and religious accuracy

- Microphone access is requested only for recording.
- Recordings remain local by default and are never uploaded in v1.
- No hidden audio processing, analytics, or public sharing is added.
- Users can delete individual recordings and all Hifz data.
- Only AlNoor's existing canonical Quran source is used.
- Quran text is never generated, replaced, or modified.
- Recognition and comparison results are labeled as assistance, not certification.
- The product never claims speech recognition verifies Tajweed or full recitation correctness.

## 13. Error and edge states

The feature provides explicit states for:

- First launch, loading, empty, populated, and error states.
- Invalid surah/ayah ranges.
- No memorized content available for a test.
- Microphone permission not determined, denied, restricted, or permanently denied.
- Recorder start/stop failure.
- Missing or corrupt recording file.
- Reciter or ayah audio unavailable.
- Offline reciter playback when audio is not downloaded.
- Recognition unavailable.
- Notification permission denied and exact alarms unavailable.
- Quiet hours suppressing a reminder.
- Storage write failure.
- Schema migration failure or unknown future fields.

No error state may be represented as successful memorization, recognition, or evaluation.

## 14. Accessibility and visual design

- Use existing Material 3 themes, teal/gold accents, card styles, and Amiri Quran typography.
- Support Arabic RTL and English localization without duplicating layout systems.
- Maintain accessible touch targets and semantic labels.
- Do not communicate status by color alone.
- Support dynamic text sizing and responsive phone layouts.
- Use restrained transitions and progress indicators.
- Provide attractive, useful empty states and clear loading/error feedback.

## 15. Verification strategy

Before implementation, run the existing test suite to establish a baseline and distinguish pre-existing failures from regressions.

New automated coverage includes:

- Onboarding first launch, editing, memorization selection, goal configuration, and plan approval.
- Planner behavior for availability, goals, existing memorization, missed days, weak verses, recalculation, and preserved history.
- Range validation, Juz boundaries, and invalid references.
- Recording permission, lifecycle, playback, deletion, metadata persistence, and missing-file behavior using fakes.
- Comparison exact match, missing/additional/substituted/repeated words, diacritics, hamza normalization, uncertainty, invalid references, and ordering.
- Manual evaluation, automatic uncertainty, user override, mastery updates, and revision priority.
- Spaced revision intervals, overdue retention, weak-verse selection, and test-scope safety.
- Repository serialization, migrations, unknown fields, and failed writes.
- Reminder active days, quiet hours, cancellation, and rescheduling.
- Dashboard calculations and misleading-percentage prevention.
- Widget tests for onboarding, daily session, navigation state retention, recording states, dashboard, and errors.
- Regression tests for the existing reader, reciter playback, navigation, saved library, notifications, feature registry, and Quran integrity.

Verification commands and actual outcomes will be recorded in `TEST_PLAN.md` and `IMPLEMENTATION_REPORT.md`. Real recognition accuracy is out of scope until a validated engine exists.

## 16. Implementation phases

1. **Repository and technical audit.**
2. **Feature architecture, models, persistence, and onboarding.**
3. **Adaptive planning engine.**
4. **Daily memorization and existing-reader integration.**
5. **Recording and playback.**
6. **Speech-recognition abstraction and word comparison.**
7. **Dual evaluation and weak-verse tracking.**
8. **Spaced revision and test modes.**
9. **Dashboard and reminders.**
10. **UI polish, accessibility, performance, and full regression testing.**

Each phase must leave the application buildable. Capabilities that are unavailable remain clearly labeled and must never be presented as functional.

## 17. Required documentation

The implementation creates and maintains:

- `PRODUCT_SPECIFICATION.md`
- `TECHNICAL_ARCHITECTURE.md`
- `ADAPTIVE_PLANNER.md`
- `SPEECH_RECOGNITION.md`
- `AUDIO_PRIVACY.md`
- `DATA_SCHEMA.md`
- `TEST_PLAN.md`
- `IMPLEMENTATION_REPORT.md`

The implementation report records implemented features, reused infrastructure, dependencies, models/migrations, planner behavior, recording/playback, recognition limitations, comparison limitations, evaluation behavior, revision, notifications, privacy, changed files, actual tests, build results, blockers, and manual Android testing instructions.

## 18. Acceptance criteria

The feature is accepted when:

- A user can open it from More and complete or resume onboarding.
- Existing memorization can be selected without assuming a continuous Quran range.
- The user can review and approve a realistic adaptive plan.
- Today's tasks open the correct canonical verses in the existing reader.
- Ayah-by-ayah and grouped memorization work with existing reciter audio.
- A user can record, pause/resume, replay, evaluate, and delete a private recitation.
- Recognition is honestly unavailable in v1 and never fabricates results.
- Word comparison passes deterministic synthetic tests.
- Manual evaluation updates mastery and revision priority without one-attempt permanent mastery.
- Weak verses and overdue revision remain visible.
- All seven test modes restrict content to the allowed scope.
- Dashboard metrics are derived accurately and distinguish memorization states.
- Reminders respect preferences, quiet hours, permissions, and cancellation.
- Existing functionality and Quran integrity tests remain intact.
- Full analysis, tests, and applicable builds report actual results.
- Remaining limitations and blockers are documented rather than concealed.
