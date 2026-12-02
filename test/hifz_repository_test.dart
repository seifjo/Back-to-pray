import 'dart:async';

import 'package:back_to_prayer/features/hifz/data/hifz_repository.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_practice.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_profile.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_recitation.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_reminders.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_revision.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// SharedPreferences' test initializer now installs an in-memory platform store.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart'
    as shared_preferences;

/// Keeps the mandated MethodChannel-style tests compatible with the current
/// SharedPreferences platform-interface implementation.
class SharedPreferences {
  static void setMockInitialValues(Map<String, dynamic> values) {
    shared_preferences.SharedPreferences.setMockInitialValues(
      Map<String, Object>.from(values),
    );
    final backend = SharedPreferencesStorePlatform.instance;
    SharedPreferencesStorePlatform.instance = _MethodChannelBridge(backend);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_preferencesChannel, (_) async => true);
  }

  static Future<shared_preferences.SharedPreferences> getInstance() =>
      shared_preferences.SharedPreferences.getInstance();
}

const _preferencesChannel = MethodChannel(
  'plugins.flutter.io/shared_preferences',
);

class _MethodChannelBridge extends SharedPreferencesStorePlatform {
  _MethodChannelBridge(this._backend);

  final SharedPreferencesStorePlatform _backend;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    final accepted = await _preferencesChannel.invokeMethod<bool>(
      'set$valueType',
      {'key': _channelKey(key), 'value': value},
    );
    if (accepted != true) return false;
    return _backend.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) async {
    final accepted = await _preferencesChannel.invokeMethod<bool>('remove', {
      'key': _channelKey(key),
    });
    if (accepted != true) return false;
    return _backend.remove(key);
  }

  @override
  Future<Map<String, Object>> getAll() => _backend.getAll();

  @override
  Future<bool> clear() => _backend.clear();

  String _channelKey(String key) =>
      key.startsWith('flutter.') ? key.substring('flutter.'.length) : key;
}

/// Models a platform store whose in-memory read model accepts a mutation even
/// when the platform reports failure, as Android SharedPreferences can do.
class _PessimisticSharedPreferencesStore
    extends SharedPreferencesStorePlatform {
  _PessimisticSharedPreferencesStore(Map<String, Object> initialValues)
    : _data = Map<String, Object>.from(initialValues);

  final Map<String, Object> _data;
  String? _rejectedMethod;
  bool _throwOnRejectedMutation = false;
  bool failReload = false;
  int mutationCalls = 0;

  void rejectNextMutation(String method, {bool throws = false}) {
    _rejectedMethod = method;
    _throwOnRejectedMutation = throws;
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    _data[key] = value;
    mutationCalls++;
    if (valueType == 'String' && _rejectedMethod == 'setString') {
      _rejectedMethod = null;
      if (_throwOnRejectedMutation) {
        throw PlatformException(code: 'mutation_failed');
      }
      return false;
    }
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    _data.remove(key);
    mutationCalls++;
    if (_rejectedMethod == 'remove') {
      _rejectedMethod = null;
      if (_throwOnRejectedMutation) {
        throw PlatformException(code: 'mutation_failed');
      }
      return false;
    }
    return true;
  }

  @override
  Future<Map<String, Object>> getAll() async {
    if (failReload) {
      throw PlatformException(code: 'reload_failed');
    }
    return Map<String, Object>.from(_data);
  }

  @override
  Future<bool> clear() async {
    _data.clear();
    return true;
  }
}

