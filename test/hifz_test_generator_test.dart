import 'package:back_to_prayer/features/hifz/domain/hifz_test_generator.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_enums.dart';
import 'package:back_to_prayer/features/hifz/models/hifz_plan.dart';
import 'package:flutter_test/flutter_test.dart';

MemorizationSegment _segment(
  String id,
  QuranRange range, {
  HifzMasteryLevel status = HifzMasteryLevel.memorized,
}) => MemorizationSegment(
  id: id,
  range: range,
  status: status,
  createdAt: DateTime.utc(2026, 11, 29),
  source: 'test',
);

QuranRange _range(int start, [int? end]) =>
    QuranRange.between(surah: 112, startAyah: start, endAyah: end ?? start);

List<QuranRef> _refs(List<HifzTestQuestion> questions) =>
    questions.expand((question) => question.range.refs).toList();

void main() {
  final scope = [_segment('seg-1', QuranRange.surah(112))];

  test('all seven modes are available and weak mode may be empty', () {
    for (final mode in HifzTestMode.values) {
      final questions = HifzTestGenerator.generate(
        mode: mode,
        scope: scope,
        mastery: const [],
        randomSeed: 7,
      );
      if (mode == HifzTestMode.weakVerses) {
        expect(questions, isEmpty, reason: mode.name);
        continue;
      }
      expect(questions, isNotEmpty, reason: mode.name);
      for (final question in questions) {
        expect(question.range.isValid, isTrue, reason: mode.name);
        expect(question.range.start.surah, 112, reason: mode.name);
      }
    }
  });

  test('open-book and closed-book modes cover each eligible ayah in order', () {
    final openBook = HifzTestGenerator.generate(
      mode: HifzTestMode.openBook,
      scope: scope,
      mastery: const [],
    );
    final closedBook = HifzTestGenerator.generate(
      mode: HifzTestMode.closedBook,
      scope: scope,
      mastery: const [],
    );

    expect(_refs(openBook).map((ref) => ref.ayah), [1, 2, 3, 4]);
    expect(_refs(closedBook).map((ref) => ref.ayah), [1, 2, 3, 4]);
    expect(openBook.every((question) => !question.requiresHiddenText), isTrue);
    expect(closedBook.every((question) => question.requiresHiddenText), isTrue);
    expect(
      openBook.every((question) => question.promptRef == question.answerRef),
      isTrue,
    );
  });

  test('missing-ayah uses the next eligible ayah in the same surah', () {
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.missingAyah,
      scope: scope,
      mastery: const [],
    );

    expect(questions, hasLength(3));
    expect(questions.map((question) => question.promptRef?.ayah), [1, 2, 3]);
    expect(questions.map((question) => question.answerRef?.ayah), [2, 3, 4]);
    expect(questions.every((question) => question.requiresHiddenText), isTrue);
    expect(
      questions.every(
        (question) => question.range.refs.single == question.answerRef,
      ),
      isTrue,
    );
  });

  test('missing-ayah never fills an unscoped gap', () {
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.missingAyah,
      scope: [_segment('one', _range(1)), _segment('three', _range(3))],
      mastery: const [],
    );

    expect(questions, hasLength(1));
    expect(questions.single.promptRef, const QuranRef(surah: 112, ayah: 1));
    expect(questions.single.answerRef, const QuranRef(surah: 112, ayah: 3));
    expect(_refs(questions), [const QuranRef(surah: 112, ayah: 3)]);
  });

  test('random-memorized shuffling is deterministic for a seed', () {
    final wideScope = [_segment('fatiha', QuranRange.surah(1))];
    List<HifzTestQuestion> generate(int seed) => HifzTestGenerator.generate(
      mode: HifzTestMode.randomMemorized,
      scope: wideScope,
      mastery: const [],
      randomSeed: seed,
    );

    final first = generate(7);
    final repeated = generate(7);
    final differentSeed = generate(8);

    expect(_refs(repeated), _refs(first));
    expect(_refs(differentSeed), isNot(_refs(first)));
    expect(_refs(first).toSet(), QuranRange.surah(1).refs.toSet());
    expect(first.every((question) => question.requiresHiddenText), isTrue);
  });

  test(
    'full-surah groups a complete surah and preserves partial scope boundaries',
    () {
      final complete = HifzTestGenerator.generate(
        mode: HifzTestMode.fullSurah,
        scope: scope,
        mastery: const [],
      );
      expect(complete, hasLength(1));
      expect(complete.single.range, QuranRange.surah(112));

      final partial = HifzTestGenerator.generate(
        mode: HifzTestMode.fullSurah,
        scope: [
          _segment('four', _range(4)),
          _segment('one-to-two', _range(1, 2)),
        ],
        mastery: const [],
      );
      expect(partial.map((question) => question.range), [
        _range(1, 2),
        _range(4),
      ]);
      expect(
        _refs(partial).contains(const QuranRef(surah: 112, ayah: 3)),
        isFalse,
      );
    },
  );

  test(
    'random-range selects a contiguous eligible run and honors an in-scope anchor',
    () {
      final scoped = [
        _segment('one-to-two', _range(1, 2)),
        _segment('four', _range(4)),
      ];
      final anchored = HifzTestGenerator.generate(
        mode: HifzTestMode.randomRange,
        scope: scoped,
        mastery: const [],
        anchor: const QuranRef(surah: 112, ayah: 4),
        randomSeed: 3,
      );
      final repeated = HifzTestGenerator.generate(
        mode: HifzTestMode.randomRange,
        scope: scoped,
        mastery: const [],
        anchor: const QuranRef(surah: 112, ayah: 4),
        randomSeed: 3,
      );

      expect(anchored, hasLength(1));
      expect(anchored.single.range, _range(4));
      expect(repeated.single.range, anchored.single.range);
    },
  );

  test('an out-of-scope random-range anchor never adds adjacent text', () {
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.randomRange,
      scope: [_segment('three-to-four', _range(3, 4))],
      mastery: const [],
      anchor: const QuranRef(surah: 112, ayah: 2),
      randomSeed: 3,
    );

    expect(questions, hasLength(1));
    expect(questions.single.range, _range(3, 4));
  });

  test('weak-verses mode excludes strong and out-of-scope mastery entries', () {
    final mastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.needsRevision,
        revisionAttempts: 3,
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 2),
        level: HifzMasteryLevel.mastered,
        successfulAttempts: 5,
      ),
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 3),
        level: HifzMasteryLevel.memorized,
        lastEvaluation: HifzEvaluation.notMastered,
      ),
      VerseMastery(
        ref: const QuranRef(surah: 113, ayah: 1),
        level: HifzMasteryLevel.needsRevision,
        revisionAttempts: 3,
      ),
    ];

    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.weakVerses,
      scope: scope,
      mastery: mastery,
      randomSeed: 1,
    );

    expect(_refs(questions).map((ref) => ref.ayah), [1, 3]);
  });

  test('eligible scope is deduplicated in canonical order', () {
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.openBook,
      scope: [
        _segment('three-to-four', _range(3, 4)),
        _segment('one-to-three', _range(1, 3)),
        _segment('two', _range(2)),
        _segment('invalid', QuranRange.surah(0)),
      ],
      mastery: const [],
    );

    expect(_refs(questions).map((ref) => ref.ayah), [1, 2, 3, 4]);
  });

  test('mastery outside the explicit scope is never added to a test', () {
    final questions = HifzTestGenerator.generate(
      mode: HifzTestMode.randomMemorized,
      scope: [_segment('one', _range(1))],
      mastery: [
        VerseMastery(
          ref: const QuranRef(surah: 112, ayah: 2),
          level: HifzMasteryLevel.mastered,
          successfulAttempts: 5,
        ),
      ],
      randomSeed: 1,
    );

    expect(_refs(questions), [const QuranRef(surah: 112, ayah: 1)]);
  });

  test('empty scope returns no questions for every mode', () {
    final weakMastery = [
      VerseMastery(
        ref: const QuranRef(surah: 112, ayah: 1),
        level: HifzMasteryLevel.needsRevision,
        revisionAttempts: 3,
      ),
    ];

    for (final mode in HifzTestMode.values) {
      expect(
        HifzTestGenerator.generate(
          mode: mode,
          scope: const [],
          mastery: weakMastery,
          randomSeed: 1,
        ),
        isEmpty,
        reason: mode.name,
      );
    }
  });
}
