import 'package:back_to_prayer/core/services/quran_service.dart';
import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/models/quran.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records which surahs were requested from the underlying service.
class _RecordingQuranService extends QuranService {
  final List<int> calls = <int>[];

  @override
  Future<Surah> getSurahDetail(int surahNumber) {
    calls.add(surahNumber);
    return super.getSurahDetail(surahNumber);
  }
}

class _RetryQuranService extends QuranService {
  int attempts = 0;
  @override
  Future<Surah> getSurahDetail(int surahNumber) async {
    attempts++;
    if (attempts == 1) throw StateError('Temporary asset failure');
    return super.getSurahDetail(surahNumber);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'failed text load can be retried without replacing the source',
    () async {
      final service = _RetryQuranService();
      final source = HifzQuranSource(quranService: service);
      await expectLater(source.load(QuranRange.surah(112)), throwsStateError);
      final ayahs = await source.load(QuranRange.surah(112));
      expect(ayahs, hasLength(4));
      expect(service.attempts, 2);
    },
  );

  test('time estimates are deterministic and bounded', () {
    expect(estimateNewMemorizationSeconds('قل هو الله أحد'), 45);
    expect(estimateRevisionSeconds('قل هو الله أحد'), 30);
    expect(estimateNewMemorizationSeconds(''), 45);
  });

  test('time estimates scale per word above the floors', () {
    // 10 words: 10 * 8 = 80 new, 10 * 4 = 40 revision, both above the floors.
    final tenWords = List.filled(10, 'قل').join(' ');
    expect(estimateNewMemorizationSeconds(tenWords), 80);
    expect(estimateRevisionSeconds(tenWords), 40);

    // 6 words: 6 * 8 = 48, the lowest word count where the multiplier wins.
    final sixWords = List.filled(6, 'قل').join(' ');
    expect(estimateNewMemorizationSeconds(sixWords), 48);
  });

  test('loads canonical Al-Fatiha text through QuranService', () async {
    final source = HifzQuranSource();
    final ayahs = await source.load(QuranRange.surah(1));
    expect(ayahs.length, 7);
    expect(ayahs.first.ref, const QuranRef(surah: 1, ayah: 1));
    expect(ayahs.first.canonicalText, contains('بِسْمِ'));
    expect(ayahs.every((ayah) => ayah.newSeconds > 0), isTrue);
  });

  test('loads canonical text byte-for-byte unchanged', () async {
    final source = HifzQuranSource();
    final ayahs = await source.load(QuranRange.surah(1));
    final expected = (await QuranService().getSurahDetail(
      1,
    )).ayahs.map((ayah) => ayah.text);

    expect(
      ayahs.map((ayah) => ayah.canonicalText).toList(),
      equals(expected.toList()),
    );
  });

  test(
    'pause marks stay in canonical text but do not count as words',
    () async {
      final source = HifzQuranSource();
      final ayahs = await source.load(
        QuranRange.between(surah: 2, startAyah: 2, endAyah: 2),
      );

      expect(ayahs, hasLength(1));
      // Two standalone U+06DB tokens and one attached U+06ED survive verbatim.
      expect(ayahs.single.canonicalText, contains('\u06DB'));
      // 9 raw whitespace tokens, 7 words once pause marks are ignored: 7 * 8.
      expect(ayahs.single.newSeconds, 56);
    },
  );

  test('invalid ranges fail instead of returning placeholder verses', () async {
    final source = HifzQuranSource();
    await expectLater(
      source.load(QuranRange.between(surah: 1, startAyah: 1, endAyah: 99)),
      throwsFormatException,
    );
  });

  test('loadRanges loads each surah once and keeps first-seen order', () async {
    final service = _RecordingQuranService();
    final source = HifzQuranSource(quranService: service);

    final texts = await source.loadRanges(<QuranRange>[
      QuranRange.surah(1),
      QuranRange.between(surah: 2, startAyah: 1, endAyah: 3),
      QuranRange.between(surah: 1, startAyah: 6, endAyah: 7),
    ]);

    expect(service.calls, <int>[1, 2]);
    expect(texts, hasLength(10));
    expect(texts.keys.toList(), <QuranRef>[
      for (var ayah = 1; ayah <= 7; ayah++) QuranRef(surah: 1, ayah: ayah),
      for (var ayah = 1; ayah <= 3; ayah++) QuranRef(surah: 2, ayah: ayah),
    ]);
  });

  test('loadRanges validates every range before loading anything', () async {
    final service = _RecordingQuranService();
    final source = HifzQuranSource(quranService: service);

    await expectLater(
      source.loadRanges(<QuranRange>[
        QuranRange.surah(1),
        QuranRange.between(surah: 2, startAyah: 3, endAyah: 1),
      ]),
      throwsFormatException,
    );
    expect(service.calls, isEmpty);
  });

  test('a surah is fetched at most once per source instance', () async {
    final service = _RecordingQuranService();
    final source = HifzQuranSource(quranService: service);

    await source.load(QuranRange.surah(1));
    await source.load(QuranRange.between(surah: 1, startAyah: 1, endAyah: 2));

    expect(service.calls, <int>[1]);
  });

  test('load keeps canonical order across a surah boundary', () async {
    final source = HifzQuranSource();
    final ayahs = await source.load(
      const QuranRange(
        start: QuranRef(surah: 1, ayah: 6),
        end: QuranRef(surah: 2, ayah: 2),
      ),
    );

    expect(ayahs.map((ayah) => ayah.ref).toList(), <QuranRef>[
      const QuranRef(surah: 1, ayah: 6),
      const QuranRef(surah: 1, ayah: 7),
      const QuranRef(surah: 2, ayah: 1),
      const QuranRef(surah: 2, ayah: 2),
    ]);
    // Pairing by index must attach 2:2's text (7 words) to the last entry.
    expect(ayahs.last.newSeconds, 56);
  });

  test('PlannableAyah compares by value', () {
    // Built at runtime on purpose: two `const` literals would be canonicalized
    // to one instance and pass an identity comparison without any `==`.
    PlannableAyah buildAyah({
      String canonicalText = 'text',
      int revisionSeconds = 30,
    }) {
      return PlannableAyah(
        ref: const QuranRef(surah: 1, ayah: 1),
        canonicalText: canonicalText,
        newSeconds: 45,
        revisionSeconds: revisionSeconds,
      );
    }

    final ayah = buildAyah();
    final sameAyah = buildAyah();

    expect(identical(ayah, sameAyah), isFalse);
    expect(ayah, sameAyah);
    expect(ayah.hashCode, sameAyah.hashCode);
    expect(ayah, isNot(buildAyah(canonicalText: 'other')));
    expect(ayah, isNot(buildAyah(revisionSeconds: 31)));
  });
}