Future<_PessimisticSharedPreferencesStore> _installPessimisticStore(
  String? previousRaw,
) async {
  SharedPreferences.setMockInitialValues({
    if (previousRaw != null) _storageKey: previousRaw,
  });
  final store = _PessimisticSharedPreferencesStore({
    if (previousRaw != null) 'flutter.$_storageKey': previousRaw,
  });
  SharedPreferencesStorePlatform.instance = store;
  await SharedPreferences.getInstance();
  return store;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // dart format off
  test('missing state returns current-schema defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.profile, isNull);
    expect(state.preferences.dailyMinutes, 20);
  });

  test('save and load preserve historical records', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    await repository.save(state.copyWith(profile: const HifzProfile(
      displayName: 'Saif',
      level: HifzMemorizationLevel.surahs,
      onboardingCompleted: true,
    )));
    final restored = await repository.load();
    expect(restored.profile?.displayName, 'Saif');
  });

  test('serialized saves preserve invocation order without lost updates', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = HifzRepository();
    final state = await repository.load();
    await Future.wait([
      for (var i = 0; i < 10; i++)
        repository.save(state.copyWith(profile: HifzProfile(
          displayName: 'user-$i', level: HifzMemorizationLevel.beginner,
          onboardingCompleted: false,
        ))),
    ]);
    expect((await repository.load()).profile?.displayName, 'user-9');
  });

  test('failed write surfaces storage error and preserves previous raw data', () async {
    const key = 'alnoor_hifz_state_v1';
    SharedPreferences.setMockInitialValues({key: '{"schemaVersion":1}'});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setString') throw PlatformException(code: 'write_failed');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = HifzRepository();
    final state = await repository.load();
    await expectLater(
      repository.save(state.copyWith(profile: const HifzProfile(
        displayName: 'Saif', level: HifzMemorizationLevel.beginner,
        onboardingCompleted: true,
      ))),
      throwsA(isA<HifzStorageException>()),
    );
    expect((await SharedPreferences.getInstance()).getString(key), '{"schemaVersion":1}');
  });

  test('corrupt state throws a visible storage exception', () async {
    SharedPreferences.setMockInitialValues({'alnoor_hifz_state_v1': '{bad json'});
    final repository = HifzRepository();
    await expectLater(repository.load(), throwsA(isA<HifzStorageException>()));
  });

  test('unknown fields are ignored without losing known data', () async {
    SharedPreferences.setMockInitialValues({
      'alnoor_hifz_state_v1': '{"schemaVersion":1,"futureField":true}',
    });
    final state = await HifzRepository().load();
    expect(state.schemaVersion, HifzState.currentSchemaVersion);
    expect(state.profile, isNull);
  });
  // dart format on

  test('missing and wrongly typed schema versions default to current', () {
    final malformedDocuments = <Map<String, dynamic>>[
      {},
      {'schemaVersion': null},
      {'schemaVersion': '1'},
      {'schemaVersion': 1.0},
    ];

    for (final document in malformedDocuments) {
      expect(
        HifzState.migrate(document).schemaVersion,
        HifzState.currentSchemaVersion,
      );
    }
  });

  test('future schema fails visibly and raw data is not overwritten', () async {
    const raw =
        '{"schemaVersion":${HifzState.currentSchemaVersion + 1},'
        '"profile":{"displayName":"future"}}';
    SharedPreferences.setMockInitialValues({_storageKey: raw});
    final preferences = await SharedPreferences.getInstance();

    expect(
      () => HifzState.migrate({
        'schemaVersion': HifzState.currentSchemaVersion + 1,
      }),
      throwsFormatException,
    );
    await expectLater(
      HifzRepository().load(),
      throwsA(
        isA<HifzStorageException>().having(
          (error) => error.cause,
          'cause',
          isA<FormatException>(),
        ),
      ),
    );
    expect(preferences.getString(_storageKey), raw);
  });

  test('future-version save is rejected before mutating preferences', () async {
    const previousRaw =
        '{"schemaVersion":1,"profile":{"displayName":"before",'
        '"level":"surahs","onboardingCompleted":true}}';
    SharedPreferences.setMockInitialValues({_storageKey: previousRaw});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var mutations = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setString') mutations++;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = HifzRepository();

    await expectLater(
      repository.save(
        HifzState(
          schemaVersion: HifzState.currentSchemaVersion + 1,
          profile: _profile('future'),
        ),
      ),
      throwsA(isA<HifzStorageException>()),
    );

    expect(mutations, 0);
    expect(
      (await SharedPreferences.getInstance()).getString(_storageKey),
      previousRaw,
    );
    expect((await repository.load()).profile?.displayName, 'before');
  });

  test(
    'non-object JSON is surfaced without replacing the raw document',
    () async {
      const raw = '[]';
      SharedPreferences.setMockInitialValues({_storageKey: raw});
      final preferences = await SharedPreferences.getInstance();

      await expectLater(
        HifzRepository().load(),
        throwsA(isA<HifzStorageException>()),
      );
      expect(preferences.getString(_storageKey), raw);
    },
  );

  test(
    'state roundtrips every persisted collection with value equality',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = HifzRepository();
      final state = _populatedState();

      await repository.save(state);
      final restored = await repository.load();

      expect(restored, state);
      expect(restored.hashCode, state.hashCode);
      expect(restored.toJson(), state.toJson());
    },
  );

  test(
    'schema two migrates recognition uncertainty and initializes practice sessions',
    () {
      final document = _populatedState().toJson()
        ..['schemaVersion'] = 2
        ..remove('practiceSessions');

      final state = HifzState.migrate(document);

      expect(state.schemaVersion, HifzState.currentSchemaVersion);
      expect(state.recognitionResults.single.uncertainRanges, [_surah112]);
      expect(state.practiceSessions, isEmpty);
    },
  );

  test(
    'malformed optional records skip only bad entries and preserve order',
    () {
      final validPlan = _plan(
        'plan-valid',
        tasks: [_task('nested-valid')],
      ).toJson();
      final mixedPlan = _plan('plan-mixed').toJson();
      mixedPlan['tasks'] = [
        _task('nested-first').toJson(),
        {'id': 'bad-nested-task', 'range': {}},
        'not-a-map',
        _task('nested-last').toJson(),
      ];
      final absoluteRecording = _recording('bad-recording').toJson();
      absoluteRecording['relativePath'] = r'C:\private\rec.m4a';

      final state = HifzState.migrate({
        'schemaVersion': 1,
        'profile': 'not-a-map',
        'goal': 42,
        'preferences': 'not-a-map',
        'selections': [],
        'reminders': false,
        'plans': [null, validPlan, mixedPlan, 'not-a-map'],
        'tasks': [
          _task('task-first').toJson(),
          {'id': 'bad-task', 'range': {}},
          7,
          _task('task-last').toJson(),
        ],
        'segments': [
          _segment('segment-first').toJson(),
          null,
          _segment('segment-last').toJson(),
        ],
        'mastery': [
          _mastery(notes: 'first').toJson(),
          'not-a-map',
          _mastery(notes: 'last').toJson(),
        ],
        'recordings': [
          _recording('recording-first').toJson(),
          absoluteRecording,
          false,
          _recording('recording-last').toJson(),
        ],
        'recognitionResults': [
          _recognition('recognition-first').toJson(),
          null,
          _recognition('recognition-last').toJson(),
        ],
        'evaluations': [
          _evaluation('evaluation-first').toJson(),
          'not-a-map',
          _evaluation('evaluation-last').toJson(),
        ],
        'revisionSchedules': [
          _schedule('schedule-first').toJson(),
          null,
          _schedule('schedule-last').toJson(),
        ],
        'revisionSessions': [
          _session('session-first').toJson(),
          9,
          _session('session-last').toJson(),
        ],
      });

      expect(state.profile, isNull);
      expect(state.goal, isNull);
      expect(state.preferences, const HifzPreferences());
      expect(state.selections, const MemorizationSelections());
      expect(state.reminders, const HifzReminderPreferences());
      expect(state.plans.map((plan) => plan.id), ['plan-valid', 'plan-mixed']);
      expect(state.plans.last.tasks.map((task) => task.id), [
        'nested-first',
        'nested-last',
      ]);
      expect(state.tasks.map((task) => task.id), ['task-first', 'task-last']);
      expect(state.segments.map((segment) => segment.id), [
        'segment-first',
        'segment-last',
      ]);
      expect(state.mastery.map((mastery) => mastery.notes), ['first', 'last']);
      expect(state.recordings.map((recording) => recording.id), [
        'recording-first',
        'recording-last',
      ]);
      expect(state.recognitionResults.map((result) => result.id), [
        'recognition-first',
        'recognition-last',
      ]);
      expect(state.evaluations.map((evaluation) => evaluation.id), [
        'evaluation-first',
        'evaluation-last',
      ]);
      expect(state.revisionSchedules.map((schedule) => schedule.id), [
        'schedule-first',
        'schedule-last',
      ]);
      expect(state.revisionSessions.map((session) => session.id), [
        'session-first',
        'session-last',
      ]);
    },
  );

  test(
    'malformed practice timestamps are skipped without losing valid records',
    () {
      final state = HifzState.migrate({
        'schemaVersion': 3,
        'practiceSessions': [
          {
            'id': 'bad-started-at',
            'startedAt': 42,
            'endedAt': '2026-11-29T00:05:00.000Z',
          },
          {
            'id': 'bad-ended-at',
            'startedAt': '2026-11-29T00:00:00.000Z',
            'endedAt': false,
          },
          _practiceSession('practice-valid').toJson(),
        ],
      });

      expect(state.practiceSessions.map((session) => session.id), [
        'practice-valid',
      ]);
    },
  );

  test('state copyWith clears nullable fields and copies every list', () {
    final inputPlans = [_plan('plan')];
    final inputTasks = [_task('task')];
    final inputSegments = [_segment('segment')];
    final inputMastery = [_mastery()];
    final inputRecordings = [_recording('recording')];
    final inputRecognition = [_recognition('recognition')];
    final inputEvaluations = [_evaluation('evaluation')];
    final inputSchedules = [_schedule('schedule')];
    final inputSessions = [_session('session')];
    final inputPractice = [_practiceSession('practice')];
    final state = HifzState(
      profile: _profile('Saif'),
      goal: const HifzGoal(id: 'goal', targetRanges: [_surah112]),
      plans: inputPlans,
      tasks: inputTasks,
      segments: inputSegments,
      mastery: inputMastery,
      recordings: inputRecordings,
      recognitionResults: inputRecognition,
      evaluations: inputEvaluations,
      revisionSchedules: inputSchedules,
      revisionSessions: inputSessions,
      practiceSessions: inputPractice,
    );

    final inputLists = <List<Object?>>[
      inputPlans,
      inputTasks,
      inputSegments,
      inputMastery,
      inputRecordings,
      inputRecognition,
      inputEvaluations,
      inputSchedules,
      inputSessions,
      inputPractice,
    ];
    for (final list in inputLists) {
      list.clear();
    }

    expect(state.plans.single.id, 'plan');
    expect(state.tasks.single.id, 'task');
    expect(state.segments.single.id, 'segment');
    expect(state.mastery, hasLength(1));
    expect(state.recordings.single.id, 'recording');
    expect(state.recognitionResults.single.id, 'recognition');
    expect(state.evaluations.single.id, 'evaluation');
    expect(state.revisionSchedules.single.id, 'schedule');
    expect(state.revisionSessions.single.id, 'session');
    expect(state.practiceSessions.single.id, 'practice');

    final mutations = <void Function()>[
      () => state.plans.add(_plan('blocked')),
      () => state.tasks.add(_task('blocked')),
      () => state.segments.add(_segment('blocked')),
      () => state.mastery.add(_mastery()),
      () => state.recordings.add(_recording('blocked')),
      () => state.recognitionResults.add(_recognition('blocked')),
      () => state.evaluations.add(_evaluation('blocked')),
      () => state.revisionSchedules.add(_schedule('blocked')),
      () => state.revisionSessions.add(_session('blocked')),
      () => state.practiceSessions.add(_practiceSession('blocked')),
    ];
    for (final mutation in mutations) {
      expect(mutation, throwsUnsupportedError);
    }

    final replacementPlans = [_plan('copied-plan')];
    final replacementTasks = [_task('copied-task')];
    final replacementSegments = [_segment('copied-segment')];
    final replacementMastery = [_mastery(notes: 'copied')];
    final replacementRecordings = [_recording('copied-recording')];
    final replacementRecognition = [_recognition('copied-recognition')];
    final replacementEvaluations = [_evaluation('copied-evaluation')];
    final replacementSchedules = [_schedule('copied-schedule')];
    final replacementSessions = [_session('copied-session')];
    final replacementPractice = [_practiceSession('copied-practice')];
    final copied = state.copyWith(
      profile: null,
      goal: null,
      plans: replacementPlans,
      tasks: replacementTasks,
      segments: replacementSegments,
      mastery: replacementMastery,
      recordings: replacementRecordings,
      recognitionResults: replacementRecognition,
      evaluations: replacementEvaluations,
      revisionSchedules: replacementSchedules,
      revisionSessions: replacementSessions,
      practiceSessions: replacementPractice,
    );
    final replacementLists = <List<Object?>>[
      replacementPlans,
      replacementTasks,
      replacementSegments,
      replacementMastery,
      replacementRecordings,
      replacementRecognition,
      replacementEvaluations,
      replacementSchedules,
      replacementSessions,
      replacementPractice,
    ];
    for (final list in replacementLists) {
      list.clear();
    }

    expect(copied.profile, isNull);
    expect(copied.goal, isNull);
    expect(copied.plans.single.id, 'copied-plan');
    expect(copied.tasks.single.id, 'copied-task');
    expect(copied.segments.single.id, 'copied-segment');
    expect(copied.mastery.single.notes, 'copied');
    expect(copied.recordings.single.id, 'copied-recording');
    expect(copied.recognitionResults.single.id, 'copied-recognition');
    expect(copied.evaluations.single.id, 'copied-evaluation');
    expect(copied.revisionSchedules.single.id, 'copied-schedule');
    expect(copied.revisionSessions.single.id, 'copied-session');
    expect(copied.practiceSessions.single.id, 'copied-practice');
    expect(state.profile, _profile('Saif'));
    expect(state.goal?.id, 'goal');
    expect(state.copyWith(), state);
    expect(state.copyWith().hashCode, state.hashCode);
  });

  test('state detaches nested values from caller-owned lists', () {
    final goalRanges = [_surah112];
    final studyDays = [1, 3, 5];
    final memorized = [_surah112];
    final reviseFirst = [_surah1];
    final activeDays = [1, 3, 5];
    final state = HifzState(
      goal: HifzGoal(id: 'goal', targetRanges: goalRanges),
      preferences: HifzPreferences(studyDays: studyDays),
      selections: MemorizationSelections(
        memorized: memorized,
        reviseFirst: reviseFirst,
      ),
      reminders: HifzReminderPreferences(activeDays: activeDays),
    );
    final originalJson = state.toJson();
    final originalHashCode = state.hashCode;

    goalRanges.clear();
    studyDays.clear();
    memorized.clear();
    reviseFirst.clear();
    activeDays.clear();

    expect(state.goal?.targetRanges, [_surah112]);
    expect(state.preferences.studyDays, [1, 3, 5]);
    expect(state.selections.memorized, [_surah112]);
    expect(state.selections.reviseFirst, [_surah1]);
    expect(state.reminders.activeDays, [1, 3, 5]);
    expect(state.toJson(), originalJson);
    expect(state.hashCode, originalHashCode);
  });

  test('save snapshots nested values before caller lists mutate', () async {
    SharedPreferences.setMockInitialValues({});
    final goalRanges = [_surah112];
    final studyDays = [1, 3, 5];
    final memorized = [_surah112];
    final reviseFirst = [_surah1];
    final activeDays = [1, 3, 5];
    final state = HifzState(
      goal: HifzGoal(id: 'goal', targetRanges: goalRanges),
      preferences: HifzPreferences(studyDays: studyDays),
      selections: MemorizationSelections(
        memorized: memorized,
        reviseFirst: reviseFirst,
      ),
      reminders: HifzReminderPreferences(activeDays: activeDays),
    );
    final repository = HifzRepository();

    final saveFuture = repository.save(state);
    goalRanges.clear();
    studyDays.clear();
    memorized.clear();
    reviseFirst.clear();
    activeDays.clear();
    await saveFuture;

    final restored = await repository.load();
    expect(restored.goal?.targetRanges, [_surah112]);
    expect(restored.preferences.studyDays, [1, 3, 5]);
    expect(restored.selections.memorized, [_surah112]);
    expect(restored.selections.reviseFirst, [_surah1]);
    expect(restored.reminders.activeDays, [1, 3, 5]);
  });

  test('a rejected save does not poison later queued operations', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var failNextWrite = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setString') {
        if (failNextWrite) {
          failNextWrite = false;
          throw PlatformException(code: 'write_failed');
        }
        return true;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = HifzRepository();

    final failedSave = repository.save(HifzState(profile: _profile('failed')));
    final recoveredSave = repository.save(
      HifzState(profile: _profile('recovered')),
    );

    await expectLater(failedSave, throwsA(isA<HifzStorageException>()));
    await recoveredSave;
    expect((await repository.load()).profile?.displayName, 'recovered');
  });

  test('load waits for previously invoked queued operations', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final writeStarted = Completer<void>();
    final writeGate = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setString') {
        writeStarted.complete();
        await writeGate.future;
        return true;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    addTearDown(() {
      if (!writeGate.isCompleted) writeGate.complete();
    });
    var factoryCalls = 0;
    final repository = HifzRepository(
      preferencesFactory: () {
        factoryCalls++;
        return SharedPreferences.getInstance();
      },
    );

    final saveFuture = repository.save(HifzState(profile: _profile('queued')));
    final loadFuture = repository.load();
    var loadCompleted = false;
    final observedLoad = loadFuture.then((state) {
      loadCompleted = true;
      return state;
    });

    await writeStarted.future;
    expect(factoryCalls, 1);
    expect(loadCompleted, isFalse);
    writeGate.complete();
    await saveFuture;
    expect((await observedLoad).profile?.displayName, 'queued');
    expect(factoryCalls, 2);
  });

  test('clear removes only the exact Hifz key', () async {
    SharedPreferences.setMockInitialValues({
      _storageKey: '{"schemaVersion":1}',
      'unrelated': 'keep',
      'alnoor_hifz_state_v2': 'keep-versioned',
    });
    final preferences = await SharedPreferences.getInstance();

    await HifzRepository().clear();

    expect(preferences.getString(_storageKey), isNull);
    expect(preferences.getString('unrelated'), 'keep');
    expect(preferences.getString('alnoor_hifz_state_v2'), 'keep-versioned');
  });

  test('clear is serialized before a later save', () async {
    SharedPreferences.setMockInitialValues({'unrelated': 'keep'});
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final removeStarted = Completer<void>();
    final removeGate = Completer<void>();
    final operations = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      operations.add(call.method);
      if (call.method == 'remove') {
        expect(call.arguments['key'], _storageKey);
        removeStarted.complete();
        await removeGate.future;
        return true;
      }
      if (call.method == 'setString') return true;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    addTearDown(() {
      if (!removeGate.isCompleted) removeGate.complete();
    });
    var factoryCalls = 0;
    final repository = HifzRepository(
      preferencesFactory: () {
        factoryCalls++;
        return SharedPreferences.getInstance();
      },
    );

    final clearFuture = repository.clear();
    final saveFuture = repository.save(
      HifzState(profile: _profile('after-clear')),
    );

    await removeStarted.future;
    expect(factoryCalls, 1);
    expect(operations, ['remove']);
    removeGate.complete();
    await clearFuture;
    await saveFuture;

    expect(operations, ['remove', 'setString']);
    expect((await repository.load()).profile?.displayName, 'after-clear');
    expect(
      (await SharedPreferences.getInstance()).getString('unrelated'),
      'keep',
    );
  });

  test('false setString and remove results are storage exceptions', () async {
    SharedPreferences.setMockInitialValues({
      _storageKey: '{"schemaVersion":1}',
    });
    await SharedPreferences.getInstance();
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var rejectedMethod = 'setString';
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == rejectedMethod) return false;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = HifzRepository();

    await expectLater(
      repository.save(HifzState(profile: _profile('rejected'))),
      throwsA(isA<HifzStorageException>()),
    );
    rejectedMethod = 'remove';
    await expectLater(repository.clear(), throwsA(isA<HifzStorageException>()));
  });

  const previousRawWithProfile =
      '{"schemaVersion":1,"profile":{"displayName":"before",'
      '"level":"surahs","onboardingCompleted":true}}';
  for (final operation in ['save', 'clear']) {
    for (final throwsFailure in [false, true]) {
      test(
        'unverified $operation failure (${throwsFailure ? 'throws' : 'false'}) '
        'makes the repository unavailable',
        () async {
          final previousRaw = operation == 'save'
              ? null
              : previousRawWithProfile;
          final store = await _installPessimisticStore(previousRaw);
          final preferences = await SharedPreferences.getInstance();
          var factoryCalls = 0;
          final repository = HifzRepository(
            preferencesFactory: () {
              factoryCalls++;
              return SharedPreferences.getInstance();
            },
          );
          expect(
            (await repository.load()).profile?.displayName,
            operation == 'save' ? null : 'before',
          );
          store.rejectNextMutation(
            operation == 'save' ? 'setString' : 'remove',
            throws: throwsFailure,
          );

          final expectedFailure = throwsFailure
              ? throwsA(
                  isA<HifzStorageException>().having(
                    (error) => error.cause,
                    'cause',
                    isA<PlatformException>().having(
                      (error) => error.code,
                      'code',
                      'mutation_failed',
                    ),
                  ),
                )
              : throwsA(isA<HifzStorageException>());
          if (operation == 'save') {
            await expectLater(
              repository.save(HifzState(profile: _profile('attempted'))),
              expectedFailure,
            );
            expect(preferences.getString(_storageKey), isNotNull);
          } else {
            await expectLater(repository.clear(), expectedFailure);
            expect(preferences.getString(_storageKey), isNull);
          }
          final mutationCallsAfterFailure = store.mutationCalls;

          await expectLater(
            repository.load(),
            throwsA(isA<HifzStorageException>()),
          );
          await expectLater(
            repository.save(HifzState(profile: _profile('after'))),
            throwsA(isA<HifzStorageException>()),
          );
          await expectLater(
            repository.clear(),
            throwsA(isA<HifzStorageException>()),
          );
          expect(factoryCalls, 2);
          expect(store.mutationCalls, mutationCallsAfterFailure);
        },
      );
    }

    test('failed $operation with failed reload preserves the mutation error '
        'and makes the repository unavailable', () async {
      final previousRaw = operation == 'save' ? null : previousRawWithProfile;
      final store = await _installPessimisticStore(previousRaw);
      final preferences = await SharedPreferences.getInstance();
      store.failReload = true;
      store.rejectNextMutation(
        operation == 'save' ? 'setString' : 'remove',
        throws: true,
      );
      final repository = HifzRepository();
      final expectedFailure = throwsA(
        isA<HifzStorageException>().having(
          (error) => error.cause,
          'cause',
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'mutation_failed',
          ),
        ),
      );

      if (operation == 'save') {
        await expectLater(
          repository.save(HifzState(profile: _profile('attempted'))),
          expectedFailure,
        );
        expect(preferences.getString(_storageKey), isNotNull);
      } else {
        await expectLater(repository.clear(), expectedFailure);
        expect(preferences.getString(_storageKey), isNull);
      }
      final mutationCallsAfterFailure = store.mutationCalls;

      await expectLater(
        repository.load(),
        throwsA(isA<HifzStorageException>()),
      );
      await expectLater(
        repository.save(HifzState(profile: _profile('after'))),
        throwsA(isA<HifzStorageException>()),
      );
      await expectLater(
        repository.clear(),
        throwsA(isA<HifzStorageException>()),
      );
      expect(store.mutationCalls, mutationCallsAfterFailure);
    });
  }

  test(
    'preference factory failures are wrapped and later calls recover',
    () async {
      SharedPreferences.setMockInitialValues({});
      var factoryCalls = 0;
      final repository = HifzRepository(
        preferencesFactory: () {
          factoryCalls++;
          if (factoryCalls == 1) throw StateError('factory failed');
          return SharedPreferences.getInstance();
        },
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<HifzStorageException>().having(
            (error) => error.cause,
            'cause',
            isA<StateError>(),
          ),
        ),
      );
      expect(
        (await repository.load()).schemaVersion,
        HifzState.currentSchemaVersion,
      );
      expect(factoryCalls, 2);
    },
  );

  test(
    'custom storage key isolates reads and writes from the default key',
    () async {
      const customKey = 'test_hifz_state';
      const defaultRaw = '{"schemaVersion":1}';
      SharedPreferences.setMockInitialValues({_storageKey: defaultRaw});
      final repository = HifzRepository(storageKey: customKey);

      expect((await repository.load()).profile, isNull);
      await repository.save(HifzState(profile: _profile('custom')));
      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getString(_storageKey), defaultRaw);
      expect(preferences.getString(customKey), isNotNull);
      expect((await repository.load()).profile?.displayName, 'custom');
    },
  );
}

