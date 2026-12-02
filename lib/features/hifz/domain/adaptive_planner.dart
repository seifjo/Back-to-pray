import 'dart:math' as math;

import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';

/// Stable, lowercase engine tokens. Task 4 localizes these; they are planner
/// metadata and must never be rendered raw to the user.
const String _restDayReason = 'rest day';
const String _weakVerseReason = 'weak verses prioritized';
const String _belowTargetReason = 'recent completion below target';
const String _onTrackReason = 'on track';
const String _reasonJoiner = '; ';

/// The completion window used to judge whether the user is keeping up.
const int _completionWindowDays = 28;

/// How recently a verse must have been practiced to count as near-term work.
const int _recentPracticeDays = 7;

/// Three or more weak verses are treated as pressure even with a good rate.
const int _weakVerseThreshold = 3;

/// Completion bands that decide today's new-memorization allocation.
const double _lowCompletionRate = 0.6;
const double _onTrackCompletionRate = 0.85;

/// Share of the daily budget each category may consume.
const double _dueRevisionShare = 0.45;
const double _revisionShare = 0.25;
const double _recentRevisionShare = 0.15;
const double _reducedNewShare = 0.8;
const double _listeningShare = 0.6;
const double _recitationTestShare = 0.2;

/// Orders two dates by local calendar day, not by UTC instant.
///
/// Stored dates (task dates, revision and mastery due dates) are normalized to
/// UTC by their constructors, so their own `year`/`month`/`day` fields are UTC
/// components. Converting first keeps the comparison on the user's calendar;
/// `.toLocal()` is identity for the caller-supplied planning day.
int _dayNumber(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(1970)).inDays;
}

