import 'dart:async';
import 'dart:math' as math;

import 'package:back_to_prayer/core/services/quran_service.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/models/quran.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_recognition_pipeline.dart';

/// Seconds allowed for each word when memorizing a new portion.
const int _newMemorizationSecondsPerWord = 8;

/// Seconds allowed for each word when revising an existing portion.
const int _revisionSecondsPerWord = 4;

/// Lower bounds that keep even the shortest ayah realistically plannable.
const int _minimumNewMemorizationSeconds = 45;
const int _minimumRevisionSeconds = 30;

/// Quranic pause marks that are not part of the recited words.
///
/// These are stripped only to count words; canonical text is never altered.
final RegExp _pauseMarks = RegExp('[\u06D6-\u06DC\u06DE-\u06E0\u06E9-\u06ED]');

final RegExp _whitespace = RegExp(r'\s+');

int _wordCount(String canonicalText) {
  final words = canonicalText
      .replaceAll(_pauseMarks, '')
      .trim()
      .split(_whitespace)
      .where((word) => word.isNotEmpty);
  return words.length;
}

/// Estimates the seconds needed to memorize [canonicalText] for the first time.
int estimateNewMemorizationSeconds(String canonicalText) {
  return math.max(
    _minimumNewMemorizationSeconds,
    _wordCount(canonicalText) * _newMemorizationSecondsPerWord,
  );
}

/// Estimates the seconds needed to revise an already memorized [canonicalText].
int estimateRevisionSeconds(String canonicalText) {
  return math.max(
    _minimumRevisionSeconds,
    _wordCount(canonicalText) * _revisionSecondsPerWord,
  );
}

/// Loads canonical Uthmani ayah text for planning from [QuranService].
///
/// This source never generates, rewrites, or caches Quran text itself; it only
/// selects the exact ayahs of the requested ranges and derives time estimates.
class HifzQuranSource implements QuranTextLoader {
  HifzQuranSource({QuranService? quranService})
    : _quranService = quranService ?? QuranService();

  final QuranService _quranService;

  /// Ensures each referenced surah is fetched at most once per source.
  ///
  /// Failed loads are evicted so a visible retry actually reloads the asset.
  final Map<int, Future<Surah>> _surahDetails = <int, Future<Surah>>{};

  /// Loads every ayah in [range] in canonical order.
  ///
  /// Throws [FormatException] when [range] is invalid instead of returning
  /// placeholder verses.
  @override
  Future<List<PlannableAyah>> load(QuranRange range) async {
    _validate(range);
    final refs = range.refs;
    // Start every surah fetch before awaiting so multi-surah ranges load
    // concurrently; indexing the results preserves canonical order.
    final texts = await Future.wait(refs.map(_canonicalTextFor));
    return <PlannableAyah>[
      for (var index = 0; index < refs.length; index++)
        PlannableAyah(
          ref: refs[index],
          canonicalText: texts[index],
          newSeconds: estimateNewMemorizationSeconds(texts[index]),
          revisionSeconds: estimateRevisionSeconds(texts[index]),
        ),
    ];
  }

  /// Loads the text of every ayah in [ranges] keyed by reference.
  ///
  /// Every range is validated before anything loads. The returned map keeps
  /// the first-seen order of references and never repeats a reference.
  ///
  /// Throws [FormatException] when any range is invalid.
  Future<Map<QuranRef, String>> loadRanges(List<QuranRange> ranges) async {
    for (final range in ranges) {
      _validate(range);
    }

    final texts = <QuranRef, String>{};
    for (final range in ranges) {
      for (final ref in range.refs) {
        if (texts.containsKey(ref)) continue;
        texts[ref] = await _canonicalTextFor(ref);
      }
    }
    return texts;
  }

  void _validate(QuranRange range) {
    if (!range.isValid) {
      throw FormatException(
        'Invalid Quran range ${range.start.surah}:${range.start.ayah}'
        '-${range.end.surah}:${range.end.ayah}',
        range.toJson().toString(),
      );
    }
  }

  Future<String> _canonicalTextFor(QuranRef ref) async {
    final surah = await _surahDetail(ref.surah);
    return surah.ayahs
        .firstWhere(
          (ayah) => ayah.number == ref.ayah,
          orElse: () => throw FormatException(
            'Ayah ${ref.surah}:${ref.ayah} is missing from the canonical text',
          ),
        )
        .text;
  }

  Future<Surah> _surahDetail(int surahNumber) {
    final existing = _surahDetails[surahNumber];
    if (existing != null) return existing;
    final future = _quranService.getSurahDetail(surahNumber);
    _surahDetails[surahNumber] = future;
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          if (identical(_surahDetails[surahNumber], future)) {
            _surahDetails.remove(surahNumber);
          }
        },
      ),
    );
    return future;
  }
}
