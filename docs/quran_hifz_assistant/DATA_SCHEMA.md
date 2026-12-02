# Quran Memorization Assistant — Data Schema

**Document date:** 2026-11-29  
**Primary source:** `lib/features/hifz/models/hifz_state.dart`

## 1. Storage envelope

Hifz state is stored locally in SharedPreferences.

```text
key: alnoor_hifz_state_v1
value: JSON object
current schemaVersion: 3
```

Audio bytes are not stored in this JSON document. Recording metadata points to app-private files.

## 2. Top-level fields

| Field | Type | Description |
|---|---|---|
| `schemaVersion` | integer | Schema version; current is `3`. |
| `profile` | object or null | Display name, level, onboarding completion. |
| `goal` | object or null | Goal type, target ranges, optional target date. |
| `preferences` | object | Study and reciter preferences. |
| `selections` | object | Memorized and revise-first ranges. |
| `plans` | array | Versioned plan headers and tasks. |
| `tasks` | array | Aggregate daily task records. |
| `segments` | array | Memorization segments. |
| `mastery` | array | Per-ayah mastery state. |
| `recordings` | array | Private recording metadata. |
| `recognitionResults` | array | V1 unavailable recognition records. |
| `evaluations` | array | Manual and automatic evaluation summaries. |
| `revisionSchedules` | array | Spaced-revision schedules. |
| `revisionSessions` | array | Completed revision sessions. |
| `practiceSessions` | array | Active foreground practice time. |
| `reminders` | object | Memorization/revision reminder preferences. |

## 3. Profile

```text
displayName: string or null
level: HifzMemorizationLevel.name
onboardingCompleted: boolean
```

Unknown level names fall back to `beginner`.

## 4. Goal

```text
id: string
type: HifzGoalType.name
targetRanges: QuranRange[]
targetDate: ISO-8601 string or null
```

Invalid ranges are skipped during goal parsing. Unknown goal types fall back to `surah`.

## 5. Preferences

```text
dailyMinutes: integer              // normalized 10..180
studyDays: integer[]               // unique sorted 1..7
studyTimeMinutes: integer          // clamped 0..1439
separateSessions: boolean
portionMode: HifzPortionMode.name
groupSize: integer                 // normalized 1..20
reciterId: string                  // blank falls back to catalog default
repetitions: integer               // normalized 1..20
```

## 6. Selections

```text
memorized: QuranRange[]
reviseFirst: QuranRange[]
```

The two lists are independent. Invalid ranges are skipped.

## 7. Quran references

A canonical reference is:

```text
surah: integer
ayah: integer
```

A range is:

```text
start: { surah, ayah }
end: { surah, ayah }
```

Ranges are inclusive and must satisfy canonical surah/ayah bounds and ordering.

## 8. Plans and tasks

### Plan

```text
id: string
version: integer
generatedAt: ISO-8601 UTC
startDate: ISO-8601 UTC
dailyMinutes: integer
preferencesSnapshot: Preferences
tasks: HifzDailyTask[]
adjustmentReason: string or null
```

### Daily task

```text
id: string
planId: string
date: ISO-8601 UTC
type: HifzTaskType.name
range: QuranRange
estimatedSeconds: integer
status: HifzTaskStatus.name
completedAt: ISO-8601 UTC or null
adjustmentReason: string or null
```

Task types include new memorization, older revision, recent revision, listening, and recitation test.

Task statuses include pending, completed, skipped, and rescheduled.

A task with an invalid range is malformed and is skipped rather than persisted.

## 9. Memorization segments

```text
id: string
range: QuranRange
status: HifzMasteryLevel.name
createdAt: ISO-8601 UTC
source: string
```

## 10. Mastery

```text
ref: QuranRef
level: HifzMasteryLevel.name
successfulAttempts: non-negative integer
revisionAttempts: non-negative integer
lastPracticeDate: ISO-8601 UTC or null
lastEvaluation: HifzEvaluation.name or null
nextRevisionDate: ISO-8601 UTC or null
notes: string
```

