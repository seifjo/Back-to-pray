import 'package:flutter/foundation.dart';

import '../core/services/islamic_quiz_bank_loader.dart';
import '../core/services/islamic_quiz_store.dart';
import '../data/islamic_quiz_catalog.dart';
import '../models/islamic_quiz.dart';

class IslamicQuizProvider extends ChangeNotifier {
  IslamicQuizProvider({
    IslamicQuizStore? store,
    IslamicQuizBankLoader? bankLoader,
    DateTime Function()? clock,
  })  : _store = store ?? IslamicQuizStore(),
        _bankLoader = bankLoader ?? IslamicQuizBankLoader(),
        _clock = clock ?? DateTime.now;

  final IslamicQuizStore _store;
  final IslamicQuizBankLoader _bankLoader;
  final DateTime Function() _clock;

  bool _loading = true;
  String? _error;
  QuizDifficulty _selectedDifficulty = QuizDifficulty.beginner;
  bool _adaptiveEnabled = true;
  QuizSession? _session;
  int? _pendingSelection;
  bool _revealed = false;
  List<QuizHistoryEntry> _history = const [];
  Set<String> _incorrectIds = {};
  Set<String> _correctIds = {};
  Set<String> _topicsReviewed = {};
  Set<String> _recentQuestionIds = {};
  int _lifetimeCorrect = 0;
  int _lifetimeAnswered = 0;
  int _personalBestCorrect = 0;
  int _streakCorrect = 0;

  bool get loading => _loading;
  String? get error => _error;
  QuizDifficulty get selectedDifficulty => _selectedDifficulty;
  bool get adaptiveEnabled => _adaptiveEnabled;
  QuizSession? get session => _session;
  int? get pendingSelection => _pendingSelection;
  bool get revealed => _revealed;
  List<QuizHistoryEntry> get history => _history;
  Set<String> get incorrectIds => _incorrectIds;
  Set<String> get correctIds => _correctIds;
  Set<String> get topicsReviewed => _topicsReviewed;
  int get lifetimeCorrect => _lifetimeCorrect;
  int get lifetimeAnswered => _lifetimeAnswered;
  int get personalBestCorrect => _personalBestCorrect;
  int get streakCorrect => _streakCorrect;
  String get attributionEn => IslamicQuizCatalog.attributionEn;
  String get attributionAr => IslamicQuizCatalog.attributionAr;
  List<QuizTopicInfo> get topics => IslamicQuizCatalog.topics;
  int get bankSize => IslamicQuizCatalog.all.length;

  int get incorrectCount => _incorrectIds.length;

  double get lifetimeAccuracy =>
      _lifetimeAnswered == 0 ? 0 : _lifetimeCorrect / _lifetimeAnswered;

  QuizQuestion? get currentQuestion {
    final id = _session?.currentQuestionId;
    if (id == null) return null;
    return IslamicQuizCatalog.byId(id);
  }

  bool get hasActiveIncompleteSession =>
      _session != null && !_session!.isComplete;

  bool get canRetryIncorrect => _incorrectIds.isNotEmpty;

  bool get canRevise => _correctIds.isNotEmpty || _incorrectIds.isNotEmpty;

  Future<void> initialize() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final bank = await _bankLoader.load();
      if (bank.isEmpty) {
        throw StateError('Quiz catalog is empty');
      }
      for (final q in bank) {
        if (q.optionsEn.length < 2 ||
            q.optionsEn.length != q.optionsAr.length) {
          throw StateError('Question ${q.id} has invalid options');
        }
        if (q.correctIndex < 0 || q.correctIndex >= q.optionsEn.length) {
          throw StateError('Question ${q.id} has invalid correctIndex');
        }
        if (q.sourceEn.trim().isEmpty || q.sourceAr.trim().isEmpty) {
          throw StateError('Question ${q.id} missing source');
        }
      }
      IslamicQuizCatalog.replaceBank(bank);
      _session = await _store.loadActiveSession();
      _history = await _store.loadHistory();
      _incorrectIds = await _store.loadIncorrectIds();
      _correctIds = await _store.loadCorrectIds();
      _topicsReviewed = await _store.loadTopicsReviewed();
      _lifetimeCorrect = await _store.loadLifetimeCorrect();
      _lifetimeAnswered = await _store.loadLifetimeAnswered();
      _personalBestCorrect = _history.fold<int>(
        0,
        (best, e) => e.correct > best ? e.correct : best,
      );
      _pendingSelection = null;
      _revealed = false;
      _recomputeAdaptiveDifficulty();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setDifficulty(QuizDifficulty difficulty) {
    _selectedDifficulty = difficulty;
    _adaptiveEnabled = false;
    notifyListeners();
  }

