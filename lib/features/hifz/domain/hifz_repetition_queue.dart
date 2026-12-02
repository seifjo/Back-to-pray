import '../../../models/islamic_audio.dart';

/// A finite queue; identities differ so repeats start at the beginning.
class HifzRepetitionQueue {
  const HifzRepetitionQueue._();

  static List<IslamicAudioTrack> build({
    required List<IslamicAudioTrack> sourceTracks,
    required int repetitions,
    String sessionId = 'practice',
  }) {
    final queue = <IslamicAudioTrack>[];
    for (var repeat = 0; repeat < repetitions.clamp(0, 20); repeat++) {
      for (var index = 0; index < sourceTracks.length; index++) {
        final track = sourceTracks[index];
        queue.add(
          IslamicAudioTrack(
            id: '${track.id}_hifz_${sessionId}_${repeat}_$index',
            kind: track.kind,
            titleEn: track.titleEn,
            titleAr: track.titleAr,
            artistEn: track.artistEn,
            artistAr: track.artistAr,
            streamUrl: track.streamUrl,
            licenseEn: track.licenseEn,
            licenseAr: track.licenseAr,
            coverAsset: track.coverAsset,
            durationSeconds: track.durationSeconds,
            extras: {...track.extras, 'hifzSessionId': sessionId},
          ),
        );
      }
    }
    return List.unmodifiable(queue);
  }
}
