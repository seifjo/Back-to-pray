import 'package:back_to_prayer/data/quran_metadata.dart';

/// A canonical 1-indexed surah and ayah reference.
class QuranRef {
  const QuranRef({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  /// Serializes this reference using the shared Hifz JSON field names.
  Map<String, dynamic> toJson() => {'surah': surah, 'ayah': ayah};

  /// Parses a reference without throwing; malformed values become `0:0`.
  factory QuranRef.fromJson(Map<String, dynamic> json) {
    final surah = json['surah'];
    final ayah = json['ayah'];
    if (surah is! int || ayah is! int) {
      return const QuranRef(surah: 0, ayah: 0);
    }
    return QuranRef(surah: surah, ayah: ayah);
  }

  bool get isValid =>
      surah >= 1 &&
      surah <= QuranMetadata.ayahsPerSurah.length &&
      ayah >= 1 &&
      ayah <= QuranMetadata.ayahsPerSurah[surah - 1];

  /// The 1-indexed position in the Quran, or -1 for an invalid reference.
  int get absoluteAyah {
    if (!isValid) return -1;
    return QuranMetadata.cumulativeAyahs[surah - 1] + ayah;
  }

  /// Converts a 1-indexed absolute position to its canonical reference.
  ///
  /// Positions outside the Quran produce an invalid `0:0` reference.
  factory QuranRef.fromAbsolute(int absoluteAyah) {
    if (absoluteAyah < 1 || absoluteAyah > QuranMetadata.totalAyahs) {
      return const QuranRef(surah: 0, ayah: 0);
    }

    final cumulativeAyahs = QuranMetadata.cumulativeAyahs;
    for (int surah = 1; surah <= QuranMetadata.ayahsPerSurah.length; surah++) {
      final surahStart = cumulativeAyahs[surah - 1];
      final surahEnd = cumulativeAyahs[surah];
      if (absoluteAyah <= surahEnd) {
        return QuranRef(surah: surah, ayah: absoluteAyah - surahStart);
      }
    }

    return const QuranRef(surah: 0, ayah: 0);
  }

  @override
  bool operator ==(Object other) =>
      other is QuranRef && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => Object.hash(surah, ayah);
}

/// An inclusive range of canonical Quran references.
class QuranRange {
  const QuranRange({required this.start, required this.end});

  final QuranRef start;
  final QuranRef end;

  /// Serializes this inclusive range using the shared Hifz wire shape.
  Map<String, dynamic> toJson() => {
    'start': start.toJson(),
    'end': end.toJson(),
  };

  /// Parses a range without throwing; malformed endpoints become invalid refs.
  factory QuranRange.fromJson(Map<String, dynamic> json) {
    final rawStart = json['start'];
    final rawEnd = json['end'];
    return QuranRange(
      start: rawStart is Map<String, dynamic>
          ? QuranRef.fromJson(rawStart)
          : const QuranRef(surah: 0, ayah: 0),
      end: rawEnd is Map<String, dynamic>
          ? QuranRef.fromJson(rawEnd)
          : const QuranRef(surah: 0, ayah: 0),
    );
  }

  factory QuranRange.surah(int surahNumber) {
    final isValidSurahNumber =
        surahNumber >= 1 && surahNumber <= QuranMetadata.ayahsPerSurah.length;
    final ayahCount = isValidSurahNumber
        ? QuranMetadata.ayahsPerSurah[surahNumber - 1]
        : 0;

    return QuranRange(
      start: QuranRef(surah: surahNumber, ayah: 1),
      end: QuranRef(surah: surahNumber, ayah: ayahCount),
    );
  }

  factory QuranRange.juz(int juzNumber) {
    const boundaries = QuranMetadata.juzBoundaries;
    if (juzNumber < 1 || juzNumber > boundaries.length) {
      return const QuranRange(
        start: QuranRef(surah: 0, ayah: 0),
        end: QuranRef(surah: 0, ayah: 0),
      );
    }

    final boundary = boundaries[juzNumber - 1];
    final start = QuranRef(surah: boundary[0], ayah: boundary[1]);
    final QuranRef end;
    if (juzNumber < boundaries.length) {
      final nextBoundary = boundaries[juzNumber];
      final nextStart = QuranRef(surah: nextBoundary[0], ayah: nextBoundary[1]);
      end = QuranRef.fromAbsolute(nextStart.absoluteAyah - 1);
    } else {
      end = QuranRef.fromAbsolute(QuranMetadata.totalAyahs);
    }

    return QuranRange(start: start, end: end);
  }

  factory QuranRange.between({
    required int surah,
    required int startAyah,
    required int endAyah,
  }) {
    return QuranRange(
      start: QuranRef(surah: surah, ayah: startAyah),
      end: QuranRef(surah: surah, ayah: endAyah),
    );
  }

  bool get isValid =>
      start.isValid && end.isValid && start.absoluteAyah <= end.absoluteAyah;

  int get ayahCount => isValid ? end.absoluteAyah - start.absoluteAyah + 1 : 0;

  bool contains(QuranRef ref) {
    if (!isValid || !ref.isValid) return false;
    return ref.absoluteAyah >= start.absoluteAyah &&
        ref.absoluteAyah <= end.absoluteAyah;
  }

  List<QuranRef> get refs {
    if (!isValid) return const [];
    final firstAyah = start.absoluteAyah;
    final lastAyah = end.absoluteAyah;
    return List<QuranRef>.generate(
      lastAyah - firstAyah + 1,
      (index) => QuranRef.fromAbsolute(firstAyah + index),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QuranRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