  void setAdaptiveEnabled(bool enabled) {
    _adaptiveEnabled = enabled;
    if (enabled) _recomputeAdaptiveDifficulty();
    notifyListeners();
  }

  void _recomputeAdaptiveDifficulty() {
    if (!_adaptiveEnabled) return;
    final recent = _history.take(5).toList();
    if (recent.isEmpty) {
      _selectedDifficulty = QuizDifficulty.beginner;
      return;
    }
    final totalQ = recent.fold<int>(0, (s, e) => s + e.total);
    final totalC = recent.fold<int>(0, (s, e) => s + e.correct);
    if (totalQ == 0) return;
    final acc = totalC / totalQ;
    if (acc >= 0.85 && _selectedDifficulty != QuizDifficulty.advanced) {
      _selectedDifficulty = _selectedDifficulty == QuizDifficulty.beginner
          ? QuizDifficulty.intermediate
          : QuizDifficulty.advanced;
    } else if (acc <= 0.45 &&
        _selectedDifficulty != QuizDifficulty.beginner) {
      _selectedDifficulty = _selectedDifficulty == QuizDifficulty.advanced
          ? QuizDifficulty.intermediate
          : QuizDifficulty.beginner;
    }
  }

  int questionCountFor(QuizTopic topic, QuizDifficulty difficulty) {
    return IslamicQuizCatalog.forTopic(topic, difficulty: difficulty).length;
  }

  Future<bool> _startWithIds({
    required List<String> ids,
    required QuizPlayMode mode,
    QuizTopic? topic,
    QuizDifficulty? difficulty,
    int? timeLimitSeconds,
    bool revealAfterEach = true,
  }) async {
    if (ids.isEmpty) return false;
    _recentQuestionIds = {..._recentQuestionIds, ...ids};
    if (_recentQuestionIds.length > 200) {
      _recentQuestionIds = _recentQuestionIds.skip(
        _recentQuestionIds.length - 200,
      ).toSet();
    }
    _session = QuizSession(
      id: 'quiz_${_clock().millisecondsSinceEpoch}',
      topic: topic,
      difficulty: difficulty,
      mode: mode,
      questionIds: ids,
      cursor: 0,
      answers: const [],
      completed: false,
      startedAt: _clock(),
      timeLimitSeconds: timeLimitSeconds,
      revealAfterEach: revealAfterEach,
    );
    _pendingSelection = null;
    _revealed = false;
    await _store.saveActiveSession(_session);
    notifyListeners();
    return true;
  }

