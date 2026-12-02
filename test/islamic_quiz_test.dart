import 'package:back_to_prayer/core/services/islamic_quiz_store.dart';
import 'package:back_to_prayer/data/islamic_quiz_catalog.dart';
import 'package:back_to_prayer/data/more_features_catalog.dart';
import 'package:back_to_prayer/l10n/app_localizations.dart';
import 'package:back_to_prayer/models/islamic_quiz.dart';
import 'package:back_to_prayer/providers/islamic_quiz_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('More Features marks Islamic Quiz available', () {
    final feature =
        MoreFeaturesCatalog.features.firstWhere((item) => item.id == 'quiz');
    expect(feature.available, isTrue);
    expect(feature.route, MoreFeatureRoute.quiz);
  });

  test('provider loads bank with 10 topics and sourced questions', () async {
    final provider = IslamicQuizProvider();
    await provider.initialize();
    expect(provider.error, isNull);
    expect(IslamicQuizCatalog.topics.length, 10);
    expect(IslamicQuizCatalog.all.length, greaterThanOrEqualTo(300));
    expect(
      IslamicQuizCatalog.countByDifficulty(QuizDifficulty.beginner),
      greaterThanOrEqualTo(100),
    );
    expect(
      IslamicQuizCatalog.countByDifficulty(QuizDifficulty.intermediate),
      greaterThanOrEqualTo(100),
    );
    expect(
      IslamicQuizCatalog.countByDifficulty(QuizDifficulty.advanced),
      greaterThanOrEqualTo(100),
    );
    for (final topic in QuizTopic.values) {
      expect(
        IslamicQuizCatalog.forTopic(topic),
        isNotEmpty,
        reason: 'topic $topic should have questions',
      );
    }
    for (final q in IslamicQuizCatalog.all) {
      expect(q.optionsEn.length, q.optionsAr.length);
      expect(q.optionsEn.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.optionsEn.length - 1));
      expect(q.sourceEn.trim(), isNotEmpty);
      expect(q.sourceAr.trim(), isNotEmpty);
      expect(q.explanationEn.trim(), isNotEmpty);
      expect(q.explanationAr.trim(), isNotEmpty);
    }
  });

  test('answer validation and scoring helpers', () async {
    final provider = IslamicQuizProvider();
    await provider.initialize();
    final q = IslamicQuizCatalog.byId('quran_total_surahs')!;
    expect(IslamicQuizProvider.validateAnswer(q, q.correctIndex), isTrue);
    expect(
      IslamicQuizProvider.validateAnswer(
        q,
        (q.correctIndex + 1) % q.optionsEn.length,
      ),
      isFalse,
    );

    final answers = [
      QuizAnswerRecord(
        questionId: q.id,
        selectedIndex: q.correctIndex,
        correct: true,
        answeredAt: DateTime(2026, 1, 1),
      ),
      QuizAnswerRecord(
        questionId: 'hadith_actions_intentions',
        selectedIndex: 0,
        correct: false,
        answeredAt: DateTime(2026, 1, 1),
      ),
    ];
    expect(IslamicQuizProvider.scoreCorrect(answers), 1);
  });

  test('question navigation and scoring through a session', () async {
    final provider = IslamicQuizProvider(
      clock: () => DateTime(2026, 3, 20, 10),
    );
    await provider.initialize();
    provider.setDifficulty(QuizDifficulty.beginner);
    final started = await provider.startTopicQuiz(QuizTopic.quran);
    expect(started, isTrue);
    expect(provider.session, isNotNull);
    expect(provider.currentQuestion, isNotNull);

    final first = provider.currentQuestion!;
    provider.selectOption(first.correctIndex);
    final ok = await provider.submitAnswer();
    expect(ok, isTrue);
    expect(provider.revealed, isTrue);
    expect(provider.lifetimeCorrect, 1);
    expect(provider.lifetimeAnswered, 1);

    final cursorBefore = provider.session!.cursor;
    await provider.nextQuestion();
    if (!provider.session!.isComplete) {
      expect(provider.session!.cursor, cursorBefore + 1);
      expect(provider.revealed, isFalse);
      expect(provider.pendingSelection, isNull);
    }
  });

  test('quiz modes start with expected lengths', () async {
    final provider = IslamicQuizProvider();
    await provider.initialize();
    expect(await provider.startQuickQuiz(), isTrue);
    expect(provider.session!.questionIds.length, 10);
    expect(provider.session!.mode, QuizPlayMode.quick);
    await provider.clearActiveSession();

    expect(await provider.startStandardQuiz(), isTrue);
    expect(provider.session!.questionIds.length, 20);
    await provider.clearActiveSession();

    expect(await provider.startChallengeQuiz(), isTrue);
    expect(provider.session!.questionIds.length, 30);
    await provider.clearActiveSession();

    expect(await provider.startDailyChallenge(), isTrue);
    expect(provider.session!.mode, QuizPlayMode.daily);
    expect(provider.session!.questionIds.length, 10);
    await provider.clearActiveSession();

    expect(await provider.startExamMode(), isTrue);
    expect(provider.session!.mode, QuizPlayMode.exam);
    expect(provider.session!.revealAfterEach, isFalse);
    expect(provider.session!.timeLimitSeconds, 15 * 60);
  });

  test('session restoration and settings persistence', () async {
    final store = IslamicQuizStore();
    final provider = IslamicQuizProvider(
      store: store,
      clock: () => DateTime(2026, 3, 20, 11),
    );
    await provider.initialize();
    await provider.startQuickQuiz();
    final q = provider.currentQuestion!;
    provider.selectOption(q.correctIndex);
    await provider.submitAnswer();

    final provider2 = IslamicQuizProvider(
      store: store,
      clock: () => DateTime(2026, 3, 20, 12),
    );
    await provider2.initialize();
    expect(provider2.session, isNotNull);
    expect(provider2.session!.answers, isNotEmpty);
    expect(provider2.lifetimeAnswered, greaterThan(0));
  });

  test('localization keys resolve in English and Arabic', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    const keys = [
      'quizTitle',
      'quizTopicQuran',
      'quizTopicTafsir',
      'quizTopicAqidah',
      'quizModeQuick',
      'quizModeExam',
    ];
    for (final key in keys) {
      expect(en.tr(key), isNot(equals(key)));
      expect(ar.tr(key), isNot(equals(key)));
    }
  });
}