const _storageKey = 'alnoor_hifz_state_v1';
final _date = DateTime.utc(2026, 11, 29);
const _surah112 = QuranRange(
  start: QuranRef(surah: 112, ayah: 1),
  end: QuranRef(surah: 112, ayah: 4),
);
const _surah1 = QuranRange(
  start: QuranRef(surah: 1, ayah: 1),
  end: QuranRef(surah: 1, ayah: 7),
);

HifzProfile _profile(String displayName) {
  return HifzProfile(
    displayName: displayName,
    level: HifzMemorizationLevel.surahs,
    onboardingCompleted: true,
  );
}

HifzDailyTask _task(String id) {
  return HifzDailyTask(
    id: id,
    planId: 'plan-1',
    date: _date,
    type: HifzTaskType.newMemorization,
    range: _surah112,
    estimatedSeconds: 240,
    status: HifzTaskStatus.pending,
  );
}

HifzPlan _plan(String id, {List<HifzDailyTask> tasks = const []}) {
  return HifzPlan(
    id: id,
    version: 1,
    generatedAt: _date,
    startDate: _date,
    dailyMinutes: 20,
    tasks: tasks,
  );
}

MemorizationSegment _segment(String id) {
  return MemorizationSegment(
    id: id,
    range: _surah112,
    status: HifzMasteryLevel.memorized,
    createdAt: _date,
    source: 'goal',
  );
}

