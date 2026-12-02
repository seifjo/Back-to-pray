import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';

/// A UTC calendar day derived from the user's local calendar.
DateTime _calendarDay(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

bool _isWeak(VerseMastery entry, DateTime today) {
  if (!entry.ref.isValid) return false;
  if (entry.revisionAttempts >= 2 ||
      entry.level == HifzMasteryLevel.needsRevision ||
      entry.lastEvaluation == HifzEvaluation.needsRevision ||
      entry.lastEvaluation == HifzEvaluation.notMastered) {
    return true;
  }

  final nextRevisionDate = entry.nextRevisionDate;
  if (nextRevisionDate == null) return false;
  final moreThanSevenDaysAgo = DateTime.utc(
    today.year,
    today.month,
    today.day - 7,
  );
  return _calendarDay(nextRevisionDate).isBefore(moreThanSevenDaysAgo);
}

/// Selects weak verses without deleting or rewriting their history.
///
/// Input order is retained. Invalid references are not actionable revision
/// work and are therefore excluded.
List<VerseMastery> weakVerses(
  List<VerseMastery> mastery, {
  required DateTime now,
}) => mastery
    .where((entry) => _isWeak(entry, _calendarDay(now)))
    .toList(growable: false);

/// Selects verses whose revision date is before today.
///
/// Late verses remain eligible indefinitely; passing a due date never removes
/// them from revision. Today and future dates are not overdue.
List<VerseMastery> overdueVerses(
  List<VerseMastery> mastery, {
  required DateTime now,
}) {
  final today = _calendarDay(now);
  return mastery
      .where(
        (entry) =>
            entry.ref.isValid &&
            entry.nextRevisionDate != null &&
            _calendarDay(entry.nextRevisionDate!).isBefore(today),
      )
      .toList(growable: false);
}