Mastery levels distinguish:

- Not assessed.
- Needs revision.
- Memorized.
- Mastered.

Declared memorization is not automatically treated as assessed mastery.

## 11. Recording metadata

```text
id: string
surah: integer
startAyah: integer
endAyah: integer
durationMs: non-negative integer
createdAt: ISO-8601 UTC
relativePath: string
evaluationStatus: HifzRecognitionStatus.name
```

`relativePath` must be relative. Absolute or rooted paths throw `FormatException` and the record is skipped during state migration.

Audio bytes remain under `hifz_recordings/`.

## 12. Recognition results

```text
id: string
recordingId: string
engine: string or null
status: HifzRecognitionStatus.name
transcript: string or null
uncertainRanges: QuranRange[]
uncertainTokenIndexes: non-negative integer[]
createdAt: ISO-8601 UTC
```

There is no confidence field.

When status is `unavailable`, engine, transcript, uncertain ranges, and uncertain token indexes are forced empty/null.

## 13. Evaluations

```text
id: string
recordingId: string or null
range: QuranRange
automaticSummary: string or null
userEvaluation: HifzEvaluation.name
notes: string
createdAt: ISO-8601 UTC
```

Unknown evaluation names fall back to `notTested`.

## 14. Revision schedules

```text
id: string
range: QuranRange
intervalDays: non-negative integer
nextDueDate: ISO-8601 UTC
lastReviewedAt: ISO-8601 UTC or null
```

## 15. Revision sessions

```text
id: string
date: ISO-8601 UTC
range: QuranRange
completed: integer
total: non-negative integer
completedTaskIds: string[]
```

`completed` is clamped to `0..total`.

## 16. Practice sessions

```text
id: string
startedAt: ISO-8601 UTC
endedAt: ISO-8601 UTC
activeSeconds: non-negative integer
taskId: string or null
```

Practice time records active foreground time. Recording duration is not added to practice time.

Malformed practice timestamps throw `FormatException`, causing that record to be skipped without discarding valid siblings.

## 17. Reminder preferences

```text
memorizationEnabled: boolean
revisionEnabled: boolean
memorizationTimeMinutes: integer     // 0..1439
revisionTimeMinutes: integer         // 0..1439
activeDays: integer[]                // unique sorted 1..7
quietStartMinutes: integer           // 0..1439
quietEndMinutes: integer             // 0..1439
```

Quiet hours are half-open `[start, end)`. Equal boundaries mean no quiet period.

## 18. Dates

Model constructors normalize persisted dates to UTC.

Calendar-sensitive logic converts to local time before extracting year, month, and day. This prevents timezone offset errors in revision windows and day comparisons.

## 19. Migration behavior

`HifzState.migrate` accepts schema versions:

- `1`
- `2`
- `3`

All accepted versions are normalized to current version `3`.

Missing or wrongly typed schema versions use the current version. Unsupported versions, including newer versions, throw `FormatException` rather than being downgraded or overwritten.

Migration rules:

- Unknown fields are ignored.
- Wrongly typed scalars use documented defaults.
- Invalid list entries are skipped.
- Malformed optional records do not discard valid siblings.
- Malformed plans retain valid tasks where possible.
- Invalid recording paths are rejected.
- Nested profile, goal, preferences, selections, and reminders are detached before persistence.

## 20. Repository guarantees

`HifzRepository` serializes load, save, and clear.

Save behavior:

- Rejects non-current schema versions before mutation.
- Writes the candidate state.
- Publishes only after a successful write.
- Restores the exact prior value after a failed mutation when possible.
- Fails closed if restoration is not possible.

Clear behavior:

- Removes only `alnoor_hifz_state_v1`.
- Does not remove unrelated AlNoor storage.
- Recording-file deletion is handled by the feature's clear-all flow.

## 21. Privacy classification

The Hifz document contains personal worship-practice data and must be treated as private.

It must not be uploaded, included in analytics, or transmitted to a recognition service without explicit user consent. V1 contains no such upload path.
