import '../models/islamic_quiz.dart';

/// Topic metadata for home cards (names/descriptions via localization keys).
class QuizTopicInfo {
  final QuizTopic topic;
  final String nameKey;
  final String descriptionKey;
  final int accent;

  const QuizTopicInfo({
    required this.topic,
    required this.nameKey,
    required this.descriptionKey,
    required this.accent,
  });
}

/// Educational quiz bank — loaded from `assets/quiz/questions_bank.json`.
///
/// Graded facts are limited to Quran structure/clear themes, famous Sahihayn
/// teachings, and widely established Seerah/history. Not a fatwa source.
class IslamicQuizCatalog {
  IslamicQuizCatalog._();

  static const attributionEn =
      'Educational quiz bank: Quran structure and clear verses; '
      'Sahih al-Bukhari and Sahih Muslim for creed/worship basics; '
      'widely established Seerah and early history events. '
      'Not a fatwa source. Disputed matters are not graded as universal fact.';

  static const attributionAr =
      'بنك أسئلة تعليمي: بنية القرآن والآيات الواضحة؛ '
      'صحيح البخاري وصحيح مسلم لأساسيات العقيدة والعبادة؛ '
      'أحداث السيرة والتاريخ المبكر الثابتة على نطاق واسع. '
      'ليس مصدر فتوى. المسائل الخلافية لا تُحسب كحقائق مطلقة في التصحيح.';

  static const topics = <QuizTopicInfo>[
    QuizTopicInfo(
      topic: QuizTopic.quran,
      nameKey: 'quizTopicQuran',
      descriptionKey: 'quizTopicQuranDesc',
      accent: 0xFF0D7377,
    ),
    QuizTopicInfo(
      topic: QuizTopic.tafsir,
      nameKey: 'quizTopicTafsir',
      descriptionKey: 'quizTopicTafsirDesc',
      accent: 0xFF1B6B4A,
    ),
    QuizTopicInfo(
      topic: QuizTopic.prophets,
      nameKey: 'quizTopicProphets',
      descriptionKey: 'quizTopicProphetsDesc',
      accent: 0xFFC9A227,
    ),
    QuizTopicInfo(
      topic: QuizTopic.seerah,
      nameKey: 'quizTopicSeerah',
      descriptionKey: 'quizTopicSeerahDesc',
      accent: 0xFF5B8C5A,
    ),
    QuizTopicInfo(
      topic: QuizTopic.hadith,
      nameKey: 'quizTopicHadith',
      descriptionKey: 'quizTopicHadithDesc',
      accent: 0xFF8B6F47,
    ),
    QuizTopicInfo(
      topic: QuizTopic.aqidah,
      nameKey: 'quizTopicAqidah',
      descriptionKey: 'quizTopicAqidahDesc',
      accent: 0xFF4A6FA5,
    ),
    QuizTopicInfo(
      topic: QuizTopic.worship,
      nameKey: 'quizTopicWorship',
      descriptionKey: 'quizTopicWorshipDesc',
      accent: 0xFF2E8B57,
    ),
    QuizTopicInfo(
      topic: QuizTopic.manners,
      nameKey: 'quizTopicManners',
      descriptionKey: 'quizTopicMannersDesc',
      accent: 0xFFB8860B,
    ),
    QuizTopicInfo(
      topic: QuizTopic.history,
      nameKey: 'quizTopicHistory',
      descriptionKey: 'quizTopicHistoryDesc',
      accent: 0xFF6B5B95,
    ),
    QuizTopicInfo(
      topic: QuizTopic.general,
      nameKey: 'quizTopicGeneral',
      descriptionKey: 'quizTopicGeneralDesc',
      accent: 0xFF3D7EA6,
    ),
  ];

  static List<QuizQuestion> _all = const [];
  static Map<String, QuizQuestion> _byId = const {};

  static List<QuizQuestion> get all => _all;

  static void replaceBank(List<QuizQuestion> questions) {
    _all = List.unmodifiable(questions);
    _byId = {for (final q in questions) q.id: q};
  }

  static QuizQuestion? byId(String id) => _byId[id];

  static List<QuizQuestion> forTopic(
    QuizTopic topic, {
    QuizDifficulty? difficulty,
  }) {
    return _all.where((q) {
      if (q.topic != topic) return false;
      if (difficulty != null && q.difficulty != difficulty) return false;
      return true;
    }).toList();
  }

  static List<QuizQuestion> forDifficulty(QuizDifficulty difficulty) {
    return _all.where((q) => q.difficulty == difficulty).toList();
  }

  static int countByDifficulty(QuizDifficulty difficulty) =>
      forDifficulty(difficulty).length;

  static int countByTopic(QuizTopic topic) => forTopic(topic).length;

  /// Prefer unseen questions, then shuffle, take [limit].
  static List<QuizQuestion> pick({
    required int limit,
    QuizTopic? topic,
    QuizDifficulty? difficulty,
    Set<String> excludeIds = const {},
    bool allowReuseIfNeeded = true,
  }) {
    var pool = _all.where((q) {
      if (topic != null && q.topic != topic) return false;
      if (difficulty != null && q.difficulty != difficulty) return false;
      return true;
    }).toList();
    final fresh = pool.where((q) => !excludeIds.contains(q.id)).toList()
      ..shuffle();
    if (fresh.length >= limit) return fresh.take(limit).toList();
    if (!allowReuseIfNeeded) return fresh;
    pool = List<QuizQuestion>.from(pool)..shuffle();
    final out = <QuizQuestion>[...fresh];
    for (final q in pool) {
      if (out.length >= limit) break;
      if (out.any((e) => e.id == q.id)) continue;
      out.add(q);
    }
    return out;
  }
}