/// The local calendar day of [value] in the user's zone.
DateTime _localDay(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

int _clampSeconds(int seconds) => seconds < 0 ? 0 : seconds;

bool _isMemorizedLevel(HifzMasteryLevel level) =>
    level == HifzMasteryLevel.memorized || level == HifzMasteryLevel.mastered;

/// Even mastered verses retain scheduled maintenance revision.
bool _isRevisableLevel(HifzMasteryLevel level) =>
    level != HifzMasteryLevel.notAssessed;

/// Estimates how many study days remain for [remainingAyahs].
///
/// Returns `null` while there is no completed-or-pending history to average,
/// because a single study-day sample is not evidence. Otherwise returns the
/// ceiling of the ayahs divided by the observed rate, with a minimum of one.
/// The value is an estimate and never a guaranteed completion date.
int? estimateRemainingStudyDays({
  required int remainingAyahs,
  required double recentAyahsPerStudyDay,
}) {
  if (!(recentAyahsPerStudyDay > 0)) return null;
  final days = (remainingAyahs / recentAyahsPerStudyDay).ceil();
  return days < 1 ? 1 : days;
}

/// The share of recent work that was actually finished.
///
/// Only tasks dated within the previous [_completionWindowDays] local calendar
/// days, including today, are considered, and only `completed` and `pending`
/// statuses count; skipped, rescheduled and future tasks are ignored. With no
/// such history the result is `1.0` — missing history is not evidence of
/// falling behind.
double recentCompletionRate(List<HifzDailyTask> history, DateTime now) {
  final today = _dayNumber(now);
  final firstDay = today - (_completionWindowDays - 1);
  var completed = 0;
  var pending = 0;
  for (final task in history) {
    final day = _dayNumber(task.date);
    if (day < firstDay || day > today) continue;
    switch (task.status) {
      case HifzTaskStatus.completed:
        completed++;
      case HifzTaskStatus.pending:
        pending++;
      case HifzTaskStatus.skipped:
      case HifzTaskStatus.rescheduled:
        break;
    }
  }
  final counted = completed + pending;
  if (counted == 0) return 1.0;
  return completed / counted;
}

/// The immutable outcome of one planning pass.
class PlannerResult {
  PlannerResult({
    required this.plan,
    required List<QuranRange> revisionRanges,
    required List<QuranRange> newRanges,
    required this.adjustmentReason,
  }) : revisionRanges = List<QuranRange>.unmodifiable(revisionRanges),
       newRanges = List<QuranRange>.unmodifiable(newRanges);

  final HifzPlan plan;
  final List<QuranRange> revisionRanges;
  final List<QuranRange> newRanges;
  final String adjustmentReason;
}

/// A priced contiguous portion of the plan.
class _Portion {
  _Portion(this.range, this.seconds);

  final QuranRange range;
  final int seconds;
}

/// One due piece of revision work before de-duplication.
class _DueWork {
  _DueWork({required this.refs, required this.dueDate, required this.weak});

  final List<QuranRef> refs;
  final DateTime? dueDate;
  final bool weak;
}

/// A near-term mastery entry that is not yet due for older revision.
class _RecentWork {
  _RecentWork({required this.practicedOn, required this.portion});

  final int practicedOn;
  final _Portion portion;
}

/// Builds a deterministic, pure daily plan from the user's Hifz state.
///
/// The planner never reads the clock, never uses randomness, and never touches
/// Flutter widgets. It preserves nothing itself: the caller persists the
/// resulting plan, so completed historical tasks and evaluations are untouched.
/// No completion date or mastery is promised; the plan only allocates today.
class AdaptivePlanner {
  const AdaptivePlanner._();

  static PlannerResult generate({
    required HifzProfile profile,
    required HifzGoal goal,
    required HifzPreferences preferences,
    required MemorizationSelections selections,
    required List<VerseMastery> mastery,
    required List<RevisionSchedule> revisions,
    required List<HifzDailyTask> history,
    required List<PlannableAyah> goalAyahs,
    List<PlannableAyah> revisionAyahs = const [],
    int? availableSeconds,
    required DateTime date,
    required String Function() idFactory,
    int highestPlanVersion = 0,
  }) {
    final day = _localDay(date);
    final today = _dayNumber(date);
    final budget = math.max(
      0,
      math.min(
        preferences.dailyMinutes * 60,
        availableSeconds ?? preferences.dailyMinutes * 60,
      ),
    );
    final planId = idFactory();

    if (!preferences.studyDays.contains(day.weekday)) {
      return _result(
        planId: planId,
        version: highestPlanVersion + 1,
        date: date,
        preferences: preferences,
        tasks: const [],
        revisionRanges: const [],
        newRanges: const [],
        reason: _restDayReason,
      );
    }

    final tasks = <HifzDailyTask>[];
    final revisionRanges = <QuranRange>[];
    final newRanges = <QuranRange>[];

    final rate = recentCompletionRate(history, date);
    final weakCount = mastery
        .where(
          (entry) =>
              entry.ref.isValid &&
              entry.level == HifzMasteryLevel.needsRevision,
        )
        .length;

    final goalByRef = <QuranRef, PlannableAyah>{
      for (final ayah in [...goalAyahs, ...revisionAyahs])
        if (ayah.ref.isValid) ayah.ref: ayah,
    };

    int priceOf(QuranRef ref) => _clampSeconds(
      goalByRef[ref]?.revisionSeconds ?? estimateRevisionSeconds(''),
    );

    int priceOfAll(List<QuranRef> refs) {
      var total = 0;
      for (final ref in refs) {
        total += priceOf(ref);
      }
      return total;
    }

    void addTask(HifzTaskType type, QuranRange range, int seconds) {
      tasks.add(
        HifzDailyTask(
          id: idFactory(),
          planId: planId,
          date: date,
          type: type,
          range: range,
          estimatedSeconds: seconds,
          status: HifzTaskStatus.pending,
        ),
      );
    }

    // --- Due and weak revision, strongest first -------------------------
    final dueWork = <_DueWork>[
      for (final range in selections.reviseFirst)
        if (range.isValid)
          _DueWork(refs: range.refs, dueDate: null, weak: true),
      for (final range in selections.memorized)
        if (range.isValid)
          _DueWork(
            refs: range.refs
                .where((ref) => !mastery.any((m) => m.ref == ref))
                .toList(),
            dueDate: null,
            weak: false,
          ),
      for (final schedule in revisions)
        if (schedule.range.isValid && _dayNumber(schedule.nextDueDate) <= today)
          _DueWork(
            refs: schedule.range.refs,
            dueDate: schedule.nextDueDate,
            weak: false,
          ),
      for (final entry in mastery)
        if (entry.ref.isValid &&
            _isRevisableLevel(entry.level) &&
            ((entry.nextRevisionDate != null &&
                    _dayNumber(entry.nextRevisionDate!) <= today) ||
                (entry.level == HifzMasteryLevel.needsRevision &&
                    entry.nextRevisionDate == null)))
          _DueWork(
            refs: [entry.ref],
            dueDate: entry.nextRevisionDate,
            weak: entry.level == HifzMasteryLevel.needsRevision,
          ),
    ];
    dueWork.removeWhere((work) => work.refs.isEmpty);
    dueWork.sort(_compareDueWork);

    final seenDueRefs = <QuranRef>{};
    final duePortions = <_Portion>[];
    for (final work in dueWork) {
      var run = <QuranRef>[];
      void flush() {
        if (run.isEmpty) return;
        final range = QuranRange(start: run.first, end: run.last);
        if (range.isValid) {
          duePortions.add(_Portion(range, priceOfAll(run)));
        }
        run = <QuranRef>[];
      }

      for (final ref in work.refs) {
        if (!ref.isValid || seenDueRefs.contains(ref)) {
          flush();
          continue;
        }
        seenDueRefs.add(ref);
        if (run.isNotEmpty && run.last.absoluteAyah + 1 != ref.absoluteAyah) {
          flush();
        }
        run.add(ref);
      }
      flush();
    }

    final hasRevisionPressure = duePortions.isNotEmpty || weakCount > 0;
    final revisionCap =
        (budget * (hasRevisionPressure ? _dueRevisionShare : _revisionShare))
            .floor();
    var revisionUsed = 0;

    for (final portion in duePortions) {
      // A long overdue range must still make progress within the budget.
      final accepted = <QuranRef>[];
      var seconds = 0;
      for (final ref in portion.range.refs) {
        final price = priceOf(ref);
        if (revisionUsed + seconds + price > revisionCap) break;
        accepted.add(ref);
        seconds += price;
      }
      if (accepted.isEmpty) continue;
      final range = QuranRange(start: accepted.first, end: accepted.last);
      revisionUsed += seconds;
      revisionRanges.add(range);
      addTask(HifzTaskType.olderRevision, range, seconds);
    }

    // --- Near-term mastery practice -------------------------------------
    final recentWork = <_RecentWork>[];
    for (final entry in mastery) {
      final lastPractice = entry.lastPracticeDate;
      if (lastPractice == null) continue;
      if (!entry.ref.isValid) continue;
      if (!_isRevisableLevel(entry.level)) continue;
      if (seenDueRefs.contains(entry.ref)) continue;
      final practicedOn = _dayNumber(lastPractice);
      final gap = today - practicedOn;
      if (gap < 0 || gap > _recentPracticeDays) continue;
      recentWork.add(
        _RecentWork(
          practicedOn: practicedOn,
          portion: _Portion(
            QuranRange(start: entry.ref, end: entry.ref),
            priceOf(entry.ref),
          ),
        ),
      );
    }
    recentWork.sort((left, right) {
      if (left.practicedOn != right.practicedOn) {
        return left.practicedOn.compareTo(right.practicedOn);
      }
      return left.portion.range.start.absoluteAyah.compareTo(
        right.portion.range.start.absoluteAyah,
      );
    });
    final recentPortions = [for (final work in recentWork) work.portion];

    final recentCap = math.min(
      (budget * _recentRevisionShare).floor(),
      revisionCap - revisionUsed,
    );
    var recentUsed = 0;
    if (recentCap > 0) {
      for (final portion in recentPortions) {
        if (recentUsed + portion.seconds > recentCap) continue;
        recentUsed += portion.seconds;
        revisionRanges.add(portion.range);
        addTask(HifzTaskType.recentRevision, portion.range, portion.seconds);
      }
    }
    revisionUsed += recentUsed;

    // --- New memorization ------------------------------------------------
    final remainingAfterRevision = budget - revisionUsed;
    final newPortions = <_Portion>[];
    final reasonTokens = <String>[];
    if (weakCount >= _weakVerseThreshold) reasonTokens.add(_weakVerseReason);
    if (rate < _onTrackCompletionRate) reasonTokens.add(_belowTargetReason);
    if (reasonTokens.isEmpty) reasonTokens.add(_onTrackReason);

    if (goal.type != HifzGoalType.maintain) {
      final allocatable = <PlannableAyah>[];
      final ordered = [...goalAyahs]
        ..sort(
          (left, right) =>
              left.ref.absoluteAyah.compareTo(right.ref.absoluteAyah),
        );
      final levels = <QuranRef, HifzMasteryLevel>{
        for (final entry in mastery)
          if (entry.ref.isValid) entry.ref: entry.level,
      };
      for (final ayah in ordered) {
        final ref = ayah.ref;
        if (!ref.isValid) continue;
        if (_isMemorizedLevel(levels[ref] ?? HifzMasteryLevel.notAssessed)) {
          continue;
        }
        if (levels[ref] == HifzMasteryLevel.needsRevision ||
            selections.reviseFirst.any((range) => range.contains(ref))) {
          continue;
        }
        if (selections.memorized.any((range) => range.contains(ref))) continue;
        allocatable.add(ayah);
      }

      final share =
          rate < _lowCompletionRate || weakCount >= _weakVerseThreshold
          ? remainingAfterRevision
          : rate < _onTrackCompletionRate
          ? (remainingAfterRevision * _reducedNewShare).floor()
          : remainingAfterRevision;

      var accepted = _greedyChunks(
        allocatable,
        preferences.portionMode,
        preferences.groupSize,
        share,
      );

      if (rate < _lowCompletionRate || weakCount >= _weakVerseThreshold) {
        // Cut the number of new ayahs first; halving seconds would not reduce a
        // workload that already fits the share.
        final ayahs = [for (final chunk in accepted) ...chunk];
        final keep = ayahs.length ~/ 2;
        accepted = _sliceChunks(
          ayahs.take(keep).toList(growable: false),
          preferences.portionMode,
          preferences.groupSize,
        );
      }

      var newUsed = 0;
      for (final chunk in accepted) {
        final range = QuranRange(start: chunk.first.ref, end: chunk.last.ref);
        if (!range.isValid) continue;
        var seconds = 0;
        for (final ayah in chunk) {
          seconds += _clampSeconds(ayah.newSeconds);
        }
        // The share already caps this walk; the budget guard keeps the daily
        // total hard-bounded no matter how the share was derived.
        if (newUsed + seconds > budget) continue;
        newUsed += seconds;
        newRanges.add(range);
        newPortions.add(_Portion(range, seconds));
        addTask(HifzTaskType.newMemorization, range, seconds);
      }
    }

    // --- Optional listening ---------------------------------------------
    var used = revisionUsed + _taskSeconds(tasks, HifzTaskType.newMemorization);
    if (preferences.separateSessions && newPortions.isNotEmpty) {
      final desired = math.max(
        1,
        (newPortions.first.seconds * _listeningShare).floor(),
      );
      final available = budget - used;
      final seconds = math.min(desired, available);
      if (seconds > 0) {
        addTask(HifzTaskType.listening, newPortions.first.range, seconds);
        used += seconds;
      }
    }

    // --- Optional recitation test ---------------------------------------
    final hasMemorizedScope =
        selections.memorized.isNotEmpty ||
        mastery.any((entry) => _isMemorizedLevel(entry.level));
    final recitationCap = (budget * _recitationTestShare).floor();
    if (hasMemorizedScope &&
        recitationCap > 0 &&
        (budget - used) >= recitationCap) {
      final range = _recitationRange(selections, mastery);
      if (range != null) {
        final seconds = math.min(budget - used, recitationCap);
        addTask(HifzTaskType.recitationTest, range, seconds);
        used += seconds;
      }
    }

    return _result(
      planId: planId,
      version: highestPlanVersion + 1,
      date: date,
      preferences: preferences,
      tasks: tasks,
      revisionRanges: revisionRanges,
      newRanges: newRanges,
      reason: reasonTokens.join(_reasonJoiner),
    );
  }

  static PlannerResult _result({
    required String planId,
    required int version,
    required DateTime date,
    required HifzPreferences preferences,
    required List<HifzDailyTask> tasks,
    required List<QuranRange> revisionRanges,
    required List<QuranRange> newRanges,
    required String reason,
  }) {
    return PlannerResult(
      plan: HifzPlan(
        id: planId,
        version: version,
        generatedAt: date,
        startDate: date,
        dailyMinutes: preferences.dailyMinutes,
        preferencesSnapshot: preferences.copyWith(),
        tasks: tasks,
        adjustmentReason: reason,
      ),
      revisionRanges: revisionRanges,
      newRanges: newRanges,
      adjustmentReason: reason,
    );
  }

  static int _taskSeconds(List<HifzDailyTask> tasks, HifzTaskType type) {
    var total = 0;
    for (final task in tasks) {
      if (task.type == type) total += task.estimatedSeconds;
    }
    return total;
  }

  static QuranRange? _recitationRange(
    MemorizationSelections selections,
    List<VerseMastery> mastery,
  ) {
    for (final range in selections.memorized) {
      if (range.isValid) return range;
    }
    for (final entry in mastery) {
      if (entry.ref.isValid && _isMemorizedLevel(entry.level)) {
        return QuranRange(start: entry.ref, end: entry.ref);
      }
    }
    return null;
  }

  static int _compareDueWork(_DueWork left, _DueWork right) {
    if (left.weak != right.weak) return left.weak ? -1 : 1;
    final leftDay = left.dueDate;
    final rightDay = right.dueDate;
    if (leftDay != null && rightDay != null) {
      final comparison = _dayNumber(leftDay).compareTo(_dayNumber(rightDay));
      if (comparison != 0) return comparison;
    } else if (leftDay != null) {
      return -1;
    } else if (rightDay != null) {
      return 1;
    }
    final first = left.refs.first.absoluteAyah.compareTo(
      right.refs.first.absoluteAyah,
    );
    if (first != 0) return first;
    return left.refs.length.compareTo(right.refs.length);
  }

  /// Splits [ayahs] into consecutive portion-mode groups.
  ///
  /// `ayah` mode yields one ayah per group. `group` and `custom` yield up to
  /// [groupSize] ayahs per group, never crossing a surah boundary and never
  /// bridging a gap in the canonical order: an excluded ayah (already
  /// memorized or mastered) starts a new group, so an emitted range never
  /// re-includes ayahs the group does not price. The last group of a run may be
  /// shorter.
  static List<List<PlannableAyah>> _sliceChunks(
    List<PlannableAyah> ayahs,
    HifzPortionMode mode,
    int groupSize,
  ) {
    final chunks = <List<PlannableAyah>>[];
    if (ayahs.isEmpty) return chunks;
    if (mode == HifzPortionMode.ayah) {
      for (final ayah in ayahs) {
        chunks.add([ayah]);
      }
      return chunks;
    }
    final limit = groupSize < 1 ? 1 : groupSize;
    var index = 0;
    while (index < ayahs.length) {
      final surah = ayahs[index].ref.surah;
      final chunk = <PlannableAyah>[];
      while (index < ayahs.length &&
          chunk.length < limit &&
          ayahs[index].ref.surah == surah &&
          (chunk.isEmpty ||
              ayahs[index].ref.absoluteAyah ==
                  chunk.last.ref.absoluteAyah + 1)) {
        chunk.add(ayahs[index]);
        index++;
      }
      chunks.add(chunk);
    }
    return chunks;
  }

  /// Accepts whole portions in canonical order until [secondsCap] is reached.
  ///
  /// The first portion that does not fit ends the walk; a shorter leading
  /// slice of it is accepted only when at least one ayah still fits.
  static List<List<PlannableAyah>> _greedyChunks(
    List<PlannableAyah> ayahs,
    HifzPortionMode mode,
    int groupSize,
    int secondsCap,
  ) {
    final accepted = <List<PlannableAyah>>[];
    if (secondsCap <= 0) return accepted;
    var used = 0;
    for (final chunk in _sliceChunks(ayahs, mode, groupSize)) {
      var chunkSeconds = 0;
      for (final ayah in chunk) {
        chunkSeconds += _clampSeconds(ayah.newSeconds);
      }
      if (used + chunkSeconds <= secondsCap) {
        accepted.add(chunk);
        used += chunkSeconds;
        continue;
      }
      final prefix = <PlannableAyah>[];
      var prefixSeconds = 0;
      for (final ayah in chunk) {
        final seconds = _clampSeconds(ayah.newSeconds);
        if (used + prefixSeconds + seconds > secondsCap) break;
        prefix.add(ayah);
        prefixSeconds += seconds;
      }
      if (prefix.isNotEmpty) {
        accepted.add(prefix);
        used += prefixSeconds;
      }
      break;
    }
    return accepted;
  }
}
