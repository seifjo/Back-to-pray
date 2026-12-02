/// The user's current extent of Quran memorization.
enum HifzMemorizationLevel { beginner, surahs, juz, extensive }

/// The primary outcome the user wants to achieve.
enum HifzGoalType { surah, juz, multipleJuz, completeQuran, maintain }

/// How new memorization is divided into practice portions.
enum HifzPortionMode { ayah, group, custom }

/// The activity assigned to a daily Hifz plan task.
enum HifzTaskType {
  newMemorization,
  recentRevision,
  olderRevision,
  listening,
  recitationTest,
}

/// The lifecycle state of a daily Hifz plan task.
enum HifzTaskStatus { pending, completed, skipped, rescheduled }

/// The observed or assessed memorization level for a verse or segment.
enum HifzMasteryLevel {
  notAssessed,
  practiced,
  memorized,
  needsRevision,
  mastered,
}

/// The result of a recitation evaluation.
enum HifzEvaluation { mastered, needsRevision, notMastered, notTested }

/// The lifecycle state of optional speech recognition for a recording.
enum HifzRecognitionStatus { unavailable, pending, completed, failed }

/// The user activity that a Hifz reminder represents.
enum HifzReminderKind { memorization, revision }
