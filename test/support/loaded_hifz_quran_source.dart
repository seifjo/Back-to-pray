import 'package:back_to_prayer/features/hifz/data/hifz_quran_source.dart';
import 'package:back_to_prayer/features/hifz/domain/plannable_ayah.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';

/// Real bundled text loaded before entering the widget test's fake clock.
class LoadedHifzQuranSource extends HifzQuranSource {
  LoadedHifzQuranSource(this.ayahs);
  final List<PlannableAyah> ayahs;

  @override
  Future<List<PlannableAyah>> load(QuranRange range) async => [
    for (final ref in range.refs) ayahs.firstWhere((a) => a.ref == ref),
  ];

  @override
  Future<Map<QuranRef, String>> loadRanges(List<QuranRange> ranges) async => {
    for (final range in ranges)
      for (final ayah in await load(range)) ayah.ref: ayah.canonicalText,
  };
}
