import 'dart:convert';

import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daily task roundtrip preserves canonical range and status', () {
    final task = HifzDailyTask(
      id: 'task-1',
      planId: 'plan-1',
      date: DateTime(2026, 11, 29),
      type: HifzTaskType.newMemorization,
      range: QuranRange.surah(112),
      estimatedSeconds: 240,
      status: HifzTaskStatus.pending,
      adjustmentReason: 'Initial plan',
    );
    expect(HifzDailyTask.fromJson(task.toJson()), task);
  });

  test('mastery counters never become negative', () {
    final mastery = VerseMastery(
      ref: const QuranRef(surah: 112, ayah: 1),
      level: HifzMasteryLevel.needsRevision,
      successfulAttempts: 0,
      revisionAttempts: 0,
    );
    expect(mastery.copyWith(successfulAttempts: -1).successfulAttempts, 0);
    expect(mastery.copyWith(revisionAttempts: -2).revisionAttempts, 0);
  });

  test(
    'plan roundtrips ordered tasks with UTC dates and shared JSON shapes',
    () {
      final firstTask = HifzDailyTask(
        id: 'first',
        planId: 'plan-1',
        date: _taskDate,
        type: HifzTaskType.newMemorization,
        range: _surah112,
        estimatedSeconds: 240,
        status: HifzTaskStatus.pending,
      );
      final secondTask = HifzDailyTask(
        id: 'second',
        planId: 'plan-1',
        date: _nextTaskDate,
        type: HifzTaskType.olderRevision,
        range: _surah1,
        estimatedSeconds: 60,
        status: HifzTaskStatus.completed,
        completedAt: _nextTaskDate,
      );
      final plan = HifzPlan(
        id: 'plan-1',
        version: 3,
        generatedAt: DateTime.utc(2026, 11, 29, 8, 30),
        startDate: DateTime.utc(2026, 11, 30),
        dailyMinutes: 25,
        preferencesSnapshot: const HifzPreferences(
          dailyMinutes: 25,
          studyDays: [1, 3, 5],
          studyTimeMinutes: 90,
          separateSessions: true,
          portionMode: HifzPortionMode.group,
          groupSize: 4,
          reciterId: 'reciter-1',
          repetitions: 5,
        ),
        tasks: [firstTask, secondTask],
        adjustmentReason: 'Adjusted for revision',
      );

      expect(plan.toJson(), {
        'id': 'plan-1',
        'version': 3,
        'generatedAt': '2026-11-29T08:30:00.000Z',
        'startDate': '2026-11-30T00:00:00.000Z',
        'dailyMinutes': 25,
        'preferencesSnapshot': {
          'dailyMinutes': 25,
          'studyDays': [1, 3, 5],
          'studyTimeMinutes': 90,
          'separateSessions': true,
          'portionMode': 'group',
          'groupSize': 4,
          'reciterId': 'reciter-1',
          'repetitions': 5,
        },
        'tasks': [
          {
            'id': 'first',
            'planId': 'plan-1',
            'date': '2026-11-29T00:00:00.000Z',
            'type': 'newMemorization',
            'range': {
              'start': {'surah': 112, 'ayah': 1},
              'end': {'surah': 112, 'ayah': 4},
            },
            'estimatedSeconds': 240,
            'status': 'pending',
            'completedAt': null,
            'adjustmentReason': null,
          },
          {
            'id': 'second',
            'planId': 'plan-1',
            'date': '2026-11-30T00:00:00.000Z',
            'type': 'olderRevision',
            'range': {
              'start': {'surah': 1, 'ayah': 1},
              'end': {'surah': 1, 'ayah': 7},
            },
            'estimatedSeconds': 60,
            'status': 'completed',
            'completedAt': '2026-11-30T00:00:00.000Z',
            'adjustmentReason': null,
          },
        ],
        'adjustmentReason': 'Adjusted for revision',
      });

      final encoded = jsonEncode(plan.toJson());
      final restored = HifzPlan.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      expect(restored, plan);
      expect(restored.hashCode, plan.hashCode);
      expect(restored.tasks.map((task) => task.id), ['first', 'second']);
    },
  );

  test('plan equality is order-sensitive and task storage is immutable', () {
    final inputTasks = [_task(id: 'first'), _task(id: 'second')];
    final plan = HifzPlan(
      id: 'ordered-plan',
      version: 1,
      generatedAt: _taskDate,
      startDate: _taskDate,
      dailyMinutes: 20,
      preferencesSnapshot: const HifzPreferences(),
      tasks: inputTasks,
    );
    final equalPlan = HifzPlan(
      id: 'ordered-plan',
      version: 1,
      generatedAt: _taskDate,
      startDate: _taskDate,
      dailyMinutes: 20,
      preferencesSnapshot: const HifzPreferences(),
      tasks: [
        _task(id: 'first'),
        _task(id: 'second'),
      ],
    );
    final reorderedPlan = plan.copyWith(tasks: [inputTasks[1], inputTasks[0]]);

    inputTasks.add(_task(id: 'late'));
    expect(plan.tasks.map((task) => task.id), ['first', 'second']);
    expect(() => plan.tasks.add(_task(id: 'blocked')), throwsUnsupportedError);
    expect(equalPlan, plan);
    expect(equalPlan.hashCode, plan.hashCode);
    expect(reorderedPlan, isNot(plan));
    expect(reorderedPlan.hashCode, isNot(plan.hashCode));
  });

  test('plan copyWith preserves omitted values and clears the reason', () {
    final plan = HifzPlan(
      id: 'plan-1',
      version: 1,
      generatedAt: _taskDate,
      startDate: _taskDate,
      dailyMinutes: 20,
      preferencesSnapshot: const HifzPreferences(),
      tasks: [_task(id: 'first')],
      adjustmentReason: 'Initial plan',
    );
    final replacementTask = _task(id: 'replacement');
    final copied = plan.copyWith(
      id: 'plan-2',
      version: 2,
      generatedAt: _nextTaskDate,
      startDate: _nextTaskDate,
      dailyMinutes: 45,
      preferencesSnapshot: const HifzPreferences(dailyMinutes: 45),
      tasks: [replacementTask],
      adjustmentReason: 'Recalculated',
    );

    expect(plan.copyWith(), plan);
    expect(copied.id, 'plan-2');
    expect(copied.version, 2);
    expect(copied.generatedAt, _nextTaskDate);
    expect(copied.startDate, _nextTaskDate);
    expect(copied.dailyMinutes, 45);
    expect(copied.preferencesSnapshot.dailyMinutes, 45);
    expect(copied.tasks, [replacementTask]);
    expect(copied.adjustmentReason, 'Recalculated');
    expect(plan.copyWith(adjustmentReason: null).adjustmentReason, isNull);
    expect(plan.adjustmentReason, 'Initial plan');
  });

  test('plan malformed input uses safe defaults and skips non-map tasks', () {
    final validTask = _task(id: 'valid');
    final plan = HifzPlan.fromJson({
      'id': 42,
      'version': '3',
      'generatedAt': 'not-a-date',
      'startDate': 123,
      'dailyMinutes': '25',
      'preferencesSnapshot': 'invalid',
      'tasks': [null, 'invalid', validTask.toJson()],
      'adjustmentReason': false,
      'unknownField': 'ignored',
    });

    expect(plan.id, isEmpty);
    expect(plan.version, 1);
    expect(plan.generatedAt, DateTime.utc(1970));
    expect(plan.generatedAt.isUtc, isTrue);
    expect(plan.startDate, DateTime.utc(1970));
    expect(plan.dailyMinutes, 20);
    expect(plan.preferencesSnapshot, const HifzPreferences());
    expect(plan.tasks, [validTask]);
    expect(plan.adjustmentReason, isNull);
  });

  test('completed task preserves status, timestamps, and value equality', () {
    final task = HifzDailyTask(
      id: 'completed-task',
      planId: 'plan-1',
      date: DateTime.utc(2026, 11, 29),
      type: HifzTaskType.recitationTest,
      range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 4),
      estimatedSeconds: 180,
      status: HifzTaskStatus.completed,
      completedAt: DateTime.utc(2026, 11, 29, 7, 45),
      adjustmentReason: 'Reviewed after recitation',
    );
    final equalTask = HifzDailyTask(
      id: 'completed-task',
      planId: 'plan-1',
      date: DateTime.utc(2026, 11, 29),
      type: HifzTaskType.recitationTest,
      range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 4),
      estimatedSeconds: 180,
      status: HifzTaskStatus.completed,
      completedAt: DateTime.utc(2026, 11, 29, 7, 45),
      adjustmentReason: 'Reviewed after recitation',
    );

    expect(task.toJson(), {
      'id': 'completed-task',
      'planId': 'plan-1',
      'date': '2026-11-29T00:00:00.000Z',
      'type': 'recitationTest',
      'range': {
        'start': {'surah': 112, 'ayah': 1},
        'end': {'surah': 112, 'ayah': 4},
      },
      'estimatedSeconds': 180,
      'status': 'completed',
      'completedAt': '2026-11-29T07:45:00.000Z',
      'adjustmentReason': 'Reviewed after recitation',
    });
    expect(HifzDailyTask.fromJson(task.toJson()), task);
    expect(equalTask, task);
    expect(equalTask.hashCode, task.hashCode);
    expect(task.copyWith(status: HifzTaskStatus.skipped), isNot(task));
  });

  test(
    'task copyWith preserves dates and explicitly clears nullable fields',
    () {
      final task = _task(id: 'original', completedAt: _nextTaskDate);
      final replacementRange = QuranRange.surah(1);
      final copied = task.copyWith(
        id: 'copied',
        planId: 'other-plan',
        date: _nextTaskDate,
        type: HifzTaskType.listening,
        range: replacementRange,
        estimatedSeconds: 300,
        status: HifzTaskStatus.rescheduled,
        completedAt: _taskDate,
        adjustmentReason: 'Moved',
      );

      expect(task.copyWith(), task);
      expect(task.date.isUtc, isTrue);
      expect(task.completedAt, _nextTaskDate);
      expect(copied.id, 'copied');
      expect(copied.planId, 'other-plan');
      expect(copied.date, _nextTaskDate);
      expect(copied.type, HifzTaskType.listening);
      expect(copied.range, replacementRange);
      expect(copied.estimatedSeconds, 300);
      expect(copied.status, HifzTaskStatus.rescheduled);
      expect(copied.completedAt, _taskDate);
      expect(copied.adjustmentReason, 'Moved');
      expect(
        task.copyWith(completedAt: null, adjustmentReason: null).completedAt,
        isNull,
      );
      expect(task.copyWith(adjustmentReason: null).adjustmentReason, isNull);
      expect(task.adjustmentReason, 'Initial plan');
    },
  );

  test('task malformed input uses scalar and enum defaults safely', () {
    final task = HifzDailyTask.fromJson({
      'id': 7,
      'planId': false,
      'date': 'invalid',
      'type': 'future-task',
      'range': {
        'start': {'surah': 112, 'ayah': 1},
        'end': {'surah': 112, 'ayah': 4},
      },
      'estimatedSeconds': '240',
      'status': 'future-status',
      'completedAt': 'invalid',
      'adjustmentReason': 9,
    });

    expect(task.id, isEmpty);
    expect(task.planId, isEmpty);
    expect(task.date, DateTime.utc(1970));
    expect(task.type, HifzTaskType.newMemorization);
    expect(task.range, _surah112);
    expect(task.estimatedSeconds, 0);
    expect(task.status, HifzTaskStatus.pending);
    expect(task.completedAt, isNull);
    expect(task.adjustmentReason, isNull);

    final offsetTask = HifzDailyTask.fromJson({
      'range': {
        'start': {'surah': 112, 'ayah': 1},
        'end': {'surah': 112, 'ayah': 4},
      },
      'date': '2026-11-29T02:00:00+02:00',
      'completedAt': '2026-11-29T03:00:00+02:00',
    });
    expect(offsetTask.date, DateTime.utc(2026, 11, 29));
    expect(offsetTask.completedAt, DateTime.utc(2026, 11, 29, 1));
    expect(offsetTask.date.isUtc, isTrue);
    expect(offsetTask.completedAt!.isUtc, isTrue);
  });

  test('task construction, copyWith, and parsing reject invalid ranges', () {
    const invalidRange = QuranRange(
      start: QuranRef(surah: 112, ayah: 4),
      end: QuranRef(surah: 112, ayah: 1),
    );
    final validTask = _task(id: 'valid');
    final malformedRanges = <Map<String, dynamic>>[
      {},
      {
        'start': {'surah': 112, 'ayah': 1},
        'end': {'surah': 112, 'ayah': 5},
      },
      {
        'start': {'surah': 0, 'ayah': 0},
        'end': {'surah': 112, 'ayah': 4},
      },
      {
        'start': {'surah': '112', 'ayah': 1},
        'end': {'surah': 112, 'ayah': 4},
      },
    ];

    expect(
      () => HifzDailyTask(
        id: 'invalid',
        planId: 'plan-1',
        date: _taskDate,
        type: HifzTaskType.newMemorization,
        range: invalidRange,
        estimatedSeconds: 60,
        status: HifzTaskStatus.pending,
      ),
      throwsFormatException,
    );
    expect(
      () => validTask.copyWith(range: invalidRange),
      throwsFormatException,
    );
    for (final rangeJson in malformedRanges) {
      expect(
        () => HifzDailyTask.fromJson({
          'id': 'invalid',
          'planId': 'plan-1',
          'date': '2026-11-29T00:00:00.000Z',
          'type': 'newMemorization',
          'range': rangeJson,
          'estimatedSeconds': 60,
          'status': 'pending',
        }),
        throwsFormatException,
        reason: '$rangeJson',
      );
    }
    expect(
      () => HifzPlan.fromJson({
        'tasks': [
          {'range': {}},
        ],
      }),
      throwsFormatException,
    );
  });

  test('segment roundtrips canonical range and uses value equality', () {
    final segment = MemorizationSegment(
      id: 'segment-1',
      range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 2),
      status: HifzMasteryLevel.memorized,
      createdAt: DateTime.utc(2026, 11, 29, 6, 15),
      source: 'goal',
    );
    final equalSegment = MemorizationSegment(
      id: 'segment-1',
      range: QuranRange.between(surah: 112, startAyah: 1, endAyah: 2),
      status: HifzMasteryLevel.memorized,
      createdAt: DateTime.utc(2026, 11, 29, 6, 15),
      source: 'goal',
    );

    expect(segment.toJson(), {
      'id': 'segment-1',
      'range': {
        'start': {'surah': 112, 'ayah': 1},
        'end': {'surah': 112, 'ayah': 2},
      },
      'status': 'memorized',
      'createdAt': '2026-11-29T06:15:00.000Z',
      'source': 'goal',
    });
    expect(MemorizationSegment.fromJson(segment.toJson()), segment);
    expect(equalSegment, segment);
    expect(equalSegment.hashCode, segment.hashCode);
    expect(
      segment.copyWith(status: HifzMasteryLevel.needsRevision),
      isNot(segment),
    );
  });

  test('segment copyWith updates every field without mutating the source', () {
    final segment = MemorizationSegment(
      id: 'segment-1',
      range: _surah112,
      status: HifzMasteryLevel.practiced,
      createdAt: _taskDate,
      source: 'goal',
    );
    final replacementRange = QuranRange.surah(1);
    final copied = segment.copyWith(
      id: 'segment-2',
      range: replacementRange,
      status: HifzMasteryLevel.mastered,
      createdAt: _nextTaskDate,
      source: 'manual',
    );

    expect(segment.copyWith(), segment);
    expect(copied.id, 'segment-2');
    expect(copied.range, replacementRange);
    expect(copied.status, HifzMasteryLevel.mastered);
    expect(copied.createdAt, _nextTaskDate);
    expect(copied.source, 'manual');
    expect(segment.id, 'segment-1');
    expect(segment.source, 'goal');
  });

  test('segment malformed input uses safe defaults and UTC dates', () {
    final segment = MemorizationSegment.fromJson({
      'id': 1,
      'range': 'invalid',
      'status': 'future-mastery',
      'createdAt': '2026-11-29T02:00:00+02:00',
      'source': false,
    });

    expect(segment.id, isEmpty);
    expect(segment.range.isValid, isFalse);
    expect(segment.status, HifzMasteryLevel.notAssessed);
    expect(segment.createdAt, DateTime.utc(2026, 11, 29));
    expect(segment.createdAt.isUtc, isTrue);
    expect(segment.source, isEmpty);
    expect(MemorizationSegment.fromJson({}).createdAt, DateTime.utc(1970));
  });

  test(
    'mastery roundtrips evaluation and optional dates with value equality',
    () {
      final mastery = VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.needsRevision,
        successfulAttempts: 8,
        revisionAttempts: 3,
        lastPracticeDate: DateTime.utc(2026, 11, 28, 17, 30),
        lastEvaluation: HifzEvaluation.needsRevision,
        nextRevisionDate: DateTime.utc(2026, 12, 1),
        notes: 'Review the ending',
      );
      final equalMastery = VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.needsRevision,
        successfulAttempts: 8,
        revisionAttempts: 3,
        lastPracticeDate: DateTime.utc(2026, 11, 28, 17, 30),
        lastEvaluation: HifzEvaluation.needsRevision,
        nextRevisionDate: DateTime.utc(2026, 12, 1),
        notes: 'Review the ending',
      );

      expect(mastery.toJson(), {
        'ref': {'surah': 112, 'ayah': 2},
        'level': 'needsRevision',
        'successfulAttempts': 8,
        'revisionAttempts': 3,
        'lastPracticeDate': '2026-11-28T17:30:00.000Z',
        'lastEvaluation': 'needsRevision',
        'nextRevisionDate': '2026-12-01T00:00:00.000Z',
        'notes': 'Review the ending',
      });
      expect(VerseMastery.fromJson(mastery.toJson()), mastery);
      expect(equalMastery, mastery);
      expect(equalMastery.hashCode, mastery.hashCode);
      expect(
        mastery.copyWith(level: HifzMasteryLevel.mastered),
        isNot(mastery),
      );
    },
  );

  test('mastery copyWith preserves or explicitly clears nullable fields', () {
    final mastery = _mastery();
    const replacementRef = QuranRef(surah: 112, ayah: 2);
    final copied = mastery.copyWith(
      ref: replacementRef,
      level: HifzMasteryLevel.mastered,
      successfulAttempts: 12,
      revisionAttempts: 4,
      lastPracticeDate: _nextTaskDate,
      lastEvaluation: HifzEvaluation.mastered,
      nextRevisionDate: _nextTaskDate,
      notes: 'Stable',
    );

    expect(mastery.copyWith(), mastery);
    expect(copied.ref, replacementRef);
    expect(copied.level, HifzMasteryLevel.mastered);
    expect(copied.successfulAttempts, 12);
    expect(copied.revisionAttempts, 4);
    expect(copied.lastPracticeDate, _nextTaskDate);
    expect(copied.lastEvaluation, HifzEvaluation.mastered);
    expect(copied.nextRevisionDate, _nextTaskDate);
    expect(copied.notes, 'Stable');
    final cleared = mastery.copyWith(
      lastPracticeDate: null,
      lastEvaluation: null,
      nextRevisionDate: null,
    );
    expect(cleared.lastPracticeDate, isNull);
    expect(cleared.lastEvaluation, isNull);
    expect(cleared.nextRevisionDate, isNull);
    expect(mastery.lastEvaluation, HifzEvaluation.needsRevision);
  });

  test('mastery malformed input uses defaults and safe enum fallbacks', () {
    final mastery = VerseMastery.fromJson({
      'ref': {'surah': '112', 'ayah': 1},
      'level': 'future-mastery',
      'successfulAttempts': '8',
      'revisionAttempts': false,
      'lastPracticeDate': 'invalid',
      'lastEvaluation': 'future-evaluation',
      'nextRevisionDate': 17,
      'notes': 9,
    });

    expect(mastery.ref, const QuranRef(surah: 0, ayah: 0));
    expect(mastery.level, HifzMasteryLevel.notAssessed);
    expect(mastery.successfulAttempts, 0);
    expect(mastery.revisionAttempts, 0);
    expect(mastery.lastPracticeDate, isNull);
    expect(mastery.lastEvaluation, HifzEvaluation.notTested);
    expect(mastery.nextRevisionDate, isNull);
    expect(mastery.notes, isEmpty);
    expect(VerseMastery.fromJson({}).lastEvaluation, isNull);

    final offsetMastery = VerseMastery.fromJson({
      'ref': {'surah': 112, 'ayah': 1},
      'lastPracticeDate': '2026-11-29T02:00:00+02:00',
      'nextRevisionDate': '2026-11-30T02:00:00+02:00',
    });
    expect(offsetMastery.lastPracticeDate, DateTime.utc(2026, 11, 29));
    expect(offsetMastery.nextRevisionDate, DateTime.utc(2026, 11, 30));
    expect(offsetMastery.lastPracticeDate!.isUtc, isTrue);
    expect(offsetMastery.nextRevisionDate!.isUtc, isTrue);
  });

  test('only mastery attempt counters are clamped and have no upper bound', () {
    final mastery = VerseMastery(
      ref: const QuranRef(surah: 112, ayah: 1),
      successfulAttempts: -10,
      revisionAttempts: 1000000,
    );
    final parsedMastery = VerseMastery.fromJson({
      'ref': {'surah': 112, 'ayah': 1},
      'successfulAttempts': -4,
      'revisionAttempts': -5,
    });
    final task = _task(id: 'unclamped', estimatedSeconds: -1);
    final plan = HifzPlan(
      id: 'unclamped-plan',
      version: -2,
      generatedAt: _taskDate,
      startDate: _taskDate,
      dailyMinutes: -5,
      preferencesSnapshot: const HifzPreferences(),
    );

    expect(mastery.successfulAttempts, 0);
    expect(mastery.revisionAttempts, 1000000);
    expect(parsedMastery.successfulAttempts, 0);
    expect(parsedMastery.revisionAttempts, 0);
    expect(
      mastery.copyWith(successfulAttempts: 1000000).successfulAttempts,
      1000000,
    );
    expect(task.estimatedSeconds, -1);
    expect(plan.version, -2);
    expect(plan.dailyMinutes, -5);
  });
}

