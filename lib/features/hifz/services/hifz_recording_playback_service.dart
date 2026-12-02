import 'dart:io';

import 'package:just_audio/just_audio.dart';

class HifzPlaybackException implements Exception {
  const HifzPlaybackException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'HifzPlaybackException: $message';
}

class HifzRecordingPlaybackService {
  HifzRecordingPlaybackService({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  bool _loaded = false;

  Future<void> load(File file) async {
    _loaded = false;
    try {
      if (!await file.exists() || await file.length() == 0) {
        throw const HifzPlaybackException('Recording file is missing or empty.');
      }
      await _player.setFilePath(file.path);
      _loaded = true;
    } on HifzPlaybackException {
      rethrow;
    } catch (error) {
      throw HifzPlaybackException('Unable to load recording.', cause: error);
    }
  }

  Future<void> play() async {
    if (!_loaded) {
      throw const HifzPlaybackException('No recording is loaded.');
    }
    try {
      await _player.play();
    } catch (error) {
      throw HifzPlaybackException('Unable to play recording.', cause: error);
    }
  }

  Future<void> pause() async {
    if (!_loaded) return;
    try {
      await _player.pause();
    } catch (error) {
      throw HifzPlaybackException('Unable to pause recording.', cause: error);
    }
  }

  Future<void> seek(Duration position) async {
    if (!_loaded) return;
    try {
      await _player.seek(position);
    } catch (error) {
      throw HifzPlaybackException('Unable to seek recording.', cause: error);
    }
  }

  Future<void> stop() async {
    _loaded = false;
    try {
      await _player.stop();
    } catch (error) {
      throw HifzPlaybackException('Unable to stop recording.', cause: error);
    }
  }

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  Future<void> dispose() => _player.dispose();
}
