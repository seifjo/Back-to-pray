# Quran Memorization Assistant — Adaptive Planner

**Document date:** 2026-11-29  
**Primary source:** `lib/features/hifz/domain/adaptive_planner.dart`

## 1. Goal

The planner converts persisted Hifz state into a deterministic daily allocation of revision and new memorization work. It does not promise a completion date, assess mastery, or modify historical records.

## 2. Inputs

`AdaptivePlanner.generate` requires:

- `HifzProfile`
- `HifzGoal`
- `HifzPreferences`
- `MemorizationSelections`
- `List<VerseMastery>`
- `List<RevisionSchedule>`
- `List<HifzDailyTask>` history
- `List<PlannableAyah>` goal ayahs
- Optional revision ayahs
- Optional available seconds
- Planning date
- ID factory
- Highest existing plan version

The caller supplies time and IDs. The planner itself has no clock or randomness.

## 3. Outputs

`PlannerResult` contains:

- `HifzPlan`
- `revisionRanges`
- `newRanges`
- `adjustmentReason`

The plan includes:

- Stable plan ID.
- Monotonically increasing version.
- UTC-generated timestamp and start date.
- Daily-minute budget.
- Preference snapshot.
- Ordered daily tasks.
- Machine-readable adjustment reason tokens.

Reason tokens are planner metadata and must be localized before display.

## 4. Daily budget

The effective budget is `min(preferences.dailyMinutes * 60, availableSeconds)`, clamped to zero or above.

Persisted daily minutes normalize to `10..180`.

## 5. Rest days

If the planning date's weekday is not in `preferences.studyDays`, the planner returns an empty plan with reason `rest day`.

Study days normalize to unique sorted integers `1..7`.

## 6. Completion-rate signal

`recentCompletionRate` examines the previous 28 local calendar days, including today.

Counted statuses:

- `completed`
- `pending`

Ignored statuses:

- `skipped`
- `rescheduled`
- future tasks

With no counted history, the rate is `1.0`. Missing history is not treated as failure.

Thresholds:

- Below `0.60`: low completion.
- `0.60..0.85`: below target.
- At least `0.85`: on track.

## 7. Weak-verse signal

The planner counts valid mastery entries at `needsRevision`.

- Three or more weak verses create revision pressure.
- Three or more weak verses also reduce new memorization.
- Weak work is ordered ahead of non-weak due work.

## 8. Due revision

Due work is collected from:

1. Revise-first selections.
2. Memorized selections without mastery records.
3. Revision schedules due on or before today.
4. Mastery entries due on or before today.
5. `needsRevision` mastery entries without a next date.

Due work is sorted by:

1. Weak before non-weak.
2. Earlier due date.
3. Canonical absolute ayah.
4. Shorter reference list.

Duplicate references are removed in first-seen order. Non-contiguous references become separate ranges.

### Revision cap

- With due work or weak pressure: `45%` of the daily budget.
- Without pressure: `25%` of the daily budget.

A long overdue range is trimmed to the portion that fits the cap so progress is still possible.

## 9. Recent revision

Mastery entries practiced within the previous seven local days are eligible when they are not already due.

Recent revision is ordered by:

1. Oldest practice date.
2. Canonical absolute ayah.

The recent-revision cap is the smaller of:

- `15%` of the daily budget.
- Remaining revision cap after due work.

## 10. New memorization

New memorization excludes:

- `memorized` mastery.
- `mastered` mastery.
- `needsRevision` mastery.
- Revise-first selections.
- Existing memorized selections.

Goal ayahs are sorted by canonical absolute ayah.

### New-work share

After revision:

- Low completion or at least three weak verses: all remaining time is eligible, but the accepted ayah count is halved.
- Below target: `80%` of remaining time.
- On track: all remaining time.

The final task total is also guarded against exceeding the full daily budget.

## 11. Portion grouping

`HifzPortionMode.ayah` produces one ayah per task.

`group` and `custom` produce up to `groupSize` ayahs per task, with these constraints:

- Never cross a surah boundary.
- Never bridge a non-adjacent canonical ayah.
- Never re-include an excluded ayah.
- A final surah-tail group may be shorter than `groupSize`.

The greedy walk accepts whole portions until the cap. If a portion does not fit, a leading prefix is accepted only when at least one ayah fits.

## 12. Optional listening

When `separateSessions` is enabled and new memorization exists, a listening task may be added for the first new range.

Desired listening time is `60%` of that range's estimated seconds, capped by remaining daily budget.

## 13. Optional recitation test

A recitation-test task may be added when:

- A memorized selection or mastered scope exists.
- At least `20%` of the daily budget remains.

The test range is the first valid memorized selection, otherwise the first mastered ayah.

## 14. Local calendar handling

Stored model dates are normalized to UTC. The planner converts to local time before extracting year, month, and day.

This prevents UTC+ users from receiving tomorrow's revision or a 27-day window due to UTC field extraction.

## 15. Plan versioning

The planner sets:

```text
version = highestPlanVersion + 1
```

The provider is responsible for carrying forward at most three unfinished tasks when a new plan is approved, preserving completed history, and preventing duplicate transitions.

## 16. Determinism guarantees

For identical inputs, including date, ID sequence, mastery, revisions, history, and canonical ayah prices, the planner produces identical:

- Task order.
- Ranges.
- Estimated seconds.
- Adjustment reason.
- Plan structure.

The planner does not read SharedPreferences, plugins, Flutter widgets, the system clock, or random sources.

## 17. Testing

Planner tests cover:

- Rest days.
- Future and past preferred dates where applicable to reminder planning.
- Due and weak revision priority.
- Recent revision caps.
- Low/on-track completion allocation.
- Ayah and group modes.
- Adjacency-safe grouping.
- Surah-tail short groups.
- Local-calendar behavior.
- Deterministic output.
- Plan version increment.
- Invalid reference skipping.
- Budget bounds.

Final executed results are recorded in `TEST_PLAN.md` and `IMPLEMENTATION_REPORT.md`.
