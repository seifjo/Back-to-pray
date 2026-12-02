import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';

int _nonNegative(int value) => value < 0 ? 0 : value;

DateTime _dateOnlyUtc(DateTime value) {
  final utc = value.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}

Map<HifzMasteryLevel, int> _normalizeMasteryDistribution(
  Map<HifzMasteryLevel, int> distribution,
) {
  return Map<HifzMasteryLevel, int>.unmodifiable(<HifzMasteryLevel, int>{
    for (final entry in distribution.entries)
      entry.key: _nonNegative(entry.value),
  });
}

Map<DateTime, int> _normalizeActivity(Map<DateTime, int> activity) {
  final normalized = <DateTime, int>{};
  for (final entry in activity.entries) {
    final key = _dateOnlyUtc(entry.key);
    final value = _nonNegative(entry.value);
    normalized[key] = (normalized[key] ?? 0) + value;
  }
  return Map<DateTime, int>.unmodifiable(normalized);
}

bool _mapsEqual<T>(Map<T, int> left, Map<T, int> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (final entry in left.entries) {
    if (!right.containsKey(entry.key) || right[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

int _orderedMapHash<T>(Map<T, int> map, int Function(T left, T right) compare) {
  final entries = map.entries.toList()
    ..sort((left, right) => compare(left.key, right.key));
  return Object.hashAll(
    entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

/// Recomputed, non-persisted progress metrics.
///
/// This value object deliberately has no JSON API so derived statistics cannot
/// become authoritative stored state. Activity keys are normalized to UTC
/// calendar dates, and duplicate normalized days are summed.
class HifzStatistics {
  HifzStatistics({
    int memorizedAyahs = 0,
    int totalMemorizedSurahs = 0,
    int totalMemorizedJuz = 0,
    int goalTotalAyahs = 0,
    int goalMemorizedAyahs = 0,
    Map<HifzMasteryLevel, int> masteryDistribution = const {},
    int weakVerseCount = 0,
    int revisionDue = 0,
    int revisionOverdue = 0,
    int revisionCompleted = 0,
    int totalRecordings = 0,
    int totalPracticeSeconds = 0,
    Map<DateTime, int> weeklyActivity = const {},
    Map<DateTime, int> monthlyActivity = const {},
    int currentStreak = 0,
    int bestStreak = 0,
  }) : memorizedAyahs = _nonNegative(memorizedAyahs),
       totalMemorizedSurahs = _nonNegative(totalMemorizedSurahs),
       totalMemorizedJuz = _nonNegative(totalMemorizedJuz),
       goalTotalAyahs = _nonNegative(goalTotalAyahs),
       goalMemorizedAyahs = _nonNegative(goalMemorizedAyahs),
       masteryDistribution = _normalizeMasteryDistribution(masteryDistribution),
       weakVerseCount = _nonNegative(weakVerseCount),
       revisionDue = _nonNegative(revisionDue),
       revisionOverdue = _nonNegative(revisionOverdue),
       revisionCompleted = _nonNegative(revisionCompleted),
       totalRecordings = _nonNegative(totalRecordings),
       totalPracticeSeconds = _nonNegative(totalPracticeSeconds),
       weeklyActivity = _normalizeActivity(weeklyActivity),
       monthlyActivity = _normalizeActivity(monthlyActivity),
       currentStreak = _nonNegative(currentStreak),
       bestStreak = _nonNegative(bestStreak);

  final int memorizedAyahs;
  final int totalMemorizedSurahs;
  final int totalMemorizedJuz;
  final int goalTotalAyahs;
  final int goalMemorizedAyahs;
  final Map<HifzMasteryLevel, int> masteryDistribution;
  final int weakVerseCount;
  final int revisionDue;
  final int revisionOverdue;
  final int revisionCompleted;
  final int totalRecordings;
  final int totalPracticeSeconds;
  final Map<DateTime, int> weeklyActivity;
  final Map<DateTime, int> monthlyActivity;
  final int currentStreak;
  final int bestStreak;

  HifzStatistics copyWith({
    int? memorizedAyahs,
    int? totalMemorizedSurahs,
    int? totalMemorizedJuz,
    int? goalTotalAyahs,
    int? goalMemorizedAyahs,
    Map<HifzMasteryLevel, int>? masteryDistribution,
    int? weakVerseCount,
    int? revisionDue,
    int? revisionOverdue,
    int? revisionCompleted,
    int? totalRecordings,
    int? totalPracticeSeconds,
    Map<DateTime, int>? weeklyActivity,
    Map<DateTime, int>? monthlyActivity,
    int? currentStreak,
    int? bestStreak,
  }) {
    return HifzStatistics(
      memorizedAyahs: memorizedAyahs ?? this.memorizedAyahs,
      totalMemorizedSurahs: totalMemorizedSurahs ?? this.totalMemorizedSurahs,
      totalMemorizedJuz: totalMemorizedJuz ?? this.totalMemorizedJuz,
      goalTotalAyahs: goalTotalAyahs ?? this.goalTotalAyahs,
      goalMemorizedAyahs: goalMemorizedAyahs ?? this.goalMemorizedAyahs,
      masteryDistribution: masteryDistribution ?? this.masteryDistribution,
      weakVerseCount: weakVerseCount ?? this.weakVerseCount,
      revisionDue: revisionDue ?? this.revisionDue,
      revisionOverdue: revisionOverdue ?? this.revisionOverdue,
      revisionCompleted: revisionCompleted ?? this.revisionCompleted,
      totalRecordings: totalRecordings ?? this.totalRecordings,
      totalPracticeSeconds: totalPracticeSeconds ?? this.totalPracticeSeconds,
      weeklyActivity: weeklyActivity ?? this.weeklyActivity,
      monthlyActivity: monthlyActivity ?? this.monthlyActivity,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HifzStatistics &&
      other.memorizedAyahs == memorizedAyahs &&
      other.totalMemorizedSurahs == totalMemorizedSurahs &&
      other.totalMemorizedJuz == totalMemorizedJuz &&
      other.goalTotalAyahs == goalTotalAyahs &&
      other.goalMemorizedAyahs == goalMemorizedAyahs &&
      _mapsEqual(other.masteryDistribution, masteryDistribution) &&
      other.weakVerseCount == weakVerseCount &&
      other.revisionDue == revisionDue &&
      other.revisionOverdue == revisionOverdue &&
      other.revisionCompleted == revisionCompleted &&
      other.totalRecordings == totalRecordings &&
      other.totalPracticeSeconds == totalPracticeSeconds &&
      _mapsEqual(other.weeklyActivity, weeklyActivity) &&
      _mapsEqual(other.monthlyActivity, monthlyActivity) &&
      other.currentStreak == currentStreak &&
      other.bestStreak == bestStreak;

  @override
  int get hashCode => Object.hash(
    memorizedAyahs,
    totalMemorizedSurahs,
    totalMemorizedJuz,
    goalTotalAyahs,
    goalMemorizedAyahs,
    _orderedMapHash<HifzMasteryLevel>(
      masteryDistribution,
      (left, right) => left.index.compareTo(right.index),
    ),
    weakVerseCount,
    revisionDue,
    revisionOverdue,
    revisionCompleted,
    totalRecordings,
    totalPracticeSeconds,
    _orderedMapHash<DateTime>(
      weeklyActivity,
      (left, right) => left.compareTo(right),
    ),
    _orderedMapHash<DateTime>(
      monthlyActivity,
      (left, right) => left.compareTo(right),
    ),
    currentStreak,
    bestStreak,
  );
}
