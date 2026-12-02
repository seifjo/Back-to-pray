import 'dart:convert';

import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_statistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recording metadata roundtrips without storing audio bytes', () {
    final recording = RecitationRecording(
      id: 'rec-1',
      surah: 112,
      startAyah: 1,
      endAyah: 4,
      durationMs: 12000,
      createdAt: DateTime.utc(2026, 11, 29),
      relativePath: 'rec-1.m4a',
      evaluationStatus: HifzRecognitionStatus.unavailable,
    );
    final json = recording.toJson();
    expect(json.containsKey('audioBytes'), isFalse);
    expect(RecitationRecording.fromJson(json), recording);
  });

  test('unavailable recognition never fabricates transcript or confidence', () {
    final result = SpeechRecognitionResult(
      id: 'speech-1',
      recordingId: 'rec-1',
      status: HifzRecognitionStatus.unavailable,
      createdAt: DateTime.utc(2026, 11, 29),
    );
    expect(result.transcript, isNull);
    expect(result.toJson().containsKey('confidence'), isFalse);
  });

  test('revision session completion is clamped to total', () {
    final session = RevisionSession(
      id: 'revision-1',
      date: DateTime(2026, 11, 29),
      range: QuranRange.surah(112),
      completed: 8,
      total: 4,
    );
    expect(session.completed, 4);
  });

  test('recording clamps duration and roundtrips UTC metadata', () {
    final recording = RecitationRecording(
      id: 'rec-2',
      surah: 1,
      startAyah: 2,
      endAyah: 3,
      durationMs: -5,
      createdAt: DateTime.parse('2026-11-29T02:00:00+02:00'),
      relativePath: 'recordings/rec-2.m4a',
      evaluationStatus: HifzRecognitionStatus.pending,
    );
    final equalRecording = RecitationRecording(
      id: 'rec-2',
      surah: 1,
      startAyah: 2,
      endAyah: 3,
      durationMs: 0,
      createdAt: DateTime.utc(2026, 11, 29),
      relativePath: 'recordings/rec-2.m4a',
      evaluationStatus: HifzRecognitionStatus.pending,
    );

    expect(recording.durationMs, 0);
    expect(recording.createdAt.isUtc, isTrue);
    expect(recording.toJson(), {
      'id': 'rec-2',
      'surah': 1,
      'startAyah': 2,
      'endAyah': 3,
      'durationMs': 0,
      'createdAt': '2026-11-29T00:00:00.000Z',
      'relativePath': 'recordings/rec-2.m4a',
      'evaluationStatus': 'pending',
    });
    final restored = RecitationRecording.fromJson(
      jsonDecode(jsonEncode(recording.toJson())) as Map<String, dynamic>,
    );
    expect(restored, equalRecording);
    expect(restored.hashCode, equalRecording.hashCode);
    expect(recording.copyWith(durationMs: 1000000).durationMs, 1000000);
    expect(recording.copyWith().relativePath, recording.relativePath);
  });

  test(
    'recording rejects absolute and rooted paths without path resolution',
    () {
      const baseJson = <String, dynamic>{
        'id': 'rec-1',
        'surah': 112,
        'startAyah': 1,
        'endAyah': 4,
        'durationMs': 100,
        'createdAt': '2026-11-29T00:00:00.000Z',
        'relativePath': 'rec-1.m4a',
        'evaluationStatus': 'pending',
      };
      const absolutePaths = <String>[
        '/var/data/rec.m4a',
        '//server/share/rec.m4a',
        r'C:\recordings\rec.m4a',
        'C:/recordings/rec.m4a',
        r'\\server\share\rec.m4a',
        r'\recordings\rec.m4a',
        'C:rec.m4a',
      ];

      for (final path in absolutePaths) {
        expect(
          () =>
              RecitationRecording.fromJson({...baseJson, 'relativePath': path}),
          throwsFormatException,
          reason: path,
        );
        expect(
          () => RecitationRecording(
            id: 'rec-1',
            surah: 112,
            startAyah: 1,
            endAyah: 4,
            durationMs: 100,
            createdAt: DateTime.utc(2026, 11, 29),
            relativePath: path,
            evaluationStatus: HifzRecognitionStatus.pending,
          ),
          throwsFormatException,
          reason: path,
        );
      }

      final relative = RecitationRecording.fromJson({
        ...baseJson,
        'relativePath': 'recordings/rec-1.m4a',
      });
      expect(relative.relativePath, 'recordings/rec-1.m4a');
    },
  );

  test('recording malformed JSON uses safe scalar and enum defaults', () {
    final recording = RecitationRecording.fromJson({
      'id': 1,
      'surah': '112',
      'startAyah': false,
      'endAyah': null,
      'durationMs': -9,
      'createdAt': 'invalid',
      'relativePath': 7,
      'evaluationStatus': 'future-status',
      'audioBytes': [1, 2, 3],
    });

    expect(recording.id, isEmpty);
    expect(recording.surah, 0);
    expect(recording.startAyah, 0);
    expect(recording.endAyah, 0);
    expect(recording.durationMs, 0);
    expect(recording.createdAt, DateTime.utc(1970));
    expect(recording.createdAt.isUtc, isTrue);
    expect(recording.relativePath, isEmpty);
    expect(recording.evaluationStatus, HifzRecognitionStatus.unavailable);
    expect(recording.toJson().containsKey('audioBytes'), isFalse);
  });

  test('completed recognition roundtrips ordered ranges and UTC date', () {
    final result = SpeechRecognitionResult(
      id: 'speech-2',
      recordingId: 'rec-2',
      engine: 'test-engine',
      status: HifzRecognitionStatus.completed,
      transcript: 'fixture transcript',
      uncertainRanges: [_surah112, _surah1],
      uncertainTokenIndexes: [3, 7],
      createdAt: DateTime.parse('2026-11-29T02:00:00+02:00'),
    );

    expect(result.createdAt, DateTime.utc(2026, 11, 29));
    expect(result.createdAt.isUtc, isTrue);
    expect(result.toJson(), {
      'id': 'speech-2',
      'recordingId': 'rec-2',
      'engine': 'test-engine',
      'status': 'completed',
      'transcript': 'fixture transcript',
      'uncertainRanges': [_surah112.toJson(), _surah1.toJson()],
      'uncertainTokenIndexes': [3, 7],
      'createdAt': '2026-11-29T00:00:00.000Z',
    });
    final restored = SpeechRecognitionResult.fromJson(
      jsonDecode(jsonEncode(result.toJson())) as Map<String, dynamic>,
    );
    expect(restored, result);
    expect(restored.hashCode, result.hashCode);
    expect(restored.uncertainRanges, [_surah112, _surah1]);
    expect(restored.uncertainTokenIndexes, [3, 7]);
    expect(result.toJson().containsKey('confidence'), isFalse);
  });

  test('unavailable recognition sanitizes construction copyWith and JSON', () {
    final unavailable = SpeechRecognitionResult(
      id: 'speech-unavailable',
      recordingId: 'rec-1',
      engine: 'fabricated-engine',
      status: HifzRecognitionStatus.unavailable,
      transcript: 'fabricated transcript',
      uncertainRanges: [_surah112],
      createdAt: DateTime.utc(2026, 11, 29),
    );
    expect(unavailable.engine, isNull);
    expect(unavailable.transcript, isNull);
    expect(unavailable.uncertainRanges, isEmpty);

    final parsed = SpeechRecognitionResult.fromJson({
      'id': 'speech-unavailable',
      'recordingId': 'rec-1',
      'engine': 'fabricated-engine',
      'status': 'unavailable',
      'transcript': 'fabricated transcript',
      'uncertainRanges': [_surah112.toJson()],
      'createdAt': '2026-11-29T00:00:00.000Z',
      'confidence': 0.99,
    });
    expect(parsed.engine, isNull);
    expect(parsed.transcript, isNull);
    expect(parsed.uncertainRanges, isEmpty);
    expect(parsed.toJson().containsKey('confidence'), isFalse);

    final completed = SpeechRecognitionResult(
      id: 'speech-completed',
      recordingId: 'rec-1',
      engine: 'test-engine',
      status: HifzRecognitionStatus.completed,
      transcript: 'fixture transcript',
      uncertainRanges: [_surah112],
      createdAt: DateTime.utc(2026, 11, 29),
    );
    final sanitized = completed.copyWith(
      status: HifzRecognitionStatus.unavailable,
    );
    expect(sanitized.engine, isNull);
    expect(sanitized.transcript, isNull);
    expect(sanitized.uncertainRanges, isEmpty);
    expect(completed.engine, 'test-engine');
    expect(completed.transcript, 'fixture transcript');
  });

  test(
    'recognition ranges are immutable and equality respects their order',
    () {
      final inputRanges = [_surah112, _surah1];
      final result = SpeechRecognitionResult(
        id: 'speech-ordered',
        recordingId: 'rec-1',
        status: HifzRecognitionStatus.completed,
        transcript: 'fixture transcript',
        uncertainRanges: inputRanges,
        createdAt: DateTime.utc(2026, 11, 29),
      );
      final equalResult = SpeechRecognitionResult(
        id: 'speech-ordered',
        recordingId: 'rec-1',
        status: HifzRecognitionStatus.completed,
        transcript: 'fixture transcript',
        uncertainRanges: [_surah112, _surah1],
        createdAt: DateTime.utc(2026, 11, 29),
      );
      final reorderedResult = result.copyWith(
        uncertainRanges: [_surah1, _surah112],
      );

      inputRanges.clear();
      expect(result.uncertainRanges, [_surah112, _surah1]);
      expect(() => result.uncertainRanges.add(_surah1), throwsUnsupportedError);
      expect(equalResult, result);
      expect(equalResult.hashCode, result.hashCode);
      expect(reorderedResult, isNot(result));
    },
  );

  test('recognition malformed JSON uses defaults and skips bad ranges', () {
    final result = SpeechRecognitionResult.fromJson({
      'id': 1,
      'recordingId': false,
      'engine': 9,
      'status': 'completed',
      'transcript': 7,
      'uncertainRanges': [
        _surah112.toJson(),
        null,
        'not-a-range',
        <String, dynamic>{},
        {
          'start': {'surah': 112, 'ayah': 4},
          'end': {'surah': 112, 'ayah': 1},
        },
      ],
      'createdAt': 'invalid',
      'confidence': 1,
    });

    expect(result.id, isEmpty);
    expect(result.recordingId, isEmpty);
    expect(result.engine, isNull);
    expect(result.status, HifzRecognitionStatus.completed);
    expect(result.transcript, isNull);
    expect(result.uncertainRanges, [_surah112]);
    expect(result.createdAt, DateTime.utc(1970));
    expect(result.createdAt.isUtc, isTrue);
    expect(result.toJson().containsKey('confidence'), isFalse);
    expect(
      SpeechRecognitionResult.fromJson({'status': 'future-status'}).status,
      HifzRecognitionStatus.unavailable,
    );
  });

  test('manual evaluation roundtrips range metadata and enum name', () {
    final evaluation = MemorizationEvaluation(
      id: 'eval-1',
      recordingId: 'rec-1',
      range: _surah112,
      automaticSummary: 'fixture summary',
      userEvaluation: HifzEvaluation.needsRevision,
      notes: 'fixture notes',
      createdAt: DateTime.parse('2026-11-29T02:00:00+02:00'),
    );
    final equalEvaluation = MemorizationEvaluation(
      id: 'eval-1',
      recordingId: 'rec-1',
      range: _surah112,
      automaticSummary: 'fixture summary',
      userEvaluation: HifzEvaluation.needsRevision,
      notes: 'fixture notes',
      createdAt: DateTime.utc(2026, 11, 29),
    );

    expect(evaluation.createdAt.isUtc, isTrue);
    expect(evaluation.toJson(), {
      'id': 'eval-1',
      'recordingId': 'rec-1',
      'range': _surah112.toJson(),
      'automaticSummary': 'fixture summary',
      'userEvaluation': 'needsRevision',
      'notes': 'fixture notes',
      'createdAt': '2026-11-29T00:00:00.000Z',
    });
    final restored = MemorizationEvaluation.fromJson(
      jsonDecode(jsonEncode(evaluation.toJson())) as Map<String, dynamic>,
    );
    expect(restored, equalEvaluation);
    expect(restored.hashCode, equalEvaluation.hashCode);
  });

  test(
    'evaluation copyWith clears optionals and parsing uses safe defaults',
    () {
      final evaluation = MemorizationEvaluation(
        id: 'eval-1',
        recordingId: 'rec-1',
        range: _surah112,
        automaticSummary: 'fixture summary',
        userEvaluation: HifzEvaluation.needsRevision,
        notes: 'fixture notes',
        createdAt: DateTime.utc(2026, 11, 29),
      );
      final copied = evaluation.copyWith(
        recordingId: null,
        automaticSummary: null,
        userEvaluation: HifzEvaluation.mastered,
      );

      expect(evaluation.copyWith(), evaluation);
      expect(copied.recordingId, isNull);
      expect(copied.automaticSummary, isNull);
      expect(copied.userEvaluation, HifzEvaluation.mastered);
      expect(evaluation.recordingId, 'rec-1');
      expect(evaluation.automaticSummary, 'fixture summary');

      final malformed = MemorizationEvaluation.fromJson({
        'id': 1,
        'recordingId': false,
        'range': _surah112.toJson(),
        'automaticSummary': 9,
        'userEvaluation': 'future-evaluation',
        'notes': 7,
        'createdAt': 'invalid',
      });
      expect(malformed.id, isEmpty);
      expect(malformed.recordingId, isNull);
      expect(malformed.range, _surah112);
      expect(malformed.automaticSummary, isNull);
      expect(malformed.userEvaluation, HifzEvaluation.notTested);
      expect(malformed.notes, isEmpty);
      expect(malformed.createdAt, DateTime.utc(1970));
      expect(malformed.createdAt.isUtc, isTrue);
    },
  );

  test('revision schedule roundtrips UTC dates and clamps intervals', () {
    final schedule = RevisionSchedule(
      id: 'schedule-1',
      range: _surah112,
      intervalDays: -3,
      nextDueDate: DateTime.parse('2026-11-30T02:00:00+02:00'),
      lastReviewedAt: DateTime.parse('2026-11-29T03:00:00+02:00'),
    );
    final equalSchedule = RevisionSchedule(
      id: 'schedule-1',
      range: _surah112,
      intervalDays: 0,
      nextDueDate: DateTime.utc(2026, 11, 30),
      lastReviewedAt: DateTime.utc(2026, 11, 29, 1),
    );

    expect(schedule.intervalDays, 0);
    expect(schedule.nextDueDate.isUtc, isTrue);
    expect(schedule.lastReviewedAt!.isUtc, isTrue);
    expect(schedule.toJson(), {
      'id': 'schedule-1',
      'range': _surah112.toJson(),
      'intervalDays': 0,
      'nextDueDate': '2026-11-30T00:00:00.000Z',
      'lastReviewedAt': '2026-11-29T01:00:00.000Z',
    });
    final restored = RevisionSchedule.fromJson(
      jsonDecode(jsonEncode(schedule.toJson())) as Map<String, dynamic>,
    );
    expect(restored, equalSchedule);
    expect(restored.hashCode, equalSchedule.hashCode);
    expect(schedule.copyWith(intervalDays: 1000000).intervalDays, 1000000);
    expect(schedule.copyWith(lastReviewedAt: null).lastReviewedAt, isNull);
    expect(schedule.lastReviewedAt, DateTime.utc(2026, 11, 29, 1));
  });

  test('revision schedule invalid optional dates become null', () {
    final schedule = RevisionSchedule.fromJson({
      'id': false,
      'range': _surah112.toJson(),
      'intervalDays': '3',
      'nextDueDate': 'invalid',
      'lastReviewedAt': 17,
    });

    expect(schedule.id, isEmpty);
    expect(schedule.range, _surah112);
    expect(schedule.intervalDays, 0);
    expect(schedule.nextDueDate, DateTime.utc(1970));
    expect(schedule.nextDueDate.isUtc, isTrue);
    expect(schedule.lastReviewedAt, isNull);
    expect(RevisionSchedule.fromJson({}).lastReviewedAt, isNull);
  });

  test('revision session roundtrips ordered task IDs and UTC date', () {
    final session = RevisionSession(
      id: 'revision-ordered',
      date: DateTime.parse('2026-11-29T02:00:00+02:00'),
      range: _surah112,
      completed: 2,
      total: 3,
      completedTaskIds: ['task-b', 'task-a', 'task-b'],
    );
    final equalSession = RevisionSession(
      id: 'revision-ordered',
      date: DateTime.utc(2026, 11, 29),
      range: _surah112,
      completed: 2,
      total: 3,
      completedTaskIds: ['task-b', 'task-a', 'task-b'],
    );
    final reorderedSession = session.copyWith(
      completedTaskIds: ['task-a', 'task-b', 'task-b'],
    );

    expect(session.date.isUtc, isTrue);
    expect(session.toJson(), {
      'id': 'revision-ordered',
      'date': '2026-11-29T00:00:00.000Z',
      'range': _surah112.toJson(),
      'completed': 2,
      'total': 3,
      'completedTaskIds': ['task-b', 'task-a', 'task-b'],
    });
    final restored = RevisionSession.fromJson(
      jsonDecode(jsonEncode(session.toJson())) as Map<String, dynamic>,
    );
    expect(restored, equalSession);
    expect(restored.hashCode, equalSession.hashCode);
    expect(restored.completedTaskIds, ['task-b', 'task-a', 'task-b']);
    expect(equalSession, session);
    expect(reorderedSession, isNot(session));
  });

  test('revision session clamps totals before completions', () {
    final bothNegative = RevisionSession(
      id: 'negative',
      date: DateTime.utc(2026, 11, 29),
      range: _surah112,
      completed: -2,
      total: -1,
    );
    final negativeCompletion = RevisionSession(
      id: 'negative-completion',
      date: DateTime.utc(2026, 11, 29),
      range: _surah112,
      completed: -2,
      total: 4,
    );
    final excessiveCompletion = RevisionSession(
      id: 'excessive',
      date: DateTime.utc(2026, 11, 29),
      range: _surah112,
      completed: 9,
      total: 4,
    );
    final parsed = RevisionSession.fromJson({
      'id': 'parsed',
      'date': '2026-11-29T00:00:00.000Z',
      'range': _surah112.toJson(),
      'completed': 9,
      'total': -1,
    });

    expect(bothNegative.total, 0);
    expect(bothNegative.completed, 0);
    expect(negativeCompletion.total, 4);
    expect(negativeCompletion.completed, 0);
    expect(excessiveCompletion.total, 4);
    expect(excessiveCompletion.completed, 4);
    expect(excessiveCompletion.copyWith(total: 2).completed, 2);
    expect(parsed.total, 0);
    expect(parsed.completed, 0);
  });

  test(
    'revision session defensively copies task IDs and exposes a fixed list',
    () {
      final inputIds = ['task-1', 'task-2'];
      final session = RevisionSession(
        id: 'revision-immutable',
        date: DateTime.utc(2026, 11, 29),
        range: _surah112,
        completed: 2,
        total: 2,
        completedTaskIds: inputIds,
      );

      inputIds.clear();
      expect(session.completedTaskIds, ['task-1', 'task-2']);
      expect(
        () => session.completedTaskIds.add('task-3'),
        throwsUnsupportedError,
      );
      expect(session.copyWith(completedTaskIds: []).completedTaskIds, isEmpty);
      expect(session.completedTaskIds, ['task-1', 'task-2']);
    },
  );

  test('revision session malformed JSON uses safe defaults', () {
    final session = RevisionSession.fromJson({
      'id': 1,
      'date': 'invalid',
      'range': _surah112.toJson(),
      'completed': '2',
      'total': false,
      'completedTaskIds': [1, 'task-1', null, 'task-2'],
    });

    expect(session.id, isEmpty);
    expect(session.date, DateTime.utc(1970));
    expect(session.date.isUtc, isTrue);
    expect(session.range, _surah112);
    expect(session.completed, 0);
    expect(session.total, 0);
    expect(session.completedTaskIds, ['task-1', 'task-2']);
  });

  test('reminder defaults match required values and roundtrip', () {
    const preferences = HifzReminderPreferences();
    final restored = HifzReminderPreferences.fromJson(preferences.toJson());

    expect(preferences.memorizationEnabled, isFalse);
    expect(preferences.revisionEnabled, isFalse);
    expect(preferences.memorizationTimeMinutes, 480);
    expect(preferences.revisionTimeMinutes, 480);
    expect(preferences.activeDays, [1, 2, 3, 4, 5]);
    expect(preferences.quietStartMinutes, 1320);
    expect(preferences.quietEndMinutes, 420);
    expect(preferences.toJson(), {
      'memorizationEnabled': false,
      'revisionEnabled': false,
      'memorizationTimeMinutes': 480,
      'revisionTimeMinutes': 480,
      'activeDays': [1, 2, 3, 4, 5],
      'quietStartMinutes': 1320,
      'quietEndMinutes': 420,
    });
    expect(restored, preferences);
    expect(restored.hashCode, preferences.hashCode);
    expect(HifzReminderKind.values.map((kind) => kind.name), [
      'memorization',
      'revision',
    ]);
    expect(HifzRecognitionStatus.values.map((status) => status.name), [
      'unavailable',
      'pending',
      'completed',
      'failed',
    ]);
  });

  test(
    'reminder minutes clamp and active days normalize in getters and JSON',
    () {
      const preferences = HifzReminderPreferences(
        memorizationEnabled: true,
        revisionEnabled: true,
        memorizationTimeMinutes: -1,
        revisionTimeMinutes: 2000,
        activeDays: [7, 0, 8, 2, 7, 1, 2],
        quietStartMinutes: 1440,
        quietEndMinutes: -5,
      );
      final restored = HifzReminderPreferences.fromJson(preferences.toJson());

      expect(preferences.memorizationTimeMinutes, 0);
      expect(preferences.revisionTimeMinutes, 1439);
      expect(preferences.activeDays, [1, 2, 7]);
      expect(preferences.quietStartMinutes, 1439);
      expect(preferences.quietEndMinutes, 0);
      expect(preferences.toJson()['activeDays'], [1, 2, 7]);
      expect(() => preferences.activeDays.add(3), throwsUnsupportedError);
      expect(restored, preferences);
      expect(restored.hashCode, preferences.hashCode);
      expect(preferences.copyWith(activeDays: []).activeDays, isEmpty);
    },
  );

  test(
    'reminder malformed input defaults and normalized values drive equality',
    () {
      final malformed = HifzReminderPreferences.fromJson({
        'memorizationEnabled': 'true',
        'revisionEnabled': 1,
        'memorizationTimeMinutes': '480',
        'revisionTimeMinutes': false,
        'activeDays': 'invalid',
        'quietStartMinutes': null,
        'quietEndMinutes': 9,
      });
      const first = HifzReminderPreferences(activeDays: [5, 1, 3, 5]);
      const second = HifzReminderPreferences(activeDays: [3, 5, 1]);
      final copied = malformed.copyWith(
        memorizationEnabled: true,
        revisionEnabled: true,
        memorizationTimeMinutes: 60,
        revisionTimeMinutes: 120,
        activeDays: [6, 2],
        quietStartMinutes: 120,
        quietEndMinutes: 360,
      );

      expect(malformed, const HifzReminderPreferences(quietEndMinutes: 9));
      expect(malformed.activeDays, [1, 2, 3, 4, 5]);
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(copied.memorizationEnabled, isTrue);
      expect(copied.revisionEnabled, isTrue);
      expect(copied.memorizationTimeMinutes, 60);
      expect(copied.revisionTimeMinutes, 120);
      expect(copied.activeDays, [2, 6]);
      expect(copied.quietStartMinutes, 120);
      expect(copied.quietEndMinutes, 360);
      expect(malformed.copyWith(), malformed);
    },
  );

  test('statistics clamp metrics and normalize activity to UTC date keys', () {
    final weeklyInput = <DateTime, int>{
      DateTime.utc(2026, 11, 29, 23, 59): 2,
      DateTime.utc(2026, 11, 29, 1): -4,
      DateTime.parse('2026-11-29T23:30:00-02:00'): 3,
    };
    final monthlyInput = <DateTime, int>{
      DateTime.utc(2026, 11, 1, 12): -1,
      DateTime.utc(2026, 12, 1, 1): 4,
    };
    final statistics = HifzStatistics(
      memorizedAyahs: -1,
      totalMemorizedSurahs: -2,
      totalMemorizedJuz: -3,
      goalTotalAyahs: -4,
      goalMemorizedAyahs: -5,
      masteryDistribution: <HifzMasteryLevel, int>{
        HifzMasteryLevel.notAssessed: -2,
        HifzMasteryLevel.memorized: 5,
      },
      weakVerseCount: -6,
      revisionDue: -7,
      revisionOverdue: -8,
      revisionCompleted: -9,
      totalRecordings: -10,
      totalPracticeSeconds: -11,
      weeklyActivity: weeklyInput,
      monthlyActivity: monthlyInput,
      currentStreak: -12,
      bestStreak: -13,
    );

    expect([
      statistics.memorizedAyahs,
      statistics.totalMemorizedSurahs,
      statistics.totalMemorizedJuz,
      statistics.goalTotalAyahs,
      statistics.goalMemorizedAyahs,
      statistics.weakVerseCount,
      statistics.revisionDue,
      statistics.revisionOverdue,
      statistics.revisionCompleted,
      statistics.totalRecordings,
      statistics.totalPracticeSeconds,
      statistics.currentStreak,
      statistics.bestStreak,
    ], everyElement(0));
    expect(statistics.masteryDistribution, {
      HifzMasteryLevel.notAssessed: 0,
      HifzMasteryLevel.memorized: 5,
    });
    expect(statistics.weeklyActivity, {
      DateTime.utc(2026, 11, 29): 2,
      DateTime.utc(2026, 11, 30): 3,
    });
    expect(statistics.monthlyActivity, {
      DateTime.utc(2026, 11, 1): 0,
      DateTime.utc(2026, 12, 1): 4,
    });
    for (final key in statistics.weeklyActivity.keys) {
      expect(key.isUtc, isTrue);
      expect([key.hour, key.minute, key.second, key.millisecond], [0, 0, 0, 0]);
    }
    expect(
      statistics.copyWith(totalPracticeSeconds: 1000000).totalPracticeSeconds,
      1000000,
    );
  });

  test('statistics defensively copy maps and expose unmodifiable views', () {
    final masteryInput = <HifzMasteryLevel, int>{HifzMasteryLevel.memorized: 2};
    final weeklyInput = <DateTime, int>{DateTime.utc(2026, 11, 29): 3};
    final monthlyInput = <DateTime, int>{DateTime.utc(2026, 11, 1): 4};
    final statistics = HifzStatistics(
      masteryDistribution: masteryInput,
      weeklyActivity: weeklyInput,
      monthlyActivity: monthlyInput,
    );

    masteryInput.clear();
    weeklyInput.clear();
    monthlyInput.clear();
    expect(statistics.masteryDistribution, {HifzMasteryLevel.memorized: 2});
    expect(statistics.weeklyActivity, {DateTime.utc(2026, 11, 29): 3});
    expect(statistics.monthlyActivity, {DateTime.utc(2026, 11, 1): 4});
    expect(
      () => statistics.masteryDistribution[HifzMasteryLevel.mastered] = 1,
      throwsUnsupportedError,
    );
    expect(
      () => statistics.weeklyActivity[DateTime.utc(2026, 11, 30)] = 1,
      throwsUnsupportedError,
    );
    expect(
      () => statistics.monthlyActivity[DateTime.utc(2026, 12, 1)] = 1,
      throwsUnsupportedError,
    );
  });

  test('statistics equality and hashes ignore map insertion order', () {
    final first = HifzStatistics(
      memorizedAyahs: 10,
      masteryDistribution: <HifzMasteryLevel, int>{
        HifzMasteryLevel.memorized: 2,
        HifzMasteryLevel.needsRevision: 1,
      },
      weeklyActivity: <DateTime, int>{
        DateTime.utc(2026, 11, 29, 8): 2,
        DateTime.utc(2026, 11, 30, 9): 1,
      },
      monthlyActivity: <DateTime, int>{
        DateTime.utc(2026, 11, 1, 10): 3,
        DateTime.utc(2026, 12, 1, 11): 4,
      },
    );
    final second = HifzStatistics(
      memorizedAyahs: 10,
      masteryDistribution: <HifzMasteryLevel, int>{
        HifzMasteryLevel.needsRevision: 1,
        HifzMasteryLevel.memorized: 2,
      },
      weeklyActivity: <DateTime, int>{
        DateTime.utc(2026, 11, 30): 1,
        DateTime.utc(2026, 11, 29): 2,
      },
      monthlyActivity: <DateTime, int>{
        DateTime.utc(2026, 12, 1): 4,
        DateTime.utc(2026, 11, 1): 3,
      },
    );
    final differentActivity = second.copyWith(
      weeklyActivity: <DateTime, int>{
        DateTime.utc(2026, 11, 29): 2,
        DateTime.utc(2026, 11, 30): 2,
      },
    );
    final differentMetric = second.copyWith(memorizedAyahs: 11);

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(differentActivity, isNot(second));
    expect(differentMetric, isNot(second));
    expect(second.copyWith(), second);
  });
}

const _surah112 = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 4),
);
const _surah1 = QuranRange(
  start: QuranRef(surah: 1, ayah: 1),
  end: QuranRef(surah: 1, ayah: 7),
);
