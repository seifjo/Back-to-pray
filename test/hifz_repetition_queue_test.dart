import 'package:back_to_prayer/core/services/quran_audio_catalog.dart';
import 'package:back_to_prayer/features/hifz/domain/hifz_repetition_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sources = [
    for (var ayah = 1; ayah <= 2; ayah++)
      QuranAudioCatalog.ayah(
        surahNumber: 1,
        surahNameEn: 'Al-Fatiha',
        surahNameAr: 'الفاتحة',
        ayahNumber: ayah,
        absoluteAyah: ayah,
      )!,
  ];

  test(
    'group repetition preserves order, audio, and metadata with unique identities',
    () {
      final queue = HifzRepetitionQueue.build(
        sourceTracks: sources,
        repetitions: 3,
        sessionId: 'session',
      );
      expect(queue, hasLength(6));
      expect(queue.map((t) => t.id).toSet(), hasLength(6));
      expect(queue.map((t) => t.extras['ayahNumber']), [
        '1',
        '2',
        '1',
        '2',
        '1',
        '2',
      ]);
      for (var i = 0; i < queue.length; i++) {
        expect(queue[i].streamUrl, sources[i % 2].streamUrl);
        expect(
          queue[i].extras['reciterId'],
          sources[i % 2].extras['reciterId'],
        );
        expect(queue[i].extras['hifzSessionId'], 'session');
      }
    },
  );

  test(
    'repetition is finite and new sessions cannot resume an old position',
    () {
      expect(
        HifzRepetitionQueue.build(sourceTracks: sources, repetitions: 0),
        isEmpty,
      );
      expect(
        HifzRepetitionQueue.build(sourceTracks: sources, repetitions: -2),
        isEmpty,
      );
      expect(
        HifzRepetitionQueue.build(sourceTracks: sources, repetitions: 999),
        hasLength(40),
      );
      final first = HifzRepetitionQueue.build(
        sourceTracks: sources,
        repetitions: 1,
        sessionId: 'a',
      );
      final next = HifzRepetitionQueue.build(
        sourceTracks: sources,
        repetitions: 1,
        sessionId: 'b',
      );
      expect(
        first
            .map((t) => t.id)
            .toSet()
            .intersection(next.map((t) => t.id).toSet()),
        isEmpty,
      );
    },
  );
}