VerseMastery _mastery({String notes = 'Review'}) {
  return VerseMastery(
    ref: const QuranRef(surah: 112, ayah: 1),
    level: HifzMasteryLevel.needsRevision,
    successfulAttempts: 2,
    revisionAttempts: 1,
    lastEvaluation: HifzEvaluation.needsRevision,
    notes: notes,
  );
}

RecitationRecording _recording(String id) {
  return RecitationRecording(
    id: id,
    surah: 112,
    startAyah: 1,
    endAyah: 4,
    durationMs: 12000,
    createdAt: _date,
    relativePath: 'recordings/$id.m4a',
    evaluationStatus: HifzRecognitionStatus.unavailable,
  );
}

SpeechRecognitionResult _recognition(String id) {
  return SpeechRecognitionResult(
    id: id,
    recordingId: 'recording-1',
    engine: 'test-engine',
    status: HifzRecognitionStatus.completed,
    transcript: 'fixture transcript',
    uncertainRanges: [_surah112],
    createdAt: _date,
  );
}

MemorizationEvaluation _evaluation(String id) {
  return MemorizationEvaluation(
    id: id,
    recordingId: 'recording-1',
    range: _surah112,
    userEvaluation: HifzEvaluation.needsRevision,
    createdAt: _date,
  );
}