final _taskDate = DateTime.utc(2026, 11, 29);
final _nextTaskDate = DateTime.utc(2026, 11, 30);
const _surah112 = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 4),
);
const _surah1 = QuranRange(
  start: QuranRef(surah: 1, ayah: 1),
  end: QuranRef(surah: 1, ayah: 7),
);

HifzDailyTask _task({
  String id = 'task',
  int estimatedSeconds = 60,
  DateTime? completedAt,
  String adjustmentReason = 'Initial plan',
}) {
  return HifzDailyTask(
    id: id,
    planId: 'plan-1',
    date: _taskDate,
    type: HifzTaskType.newMemorization,
    range: _surah112,
    estimatedSeconds: estimatedSeconds,
    status: completedAt == null
        ? HifzTaskStatus.pending
        : HifzTaskStatus.completed,
    completedAt: completedAt,
    adjustmentReason: adjustmentReason,
  );
}

VerseMastery _mastery() {
  return VerseMastery(
    ref: const QuranRef(surah: 112, ayah: 1),
    level: HifzMasteryLevel.needsRevision,
    successfulAttempts: 2,
    revisionAttempts: 1,
    lastPracticeDate: _taskDate,
    lastEvaluation: HifzEvaluation.needsRevision,
    nextRevisionDate: _nextTaskDate,
    notes: 'Review',
  );
}