  Future<bool> startTopicQuiz(QuizTopic topic) async {
    final picked = IslamicQuizCatalog.pick(
      limit: 20,
      topic: topic,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.practice,
      topic: topic,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startQuickQuiz() async {
    final picked = IslamicQuizCatalog.pick(
      limit: 10,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.quick,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startStandardQuiz() async {
    final picked = IslamicQuizCatalog.pick(
      limit: 20,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.standard,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startChallengeQuiz() async {
    final picked = IslamicQuizCatalog.pick(
      limit: 30,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.challenge,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startMixedQuiz({int limit = 20}) async {
    final picked = IslamicQuizCatalog.pick(
      limit: limit,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.mixed,
    );
  }

  Future<bool> startDifficultyQuiz() async {
    final picked = IslamicQuizCatalog.pick(
      limit: 20,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.difficultyOnly,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startDailyChallenge() async {
    final dayKey = _clock().toIso8601String().substring(0, 10);
    final seed = dayKey.hashCode;
    final pool = List<QuizQuestion>.from(IslamicQuizCatalog.all)
      ..sort((a, b) => a.id.compareTo(b.id));
    // Deterministic daily pick
    final ids = <String>[];
    for (var i = 0; i < pool.length && ids.length < 10; i++) {
      final idx = (seed + i * 17).abs() % pool.length;
      final id = pool[idx].id;
      if (!ids.contains(id)) ids.add(id);
    }
    return _startWithIds(
      ids: ids,
      mode: QuizPlayMode.daily,
      difficulty: _selectedDifficulty,
    );
  }

  Future<bool> startExamMode({int limit = 20, int minutes = 15}) async {
    final picked = IslamicQuizCatalog.pick(
      limit: limit,
      difficulty: _selectedDifficulty,
      excludeIds: _recentQuestionIds,
    );
    return _startWithIds(
      ids: picked.map((q) => q.id).toList(),
      mode: QuizPlayMode.exam,
      difficulty: _selectedDifficulty,
      timeLimitSeconds: minutes * 60,
      revealAfterEach: false,
    );
  }

  Future<bool> startRetryIncorrect() async {
    final ids = _incorrectIds.toList();
    if (ids.isEmpty) return false;
    ids.shuffle();
    return _startWithIds(
      ids: ids,
      mode: QuizPlayMode.retryIncorrect,
    );
  }

  Future<bool> startRevision({int maxItems = 20}) async {
    final reviewed = <String>{
      ..._correctIds,
      ..._incorrectIds,
    }.toList();
    if (reviewed.isEmpty) return false;
    reviewed.shuffle();
    return _startWithIds(
      ids: reviewed.take(maxItems).toList(),
      mode: QuizPlayMode.revision,
      revealAfterEach: true,
    );
  }

  void selectOption(int index) {
    if (_revealed || _session == null || _session!.isComplete) return;
    final q = currentQuestion;
    if (q == null) return;
    if (index < 0 || index >= q.optionsEn.length) return;
    _pendingSelection = index;
    notifyListeners();
  }

  Future<bool?> submitAnswer() async {
    final session = _session;
    final question = currentQuestion;
    final selected = _pendingSelection;
    if (session == null || question == null || selected == null || _revealed) {
      return null;
    }

    final correct = question.isCorrect(selected);
    final record = QuizAnswerRecord(
      questionId: question.id,
      selectedIndex: selected,
      correct: correct,
      answeredAt: _clock(),
    );

    final answers = [...session.answers, record];
    _session = session.copyWith(answers: answers);

    if (session.revealAfterEach) {
      _revealed = true;
    } else {
      // Exam mode: advance immediately without reveal UI.
      _revealed = false;
      _pendingSelection = null;
    }

    if (session.mode != QuizPlayMode.revision) {
      _lifetimeAnswered += 1;
      if (correct) {
        _lifetimeCorrect += 1;
        _streakCorrect += 1;
        _correctIds = {..._correctIds, question.id};
        _incorrectIds = {..._incorrectIds}..remove(question.id);
      } else {
        _streakCorrect = 0;
        _incorrectIds = {..._incorrectIds, question.id};
      }
      await _store.saveLifetime(
        correct: _lifetimeCorrect,
        answered: _lifetimeAnswered,
      );
      await _store.saveCorrectIds(_correctIds);
      await _store.saveIncorrectIds(_incorrectIds);
    } else {
      if (correct) {
        _correctIds = {..._correctIds, question.id};
        _incorrectIds = {..._incorrectIds}..remove(question.id);
      } else {
        _incorrectIds = {..._incorrectIds, question.id};
      }
      await _store.saveCorrectIds(_correctIds);
      await _store.saveIncorrectIds(_incorrectIds);
    }

    if (session.topic != null) {
      _topicsReviewed = {..._topicsReviewed, session.topic!.name};
      await _store.saveTopicsReviewed(_topicsReviewed);
    }

    await _store.saveActiveSession(_session);
    notifyListeners();

    if (!session.revealAfterEach) {
      await nextQuestion();
    }
    return correct;
  }

  Future<void> nextQuestion() async {
    final session = _session;
    if (session == null) return;
    if (session.revealAfterEach && !_revealed) return;

    final nextCursor = session.cursor + 1;
    if (nextCursor >= session.questionIds.length) {
      await _completeSession();
      return;
    }

    _session = session.copyWith(cursor: nextCursor);
    _pendingSelection = null;
    _revealed = false;
    await _store.saveActiveSession(_session);
    notifyListeners();
  }

  Future<void> _completeSession() async {
    final session = _session;
    if (session == null) return;

    final completedAt = _clock();
    _session = session.copyWith(
      completed: true,
      cursor: session.questionIds.length,
      completedAt: completedAt,
    );

    final entry = QuizHistoryEntry(
      sessionId: _session!.id,
      topic: _session!.topic,
      difficulty: _session!.difficulty,
      mode: _session!.mode,
      correct: _session!.correctCount,
      total: _session!.total,
      completedAt: completedAt,
    );
    _history = [entry, ..._history].take(50).toList();
    if (entry.correct > _personalBestCorrect) {
      _personalBestCorrect = entry.correct;
    }
    await _store.saveHistory(_history);
    await _store.saveActiveSession(_session);
    _recomputeAdaptiveDifficulty();
    notifyListeners();
  }

  Future<void> clearActiveSession() async {
    _session = null;
    _pendingSelection = null;
    _revealed = false;
    await _store.saveActiveSession(null);
    notifyListeners();
  }

  Future<void> resumeOrDiscardCompleted() async {
    final session = _session;
    if (session == null) return;
    if (session.isComplete) {
      await clearActiveSession();
    }
  }

  static bool validateAnswer(QuizQuestion question, int selectedIndex) {
    return question.isCorrect(selectedIndex);
  }

  static int scoreCorrect(List<QuizAnswerRecord> answers) {
    return answers.where((a) => a.correct).length;
  }
}