RevisionSchedule _schedule(String id) {
  return RevisionSchedule(
    id: id,
    range: _surah112,
    intervalDays: 3,
    nextDueDate: _date,
  );
}

RevisionSession _session(String id) {
  return RevisionSession(
    id: id,
    date: _date,
    range: _surah112,
    completed: 1,
    total: 2,
    completedTaskIds: ['task-1'],
  );
}

HifzPracticeSession _practiceSession(String id) {
  return HifzPracticeSession(
    id: id,
    startedAt: _date,
    endedAt: _date.add(const Duration(minutes: 5)),
    activeSeconds: 300,
    taskId: 'task-1',
  );
}

HifzState _populatedState() {
  final task = _task('task-1');
  return HifzState(
    profile: _profile('Saif'),
    goal: HifzGoal(
      id: 'goal-1',
      type: HifzGoalType.surah,
      targetRanges: [_surah112],
      targetDate: _date,
    ),
    preferences: const HifzPreferences(
      dailyMinutes: 30,
      studyDays: [1, 3, 5],
      studyTimeMinutes: 120,
      separateSessions: true,
      portionMode: HifzPortionMode.group,
      groupSize: 4,
      reciterId: 'reciter-1',
      repetitions: 5,
    ),
    selections: const MemorizationSelections(
      memorized: [_surah112],
      reviseFirst: [_surah1],
    ),
    plans: [
      _plan('plan-1', tasks: [task]),
    ],
    tasks: [task],
    segments: [_segment('segment-1')],
    mastery: [_mastery()],
    recordings: [_recording('recording-1')],
    recognitionResults: [_recognition('recognition-1')],
    evaluations: [_evaluation('evaluation-1')],
    revisionSchedules: [_schedule('schedule-1')],
    revisionSessions: [_session('session-1')],
    practiceSessions: [_practiceSession('practice-1')],
    reminders: const HifzReminderPreferences(
      memorizationEnabled: true,
      revisionEnabled: true,
      memorizationTimeMinutes: 60,
      revisionTimeMinutes: 120,
      activeDays: [1, 3, 5],
      quietStartMinutes: 1320,
      quietEndMinutes: 420,
    ),
  );
}
