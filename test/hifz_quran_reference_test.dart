import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/data/quran_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validates canonical surah and ayah boundaries', () {
    expect(const QuranRef(surah: 1, ayah: 7).isValid, isTrue);
    expect(const QuranRef(surah: 2, ayah: 286).isValid, isTrue);
    expect(const QuranRef(surah: 115, ayah: 1).isValid, isFalse);
    expect(const QuranRef(surah: 2, ayah: 287).isValid, isFalse);
  });

  test('builds exact surah and Juz ranges', () {
    final fatiha = QuranRange.surah(1);
    expect(fatiha.start, const QuranRef(surah: 1, ayah: 1));
    expect(fatiha.end, const QuranRef(surah: 1, ayah: 7));
    expect(fatiha.ayahCount, 7);

    final juz30 = QuranRange.juz(30);
    expect(juz30.start, const QuranRef(surah: 78, ayah: 1));
    expect(juz30.end, const QuranRef(surah: 114, ayah: 6));
    expect(juz30.refs.length, greaterThan(500));
  });

  test('rejects reversed and invalid ranges', () {
    expect(
      QuranRange.between(surah: 2, startAyah: 255, endAyah: 254).isValid,
      isFalse,
    );
    expect(
      QuranRange.between(surah: 1, startAyah: 0, endAyah: 2).isValid,
      isFalse,
    );
  });

  test('roundtrips absolute ayah positions', () {
    final ref = QuranRef.fromAbsolute(QuranMetadata.totalAyahs);
    expect(ref, const QuranRef(surah: 114, ayah: 6));
    expect(ref.absoluteAyah, QuranMetadata.totalAyahs);
  });

  test('roundtrips references and ranges through shared JSON', () {
    const ref = QuranRef(surah: 2, ayah: 255);
    expect(ref.toJson(), {'surah': 2, 'ayah': 255});
    expect(QuranRef.fromJson(ref.toJson()), ref);

    const range = QuranRange(start: ref, end: QuranRef(surah: 2, ayah: 286));
    expect(range.toJson(), {
      'start': {'surah': 2, 'ayah': 255},
      'end': {'surah': 2, 'ayah': 286},
    });
    expect(QuranRange.fromJson(range.toJson()), range);
  });

  test('returns invalid references for malformed JSON without throwing', () {
    final malformedValues = <Map<String, dynamic>>[
      {},
      {'surah': '1', 'ayah': 1},
      {'surah': 1, 'ayah': '1'},
      {'surah': 0, 'ayah': 1},
      {'surah': 1, 'ayah': 0},
      {'surah': 115, 'ayah': 1},
      {'surah': 1, 'ayah': 8},
    ];

    for (final json in malformedValues) {
      expect(QuranRef.fromJson(json).isValid, isFalse, reason: '$json');
    }
  });

  test('returns invalid ranges for malformed JSON without throwing', () {
    final malformedValues = <Map<String, dynamic>>[
      {},
      {
        'start': {'surah': 1, 'ayah': 1},
      },
      {'start': null, 'end': null},
      {'start': '1:1', 'end': '1:2'},
      {
        'start': {'surah': '1', 'ayah': 1},
        'end': {'surah': 1, 'ayah': 2},
      },
      {
        'start': {'surah': 0, 'ayah': 0},
        'end': {'surah': 1, 'ayah': 2},
      },
      {
        'start': {'surah': 1, 'ayah': 5},
        'end': {'surah': 1, 'ayah': 4},
      },
    ];

    for (final json in malformedValues) {
      expect(QuranRange.fromJson(json).isValid, isFalse, reason: '$json');
    }
  });
}
