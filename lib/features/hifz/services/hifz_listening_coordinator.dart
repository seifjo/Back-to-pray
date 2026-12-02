import 'package:uuid/uuid.dart';

import '../../../core/services/islamic_audio_player.dart';
import '../../../core/services/quran_audio_catalog.dart';
import '../../../core/services/quran_offline_store.dart';
import '../../../data/quran_data.dart';
import '../../../data/quran_reciters_catalog.dart';
import '../../../models/islamic_audio.dart';
import '../domain/hifz_repetition_queue.dart';
import '../domain/quran_reference.dart';

/// Uses the shared player and stops only audio started by this session.
class HifzListeningCoordinator {
  HifzListeningCoordinator({
    required this.player,
    required this.reciterId,
    this.qualityKbps = 128,
    Future<String?> Function(QuranRef, String, int)? localPathFor,
  }) : _localPathFor = localPathFor ?? _savedAyahPath;

  final IslamicAudioPlayer player;
  final String reciterId;
  final int qualityKbps;
  final Future<String?> Function(QuranRef, String, int) _localPathFor;
  String? _sessionId;
  int _generation = 0;

  static Future<String?> _savedAyahPath(
    QuranRef ref,
    String reciterId,
    int quality,
  ) async {
    if (!await QuranOfflineStore.isAyahSaved(
      ref.absoluteAyah,
      reciterId: reciterId,
      qualityKbps: quality,
    )) {
      return null;
    }
    return (await QuranOfflineStore.ayahFile(
      ref.absoluteAyah,
      reciterId: reciterId,
      qualityKbps: quality,
    )).path;
  }

  Future<void> playRange(QuranRange range, {int repetitions = 1}) async {
    if (!range.isValid) {
      throw const FormatException('Invalid Hifz audio range.');
    }
    final generation = ++_generation;
    final matches = QuranRecitersCatalog.all.where((r) => r.id == reciterId);
    if (matches.isEmpty || !matches.first.hasAyahAudio) {
      throw StateError('Selected reciter has no ayah audio.');
    }
    final reciter = matches.first;
    final quality = reciter.resolveAyahBitrate(qualityKbps)!;
    final sources = <IslamicAudioTrack>[];
    final saved = <String, String?>{};
    for (final ref in range.refs) {
      final surah = QuranData.surahs.firstWhere((s) => s.number == ref.surah);
      final track = QuranAudioCatalog.ayah(
        surahNumber: ref.surah,
        surahNameEn: surah.englishName,
        surahNameAr: surah.name,
        ayahNumber: ref.ayah,
        absoluteAyah: ref.absoluteAyah,
        reciter: reciter,
        qualityKbps: quality,
      );
      if (track == null) throw StateError('Ayah audio unavailable.');
      sources.add(track);
      saved['${ref.absoluteAyah}'] = await _localPathFor(
        ref,
        reciter.id,
        quality,
      );
    }
    if (generation != _generation) return;
    final sessionId = const Uuid().v4();
    final queue = HifzRepetitionQueue.build(
      sourceTracks: sources,
      repetitions: repetitions,
      sessionId: sessionId,
    );
    if (queue.isEmpty) return;
    await player.setRepeatMode(IslamicRepeatMode.none);
    if (generation != _generation) return;
    await player.setShuffleEnabled(false);
    if (generation != _generation) return;
    _sessionId = sessionId;
    await player.playQueue(
      queue,
      localPaths: {
        for (final track in queue)
          if (saved.containsKey(track.extras['absoluteAyah']))
            track.id: saved[track.extras['absoluteAyah']],
      },
    );
    if (player.error != null) throw StateError(player.error!);
  }

  Future<void> stop() async {
    _generation++;
    final sessionId = _sessionId;
    _sessionId = null;
    if (sessionId != null &&
        player.current?.extras['hifzSessionId'] == sessionId) {
      await player.stop();
    }
  }
}
