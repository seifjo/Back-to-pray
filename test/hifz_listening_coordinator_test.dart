import 'dart:async';

import 'package:back_to_prayer/core/services/islamic_audio_player.dart';
import 'package:back_to_prayer/data/quran_reciters_catalog.dart';
import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';
import 'package:back_to_prayer/features/hifz/services/hifz_listening_coordinator.dart';
import 'package:back_to_prayer/models/islamic_audio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Player extends IslamicAudioPlayer {
  List<IslamicAudioTrack> started = [];
  Map<String, String?> paths = {};
  IslamicAudioTrack? active;
  int stops = 0;

  @override
  IslamicAudioTrack? get current => active;

  @override
  Future<void> playQueue(
    List<IslamicAudioTrack> tracks, {
    int startIndex = 0,
    Map<String, String?> localPaths = const {},
  }) async {
    started = tracks;
    paths = localPaths;
    active = tracks.first;
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'listening uses selected reciter, finite order, and each downloaded repeat path',
    () async {
      final player = _Player();
      addTearDown(player.dispose);
      final coordinator = HifzListeningCoordinator(
        player: player,
        reciterId: QuranRecitersCatalog.defaultReciterId,
        localPathFor: (ref, reciter, quality) async =>
            'private/${ref.absoluteAyah}.mp3',
      );
      await player.setRepeatMode(IslamicRepeatMode.all);
      await player.setShuffleEnabled(true);
      await coordinator.playRange(
        QuranRange.between(surah: 1, startAyah: 1, endAyah: 2),
        repetitions: 3,
      );
      expect(player.started, hasLength(6));
      expect(player.paths, hasLength(6));
      expect(player.repeatMode, IslamicRepeatMode.none);
      expect(player.shuffleEnabled, isFalse);
      for (final track in player.started) {
        expect(
          track.extras['reciterId'],
          QuranRecitersCatalog.defaultReciterId,
        );
        expect(
          player.paths[track.id],
          'private/${track.extras['absoluteAyah']}.mp3',
        );
      }
      await coordinator.stop();
      expect(player.stops, 1);
      await coordinator.stop();
      expect(player.stops, 1);
    },
  );

  test(
    'leaving practice does not stop replacement audio from another feature',
    () async {
      final player = _Player();
      addTearDown(player.dispose);
      final coordinator = HifzListeningCoordinator(
        player: player,
        reciterId: QuranRecitersCatalog.defaultReciterId,
        localPathFor: (_, reciter, quality) async => null,
      );
      await coordinator.playRange(QuranRange.surah(112));
      player.active = null; // Another feature has replaced the current track.
      await coordinator.stop();
      expect(player.stops, 0);
    },
  );

  test('stop during file lookup cancels playback before it starts', () async {
    final player = _Player();
    addTearDown(player.dispose);
    final lookup = Completer<String?>();
    final coordinator = HifzListeningCoordinator(
      player: player,
      reciterId: QuranRecitersCatalog.defaultReciterId,
      localPathFor: (_, reciter, quality) => lookup.future,
    );
    final playing = coordinator.playRange(
      QuranRange.between(surah: 1, startAyah: 1, endAyah: 1),
    );
    await coordinator.stop();
    lookup.complete(null);
    await playing;
    expect(player.started, isEmpty);
  });

  test(
    'unknown reciter fails without silently choosing another reciter',
    () async {
      final player = _Player();
      addTearDown(player.dispose);
      final coordinator = HifzListeningCoordinator(
        player: player,
        reciterId: 'unknown',
      );
      await expectLater(
        coordinator.playRange(QuranRange.surah(112)),
        throwsStateError,
      );
      expect(player.started, isEmpty);
    },
  );
}
