import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/hifz_quran_source.dart';
import '../data/hifz_recording_files.dart';
import '../data/hifz_repository.dart';
import '../domain/mastery_service.dart';
import '../domain/adaptive_planner.dart';
import '../domain/plannable_ayah.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_plan.dart';
import '../models/hifz_profile.dart';
import '../models/hifz_practice.dart';
import '../models/hifz_recitation.dart';
import '../models/hifz_reminders.dart';
import '../models/hifz_revision.dart';
import '../models/hifz_state.dart';
import '../services/hifz_reminder_scheduler.dart';

/// Number of local calendar days one generated plan covers.
const int _plannedDayCount = 7;

/// Upper bound on overdue revision tasks carried into a regenerated plan.
const int _maxCarriedRevisionTasks = 3;

/// Separator used to join distinct adjustment reasons.
const String _reasonJoiner = '; ';

/// The local calendar day of [value] in the user's zone.
DateTime _localDay(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Orders two instants by local calendar day, never by UTC fields.
int _compareLocalDays(DateTime left, DateTime right) {
  final leftDay = _localDay(left);
  final rightDay = _localDay(right);
  if (leftDay.year != rightDay.year) {
    return leftDay.year.compareTo(rightDay.year);
  }
  if (leftDay.month != rightDay.month) {
    return leftDay.month.compareTo(rightDay.month);
  }
  return leftDay.day.compareTo(rightDay.day);
}

/// A candidate aggregate paired with the value a mutation returns.
class _Mutation<T> {
  const _Mutation(this.state, this.value);

  final HifzState state;
  final T value;
}

/// One combined plan together with the per-day planner results behind it.
class _GeneratedPlan {
  const _GeneratedPlan({required this.plan, required this.days});

  final HifzPlan plan;
  final List<PlannerResult> days;
}

/// Owns the persisted Hifz aggregate and serializes every mutation.
///
/// The initial load is exposed through [ready]. Mutations await that load and
/// then run one at a time, computing each candidate from the current state at
/// execution time so rapid UI actions cannot overwrite each other.
class HifzProvider extends ChangeNotifier {
  HifzProvider({
    HifzRepository? repository,
    HifzQuranSource? quranSource,
    HifzRecordingFiles? recordingFiles,
    HifzReminderScheduler? reminderScheduler,
    Future<void> Function()? cancelReminders,
  }) : _repository = repository ?? HifzRepository(),
       _quranSource = quranSource ?? HifzQuranSource(),
       _recordingFiles = recordingFiles ?? HifzRecordingFiles(),
       _reminderScheduler =
           reminderScheduler ??
           HifzReminderScheduler(
             gateway: NotificationServiceHifzReminderGateway(),
           ),
       _cancelReminders = cancelReminders {
    _loadFuture = _load();
  }

  final HifzRepository _repository;
  final HifzQuranSource _quranSource;
  final HifzRecordingFiles _recordingFiles;
  final HifzReminderScheduler _reminderScheduler;
  final Future<void> Function()? _cancelReminders;
  late final Future<void> _loadFuture;

  HifzState _state = HifzState();
  bool _isLoading = true;
  String? _error;
  bool _storageUnavailable = false;
  HifzReminderSyncResult? _reminderStatus;
  Future<void> _mutationQueue = Future<void>.value();
  Future<void> _reminderQueue = Future<void>.value();
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Completes after the initial repository load settles.
  Future<void> get ready => _loadFuture;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// True when the initial load failed. Every mutation is blocked so default
  /// state is never written over storage that could not be read.
  bool get storageUnavailable => _storageUnavailable;

  HifzState get state => _state;

  HifzReminderSyncResult? get reminderStatus => _reminderStatus;

  bool get needsOnboarding {
    final profile = _state.profile;
    return profile == null || !profile.onboardingCompleted;
  }

  /// The most recently generated plan, or null before the first approval.
  ///
  /// Plans are ordered by [HifzPlan.generatedAt] first and by version second,
  /// so a regeneration always supersedes the plan it replaced.
  HifzPlan? get currentPlan {
    HifzPlan? current;
    for (final plan in _state.plans) {
      if (current == null) {
        current = plan;
        continue;
      }
      final byGeneration = plan.generatedAt.compareTo(current.generatedAt);
      if (byGeneration > 0 ||
          (byGeneration == 0 && plan.version >= current.version)) {
        current = plan;
      }
    }
    return current;
  }

  /// Current planned tasks plus today's completed history, without duplicates.
  ///
  /// Skipped and rescheduled tasks are excluded; no other day is included.
  List<HifzDailyTask> get todayTasks {
    final plan = currentPlan;
    if (plan == null) return const <HifzDailyTask>[];
    final today = _localDay(DateTime.now());
    return List<HifzDailyTask>.unmodifiable(<HifzDailyTask>[
      for (final task in <String, HifzDailyTask>{
        for (final task in _state.tasks)
          if (task.status == HifzTaskStatus.completed) task.id: task,
        for (final task in plan.tasks) task.id: task,
      }.values)
        if (task.status != HifzTaskStatus.skipped &&
            task.status != HifzTaskStatus.rescheduled &&
            _compareLocalDays(task.date, today) == 0)
          task,
    ]);
  }

  /// Pending history still requiring work; later completed revision may cover it.
  List<HifzDailyTask> get overdueTasks =>
      List.unmodifiable(_outstandingOverdue(_state, DateTime.now()));

  bool _isRevision(HifzDailyTask task) =>
      task.type == HifzTaskType.olderRevision ||
      task.type == HifzTaskType.recentRevision;

  bool _wasRevised(HifzState state, HifzDailyTask overdue, QuranRef ref) =>
      state.tasks.any(
        (done) =>
            done.status == HifzTaskStatus.completed &&
            _isRevision(done) &&
            _compareLocalDays(done.date, overdue.date) >= 0 &&
            done.range.contains(ref),
      );

  Iterable<HifzDailyTask> _outstandingOverdue(
    HifzState state,
    DateTime today,
  ) => state.tasks.where(
    (task) =>
        task.status == HifzTaskStatus.pending &&
        _compareLocalDays(task.date, today) < 0 &&
        (!_isRevision(task) ||
            task.range.refs.any((ref) => !_wasRevised(state, task, ref))),
  );

  Future<void> _load() async {
    try {
      _state = await _repository.load();
      _error = null;
    } on HifzStorageException catch (error) {
      _error = error.message;
      _storageUnavailable = true;
    } catch (error) {
      _error = error.toString();
      _storageUnavailable = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _mutate(HifzState Function(HifzState current) update) {
    return _mutateWithAction(update);
  }

  /// Runs [build] inside the serialized queue, saves, then publishes.
  ///
  /// The builder may load canonical Quran text, so it is asynchronous; it runs
  /// against the state that is current at execution time. Errors it throws are
  /// forwarded unchanged, while storage failures are reported as
  /// [HifzStorageException] and leave the prior state untouched.
  Future<void> _mutateWithAction(
    FutureOr<HifzState> Function(HifzState current) build,
  ) {
    return _mutateWith<Object?>(
      (current) async => _Mutation<Object?>(await build(current), null),
    );
  }

  Future<T> _mutateWith<T>(
    Future<_Mutation<T>> Function(HifzState current) build,
  ) {
    final completer = Completer<T>();
    _mutationQueue = _mutationQueue.then((_) async {
      await ready;
      if (_storageUnavailable) {
        completer.completeError(
          HifzStorageException(
            _error ?? 'Hifz storage is unavailable after a failed load.',
          ),
        );
        return;
      }
      final _Mutation<T> mutation;
      try {
        mutation = await build(_state);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
        return;
      }
      try {
        await _repository.save(mutation.state);
        _state = mutation.state;
        _error = null;
        notifyListeners();
        completer.complete(mutation.value);
      } on HifzStorageException catch (error) {
        _error = error.message;
        notifyListeners();
        completer.completeError(error);
      } catch (error) {
        final storageError = HifzStorageException(
          'Unable to save Hifz state.',
          cause: error,
        );
        _error = storageError.message;
        notifyListeners();
        completer.completeError(storageError);
      }
    });
    return completer.future;
  }

  /// Persists partial onboarding answers.
  ///
  /// A first-run draft (no current profile, or a profile that is not yet
  /// completed) stays incomplete. Editing a profile that is already completed
  /// keeps its completion flag so closing the editor mid-way does not regress
  /// the user to onboarding. Only [completeOnboarding] may flip an incomplete
  /// profile to completed.
  Future<void> saveOnboardingDraft({
    required HifzProfile profile,
    HifzGoal? goal,
    HifzPreferences? preferences,
    MemorizationSelections? selections,
  }) {
    return _mutate(
      (current) => current.copyWith(
        profile: profile.copyWith(
          onboardingCompleted: current.profile?.onboardingCompleted ?? false,
        ),
        goal: goal ?? current.goal,
        preferences: preferences ?? current.preferences,
        selections: selections ?? current.selections,
      ),
    );
  }

  /// Saves the approved onboarding answers and marks the profile complete.
  ///
  /// The completion flag exists only in the candidate persisted by a
  /// successful save; a failed write leaves in-memory state untouched.
  Future<void> completeOnboarding({
    required HifzProfile profile,
    required HifzGoal goal,
    required HifzPreferences preferences,
    required MemorizationSelections selections,
  }) {
    return _mutate(
      (current) => current.copyWith(
        profile: profile.copyWith(onboardingCompleted: true),
        goal: goal,
        preferences: preferences,
        selections: selections,
      ),
    );
  }

  /// Replaces the profile while preserving the onboarding completion flag.
  ///
  /// Completion is owned by the current aggregate: only [completeOnboarding]
  /// may flip an incomplete profile to completed, and an already completed
  /// profile can never be reset here.
  Future<void> updateProfile(HifzProfile profile) {
    return _mutate(
      (current) => current.copyWith(
        profile: profile.copyWith(
          onboardingCompleted: current.profile?.onboardingCompleted ?? false,
        ),
      ),
    );
  }

  Future<void> updateGoal(HifzGoal goal) {
    return _mutate((current) => current.copyWith(goal: goal));
  }

  Future<void> updatePreferences(HifzPreferences preferences) {
    return _mutate((current) => current.copyWith(preferences: preferences));
  }

  Future<void> updateReminders(HifzReminderPreferences preferences) {
    final completer = Completer<void>();
    _reminderQueue = _reminderQueue.then((_) async {
      try {
        await _mutate((current) => current.copyWith(reminders: preferences));
        try {
          _reminderStatus = await _reminderScheduler.sync(preferences);
        } catch (error) {
          _reminderStatus = HifzReminderSyncResult(
            permissionGranted: false,
            scheduledCount: 0,
            usedInexactAlarms: false,
            error: error.toString(),
          );
        }
        notifyListeners();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> updateSelections(MemorizationSelections selections) {
    return _mutate((current) => current.copyWith(selections: selections));
  }

  /// Calculates the next seven days from draft onboarding answers.
  ///
  /// Nothing is persisted and [onboardingCompleted] is never touched. The
  /// returned results are ordered by date, one per day; rest days simply carry
  /// no tasks. A draft profile is accepted as-is, so an incomplete draft never
  /// throws.
  Future<List<PlannerResult>> previewInitialPlan({
    required HifzProfile profile,
    required HifzGoal goal,
    required HifzPreferences preferences,
    required MemorizationSelections selections,
    DateTime? now,
  }) async {
    await ready;
    final generated = await _buildPlan(
      profile: profile,
      goal: goal,
      preferences: preferences,
      selections: selections,
      mastery: _state.mastery,
      revisions: _state.revisionSchedules,
      history: _state.tasks,
      version: _highestPlanVersion(_state) + 1,
      start: now ?? DateTime.now(),
    );
    return List<PlannerResult>.unmodifiable(generated.days);
  }

  /// Approves the onboarding drafts and persists the first seven-day plan.
  ///
  /// The completed profile, goal, preferences, selections, plan, and its tasks
  /// are written in one save; a failed write leaves the prior aggregate and its
  /// onboarding flag unchanged.
  Future<HifzPlan> approveOnboarding({
    required HifzProfile profile,
    required HifzGoal goal,
    required HifzPreferences preferences,
    required MemorizationSelections selections,
    DateTime? now,
  }) {
    final start = now ?? DateTime.now();
    return _mutateWith<HifzPlan>((current) async {
      final approvedProfile = profile.copyWith(onboardingCompleted: true);
      final history = _reschedulePending(current, start);
      final generated = await _buildPlan(
        profile: approvedProfile,
        goal: goal,
        preferences: preferences,
        selections: selections,
        mastery: current.mastery,
        revisions: current.revisionSchedules,
        history: history.tasks,
        version: _highestPlanVersion(current) + 1,
        start: start,
      );
      return _Mutation<HifzPlan>(
        history.copyWith(
          profile: approvedProfile,
          goal: goal,
          preferences: preferences,
          selections: selections,
          plans: <HifzPlan>[...history.plans, generated.plan],
          tasks: <HifzDailyTask>[...history.tasks, ...generated.plan.tasks],
        ),
        generated.plan,
      );
    });
  }

  /// Appends the next seven-day plan to an already approved aggregate.
  ///
  /// Throws [StateError] when there is no completed profile or no goal, because
  /// a plan cannot be attached to an unfinished onboarding.
  Future<HifzPlan?> generateInitialPlan({DateTime? now}) {
    final start = now ?? DateTime.now();
    return _mutateWith<HifzPlan?>((current) async {
      final profile = current.profile;
      final goal = current.goal;
      if (profile == null || !profile.onboardingCompleted || goal == null) {
        throw StateError(
          'Hifz planning requires a completed onboarding profile and a goal.',
        );
      }
      final generated = await _buildPlan(
        profile: profile,
        goal: goal,
        preferences: current.preferences,
        selections: current.selections,
        mastery: current.mastery,
        revisions: current.revisionSchedules,
        history: current.tasks,
        version: _highestPlanVersion(current) + 1,
        start: start,
      );
      return _Mutation<HifzPlan?>(
        current.copyWith(
          plans: <HifzPlan>[...current.plans, generated.plan],
          tasks: <HifzDailyTask>[...current.tasks, ...generated.plan.tasks],
        ),
        generated.plan,
      );
    });
  }

  /// Recalculates the next seven days without losing any past history.
  ///
  /// Every still-pending task dated today or later becomes `rescheduled` in
  /// place, completed and overdue tasks are untouched, and at most three of the
  /// most recent overdue revision tasks are carried into the new plan as fresh
  /// pending older-revision work. Missed days stay visible in history instead of
  /// becoming an unlimited backlog. The caller's [reason] and the planner's own
  /// adjustment tokens are recorded on the new plan.
  Future<HifzPlan> regenerateFuturePlan({
    required String reason,
    DateTime? now,
  }) {
    final start = now ?? DateTime.now();
    final startDay = _localDay(start);
    return _mutateWith<HifzPlan>((current) async {
      if (current.profile?.onboardingCompleted != true ||
          current.goal == null) {
        throw StateError('Complete Hifz setup before regenerating a plan.');
      }
      final rescheduled = _reschedulePending(current, startDay);
      final rescheduledTasks = rescheduled.tasks;
      final overdue = _outstandingOverdue(
        rescheduled,
        startDay,
      ).where(_isRevision).toList()..sort((a, b) => b.date.compareTo(a.date));
      final generated = await _buildPlan(
        profile: rescheduled.profile ?? const HifzProfile(),
        goal: rescheduled.goal ?? const HifzGoal(id: ''),
        preferences: rescheduled.preferences,
        selections: rescheduled.selections,
        mastery: rescheduled.mastery,
        revisions: [
          ...rescheduled.revisionSchedules,
          for (final task in overdue.take(_maxCarriedRevisionTasks))
            for (final ref in task.range.refs)
              if (!_wasRevised(rescheduled, task, ref))
                RevisionSchedule(
                  id: 'carry-${task.id}-${ref.absoluteAyah}',
                  range: QuranRange(start: ref, end: ref),
                  intervalDays: 0,
                  nextDueDate: startDay,
                ),
        ],
        history: rescheduledTasks,
        version: _highestPlanVersion(rescheduled) + 1,
        start: start,
        reason: reason,
      );
      final plan = generated.plan;
      return _Mutation<HifzPlan>(
        rescheduled.copyWith(
          plans: <HifzPlan>[...rescheduled.plans, plan],
          tasks: <HifzDailyTask>[...rescheduledTasks, ...plan.tasks],
        ),
        plan,
      );
    });
  }

  /// Marks a pending task complete after a successful save.
  ///
  /// Throws [StateError] when [taskId] is unknown. [evaluation] is accepted for
  /// API stability and ignored here; evaluation records belong to the session
  /// workflow, not to Part 2 plan state.
  Future<void> completeTask(String taskId, {HifzEvaluation? evaluation}) {
    return _mutateWithAction((current) {
      final index = current.tasks.indexWhere((task) => task.id == taskId);
      if (index < 0) {
        throw StateError('Unknown Hifz task: $taskId');
      }
      final task = current.tasks[index];
      if (task.status == HifzTaskStatus.completed) return current;
      if (task.status != HifzTaskStatus.pending) {
        throw StateError('Only pending Hifz tasks can be completed.');
      }
      final completed = task.copyWith(
        status: HifzTaskStatus.completed,
        completedAt: DateTime.now(),
      );
      return _withTaskReplaced(current, completed);
    });
  }

  /// Marks a task skipped with [reason]; the task record is never deleted.
  ///
  /// Throws [ArgumentError] for a blank reason and [StateError] for an unknown
  /// task id, so a skip is never recorded without an explanation.
  Future<void> skipTask(String taskId, String reason) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'A skip reason is required.');
    }
    return _mutateWithAction((current) {
      final index = current.tasks.indexWhere((task) => task.id == taskId);
      if (index < 0) {
        throw StateError('Unknown Hifz task: $taskId');
      }
      if (current.tasks[index].status != HifzTaskStatus.pending) {
        throw StateError('Only pending Hifz tasks can be skipped.');
      }
      final skipped = current.tasks[index].copyWith(
        status: HifzTaskStatus.skipped,
        adjustmentReason: trimmedReason,
      );
      return _withTaskReplaced(current, skipped);
    });
  }

  Future<RecitationRecording> addRecording(RecitationRecording recording) {
    return _mutateWith<RecitationRecording>((current) async {
      final range = QuranRange(
        start: QuranRef(surah: recording.surah, ayah: recording.startAyah),
        end: QuranRef(surah: recording.surah, ayah: recording.endAyah),
      );
      if (recording.id.trim().isEmpty || !range.isValid) {
        throw ArgumentError('Recording metadata has an invalid ID or range.');
      }
      if (current.recordings.any((item) => item.id == recording.id)) {
        throw StateError('Recording already exists: ${recording.id}');
      }
      return _Mutation<RecitationRecording>(
        current.copyWith(
          recordings: <RecitationRecording>[...current.recordings, recording],
        ),
        recording,
      );
    });
  }

  Future<void> deleteRecording(String recordingId) {
    return _mutate(
      (current) => current.copyWith(
        recordings: current.recordings
            .where((item) => item.id != recordingId)
            .toList(),
        recognitionResults: current.recognitionResults
            .where((item) => item.recordingId != recordingId)
            .toList(),
        evaluations: current.evaluations
            .where((item) => item.recordingId != recordingId)
            .toList(),
      ),
    );
  }

  Future<void> submitEvaluation({
    required QuranRange range,
    String? recordingId,
    required HifzEvaluation evaluation,
    String notes = '',
  }) {
    return _mutate(
      (current) => _withEvaluation(
        current,
        range: range,
        recordingId: recordingId,
        evaluation: evaluation,
        notes: notes,
      ),
    );
  }

  HifzState _withEvaluation(
    HifzState current, {
    required QuranRange range,
    String? recordingId,
    required HifzEvaluation evaluation,
    String notes = '',
  }) {
    if (!range.isValid) throw ArgumentError('Evaluation range is invalid.');
    final now = DateTime.now();
    final record = MemorizationEvaluation(
      id: const Uuid().v4(),
      recordingId: recordingId,
      range: range,
      userEvaluation: evaluation,
      notes: notes,
      createdAt: now,
    );
    final mastery = <QuranRef, VerseMastery>{
      for (final entry in current.mastery) entry.ref: entry,
    };
    final schedules = <String, RevisionSchedule>{
      for (final schedule in current.revisionSchedules) schedule.id: schedule,
    };
    for (final ref in range.refs) {
      final previous = mastery[ref] ?? VerseMastery(ref: ref);
      RevisionSchedule? previousSchedule;
      for (final schedule in current.revisionSchedules) {
        if (schedule.range.contains(ref)) {
          previousSchedule = schedule;
          break;
        }
      }
      final update = MasteryService.applyEvaluation(
        previous: previous,
        evaluation: evaluation,
        now: now,
        previousSchedule: previousSchedule,
        notes: notes,
      );
      mastery[ref] = update.mastery;
      schedules[update.schedule.id] = update.schedule;
    }
    return current.copyWith(
      evaluations: <MemorizationEvaluation>[...current.evaluations, record],
      mastery: mastery.values.toList(),
      revisionSchedules: schedules.values.toList(),
    );
  }

  Future<void> completeRevision({
    required QuranRange range,
    required int completed,
    required int total,
    HifzEvaluation? evaluation,
  }) {
    if (!range.isValid || completed < 0 || total < 0 || completed > total) {
      throw ArgumentError('Revision completion counts are invalid.');
    }
    return _mutate((current) {
      var updated = current.copyWith(
        revisionSessions: <RevisionSession>[
          ...current.revisionSessions,
          RevisionSession(
            id: const Uuid().v4(),
            date: DateTime.now(),
            range: range,
            completed: completed,
            total: total,
          ),
        ],
      );
      if (evaluation != null && evaluation != HifzEvaluation.notTested) {
        updated = _withEvaluation(
          updated,
          range: range,
          evaluation: evaluation,
        );
      }
      return updated;
    });
  }

  Future<void> recordPracticeSession({
    required DateTime startedAt,
    required DateTime endedAt,
    required int activeSeconds,
    String? taskId,
  }) {
    if (activeSeconds < 0 || endedAt.isBefore(startedAt)) {
      throw ArgumentError('Practice session time is invalid.');
    }
    return _mutate(
      (current) => current.copyWith(
        practiceSessions: <HifzPracticeSession>[
          ...current.practiceSessions,
          HifzPracticeSession(
            id: const Uuid().v4(),
            startedAt: startedAt,
            endedAt: endedAt,
            activeSeconds: activeSeconds,
            taskId: taskId,
          ),
        ],
      ),
    );
  }

  Future<void> clearAllHifzData() {
    final completer = Completer<void>();
    _reminderQueue = _reminderQueue.then((_) async {
      try {
        await _clearAllHifzDataInternal();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _clearAllHifzDataInternal() {
    final completer = Completer<void>();
    _mutationQueue = _mutationQueue.then((_) async {
      try {
        await ready;
        if (_storageUnavailable) {
          throw HifzStorageException(_error ?? 'Hifz storage is unavailable.');
        }
        await _cancelReminders?.call();
        await _recordingFiles.deleteAll();
        await _repository.clear();
        _state = HifzState();
        _error = null;
        _reminderStatus = null;
        notifyListeners();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  /// Returns [current] with [replacement] written to both task stores.
  ///
  /// The flat task list always receives the replacement; the embedded copy is
  /// updated only when its own plan actually holds that task.
  HifzState _withTaskReplaced(HifzState current, HifzDailyTask replacement) {
    final tasks = <HifzDailyTask>[
      for (final task in current.tasks)
        if (task.id == replacement.id) replacement else task,
    ];
    final plans = <HifzPlan>[
      for (final plan in current.plans)
        if (plan.id == replacement.planId &&
            plan.tasks.any((task) => task.id == replacement.id))
          plan.copyWith(
            tasks: <HifzDailyTask>[
              for (final task in plan.tasks)
                if (task.id == replacement.id) replacement else task,
            ],
          )
        else
          plan,
    ];
    return current.copyWith(tasks: tasks, plans: plans);
  }

  HifzState _reschedulePending(HifzState current, DateTime start) {
    var updated = current;
    for (final task in current.tasks) {
      if (task.status == HifzTaskStatus.pending &&
          _compareLocalDays(task.date, start) >= 0) {
        updated = _withTaskReplaced(
          updated,
          task.copyWith(status: HifzTaskStatus.rescheduled),
        );
      }
    }
    return updated;
  }

  /// The highest plan version proven by stored plans or task history.
  ///
  /// Existing task history proves at least one earlier version even when the
  /// plan record itself is missing, so a first plan with no history is version
  /// one and a regeneration always outranks what came before.
  int _highestPlanVersion(HifzState state) {
    var highest = 0;
    for (final plan in state.plans) {
      if (plan.version > highest) highest = plan.version;
    }
    if (state.tasks.isNotEmpty && highest < 1) highest = 1;
    return highest;
  }

  /// Loads the canonical ayahs of every valid goal range, de-duplicated.
  ///
  /// [HifzQuranSource.load] is called once per target range and the results are
  /// merged by reference in canonical order. Text always comes from the source;
  /// nothing is generated here.
  Future<List<PlannableAyah>> _loadGoalAyahs(HifzGoal goal) async {
    final byRef = <QuranRef, PlannableAyah>{};
    final ranges = goal.type == HifzGoalType.completeQuran
        ? [
            const QuranRange(
              start: QuranRef(surah: 1, ayah: 1),
              end: QuranRef(surah: 114, ayah: 6),
            ),
          ]
        : goal.targetRanges;
    for (final range in ranges) {
      if (!range.isValid) continue;
      for (final ayah in await _quranSource.load(range)) {
        byRef[ayah.ref] = ayah;
      }
    }
    final ordered = byRef.values.toList(growable: false)
      ..sort(
        (left, right) =>
            left.ref.absoluteAyah.compareTo(right.ref.absoluteAyah),
      );
    return ordered;
  }

  /// Builds one versioned plan covering the next seven local days.
  ///
  /// Each day is planned from the real mastery, revisions, and history plus an
  /// in-memory simulation of the days already planned: previously planned ayahs
  /// are treated as memorized and get a synthetic `practiced` mastery entry so
  /// later days schedule recent revision instead of re-offering the same ayahs.
  /// Synthetic entries are never persisted and never replace real mastery for
  /// references that were not planned.
  Future<_GeneratedPlan> _buildPlan({
    required HifzProfile profile,
    required HifzGoal goal,
    required HifzPreferences preferences,
    required MemorizationSelections selections,
    required List<VerseMastery> mastery,
    required List<RevisionSchedule> revisions,
    required List<HifzDailyTask> history,
    required int version,
    required DateTime start,
    String? reason,
  }) async {
    final planId = const Uuid().v4();
    final goalAyahs = await _loadGoalAyahs(goal);
    final revisionText = await _quranSource.loadRanges([
      ...selections.memorized,
      ...selections.reviseFirst,
      for (final entry in mastery)
        if (entry.ref.isValid) QuranRange(start: entry.ref, end: entry.ref),
      for (final schedule in revisions) schedule.range,
    ]);
    final revisionAyahs = [
      for (final entry in revisionText.entries)
        PlannableAyah(
          ref: entry.key,
          canonicalText: entry.value,
          newSeconds: estimateNewMemorizationSeconds(entry.value),
          revisionSeconds: estimateRevisionSeconds(entry.value),
        ),
    ];
    // Completed practice advances allocation without claiming assessed mastery.
    final memorized = <QuranRange>[
      ...selections.memorized,
      for (final task in history)
        if (task.type == HifzTaskType.newMemorization &&
            task.status == HifzTaskStatus.completed)
          task.range,
    ];
    final syntheticMastery = <QuranRef, VerseMastery>{};
    for (final task in history) {
      if (task.type != HifzTaskType.newMemorization ||
          task.status != HifzTaskStatus.completed) {
        continue;
      }
      for (final ref in task.range.refs) {
        if (mastery.any((entry) => entry.ref == ref)) continue;
        final practiced = task.completedAt ?? task.date;
        final previous = syntheticMastery[ref]?.lastPracticeDate;
        if (previous == null || practiced.isAfter(previous)) {
          syntheticMastery[ref] = VerseMastery(
            ref: ref,
            level: HifzMasteryLevel.practiced,
            lastPracticeDate: practiced,
          );
        }
      }
    }
    final days = <PlannerResult>[];
    final tasks = <HifzDailyTask>[];
    final startDay = _localDay(start);

    for (var offset = 0; offset < _plannedDayCount; offset++) {
      final date = DateTime(
        startDay.year,
        startDay.month,
        startDay.day + offset,
      );
      final result = AdaptivePlanner.generate(
        profile: profile,
        goal: goal,
        preferences: preferences,
        selections: MemorizationSelections(
          memorized: memorized,
          reviseFirst: [
            for (final range in selections.reviseFirst)
              for (final ref in range.refs)
                if (!syntheticMastery.containsKey(ref))
                  QuranRange(start: ref, end: ref),
          ],
        ),
        mastery: <VerseMastery>[
          for (final entry in mastery)
            if (!syntheticMastery.containsKey(entry.ref)) entry,
          ...syntheticMastery.values,
        ],
        revisions: [
          for (final schedule in revisions)
            for (final ref in schedule.range.refs)
              if (!syntheticMastery.containsKey(ref))
                schedule.copyWith(
                  range: QuranRange(start: ref, end: ref),
                ),
        ],
        history: history,
        goalAyahs: goalAyahs,
        revisionAyahs: revisionAyahs,
        availableSeconds:
            preferences.dailyMinutes * 60 -
            history
                .where(
                  (task) =>
                      task.status == HifzTaskStatus.completed &&
                      _compareLocalDays(task.date, date) == 0,
                )
                .fold<int>(0, (sum, task) => sum + task.estimatedSeconds),
        date: date,
        idFactory: () => const Uuid().v4(),
        highestPlanVersion: version - 1,
      );
      days.add(result);
      tasks.addAll(
        result.plan.tasks.map((task) => task.copyWith(planId: planId)),
      );
      for (final range in result.newRanges) {
        if (range.isValid) memorized.add(range);
      }
      for (final range in <QuranRange>[
        ...result.newRanges,
        ...result.revisionRanges,
      ]) {
        if (!range.isValid) continue;
        for (final ref in range.refs) {
          syntheticMastery[ref] = VerseMastery(
            ref: ref,
            level: HifzMasteryLevel.practiced,
            lastPracticeDate: date,
          );
        }
      }
    }

    final reasons = <String>[];
    void addReasons(String? value) {
      if (value == null) return;
      for (final token in value.split(';')) {
        final trimmed = token.trim();
        if (trimmed.isEmpty || reasons.contains(trimmed)) continue;
        reasons.add(trimmed);
      }
    }

    addReasons(reason);
    for (final day in days) {
      addReasons(day.adjustmentReason);
    }

    return _GeneratedPlan(
      plan: HifzPlan(
        id: planId,
        version: version,
        generatedAt: start,
        startDate: start,
        dailyMinutes: preferences.dailyMinutes,
        preferencesSnapshot: preferences.copyWith(),
        tasks: tasks,
        adjustmentReason: reasons.isEmpty ? null : reasons.join(_reasonJoiner),
      ),
      days: days,
    );
  }
}
