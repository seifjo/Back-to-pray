import 'dart:math' as math;

import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';

/// The seven approved recitation-test modes.
enum HifzTestMode {
  openBook,
  closedBook,
  missingAyah,
  randomMemorized,
  fullSurah,
  randomRange,
  weakVerses,
}

/// One scoped test prompt and its canonical answer target.
class HifzTestQuestion {
  const HifzTestQuestion({
    required this.range,
    this.promptRef,
    this.answerRef,
    this.requiresHiddenText = false,
  });

  final QuranRange range;
  final QuranRef? promptRef;
  final QuranRef? answerRef;
  final bool requiresHiddenText;
}

/// Builds deterministic tests using only explicitly scoped canonical ayahs.
class HifzTestGenerator {
  const HifzTestGenerator._();

  static List<HifzTestQuestion> generate({
    required HifzTestMode mode,
    required List<MemorizationSegment> scope,
    required List<VerseMastery> mastery,
    QuranRef? anchor,
    int? randomSeed,
  }) {
    final eligible = _eligibleRefs(scope);
    if (eligible.isEmpty) return const [];

    final random = math.Random(randomSeed ?? 0);
    switch (mode) {
      case HifzTestMode.openBook:
        return List<HifzTestQuestion>.unmodifiable(
          eligible.map((ref) => _singleQuestion(ref)).toList(),
        );
      case HifzTestMode.closedBook:
        return List<HifzTestQuestion>.unmodifiable(
          eligible
              .map((ref) => _singleQuestion(ref, requiresHiddenText: true))
              .toList(),
        );
      case HifzTestMode.missingAyah:
        final questions = <HifzTestQuestion>[];
        for (var index = 0; index + 1 < eligible.length; index++) {
          final prompt = eligible[index];
          final answer = eligible[index + 1];
          if (prompt.surah != answer.surah) continue;
          questions.add(
            HifzTestQuestion(
              range: QuranRange(start: answer, end: answer),
              promptRef: prompt,
              answerRef: answer,
              requiresHiddenText: true,
            ),
          );
        }
        return List<HifzTestQuestion>.unmodifiable(questions);
      case HifzTestMode.randomMemorized:
        final shuffled = List<QuranRef>.of(eligible)..shuffle(random);
        return List<HifzTestQuestion>.unmodifiable(
          shuffled
              .map((ref) => _singleQuestion(ref, requiresHiddenText: true))
              .toList(),
        );
      case HifzTestMode.fullSurah:
        return List<HifzTestQuestion>.unmodifiable(
          _contiguousRuns(eligible).map(_rangeQuestion).toList(),
        );
      case HifzTestMode.randomRange:
        final runs = _contiguousRuns(eligible);
        if (anchor != null && anchor.isValid) {
          for (final run in runs) {
            if (run.contains(anchor)) {
              return List<HifzTestQuestion>.unmodifiable([_rangeQuestion(run)]);
            }
          }
        }
        if (runs.isEmpty) return const [];
        final shuffledRuns = List<List<QuranRef>>.of(runs)..shuffle(random);
        return List<HifzTestQuestion>.unmodifiable([
          _rangeQuestion(shuffledRuns.first),
        ]);
      case HifzTestMode.weakVerses:
        final eligibleSet = eligible.toSet();
        final weakRefs = <QuranRef>{};
        for (final entry in mastery) {
          if (entry.ref.isValid &&
              eligibleSet.contains(entry.ref) &&
              _isWeak(entry)) {
            weakRefs.add(entry.ref);
          }
        }
        return List<HifzTestQuestion>.unmodifiable(
          eligible
              .where(weakRefs.contains)
              .map((ref) => _singleQuestion(ref))
              .toList(),
        );
    }
  }

  static List<QuranRef> _eligibleRefs(List<MemorizationSegment> scope) {
    final refs = <QuranRef>{};
    for (final segment in scope) {
      if (!segment.range.isValid) continue;
      refs.addAll(segment.range.refs);
    }
    final ordered = refs.toList()
      ..sort((left, right) => left.absoluteAyah.compareTo(right.absoluteAyah));
    return List<QuranRef>.unmodifiable(ordered);
  }

  static HifzTestQuestion _singleQuestion(
    QuranRef ref, {
    bool requiresHiddenText = false,
  }) => HifzTestQuestion(
    range: QuranRange(start: ref, end: ref),
    promptRef: ref,
    answerRef: ref,
    requiresHiddenText: requiresHiddenText,
  );

  static HifzTestQuestion _rangeQuestion(List<QuranRef> run) =>
      HifzTestQuestion(
        range: QuranRange(start: run.first, end: run.last),
        promptRef: run.first,
        answerRef: run.last,
      );

  static List<List<QuranRef>> _contiguousRuns(List<QuranRef> refs) {
    final runs = <List<QuranRef>>[];
    var current = <QuranRef>[];
    for (final ref in refs) {
      if (current.isNotEmpty &&
          (ref.surah != current.last.surah ||
              ref.ayah != current.last.ayah + 1)) {
        runs.add(current);
        current = <QuranRef>[];
      }
      current.add(ref);
    }
    if (current.isNotEmpty) runs.add(current);
    return runs;
  }

  static bool _isWeak(VerseMastery entry) =>
      entry.revisionAttempts >= 2 ||
      entry.level == HifzMasteryLevel.needsRevision ||
      entry.lastEvaluation == HifzEvaluation.needsRevision ||
      entry.lastEvaluation == HifzEvaluation.notMastered;
}
