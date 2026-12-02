import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/hifz_recording_files.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_recitation.dart';
import '../services/hifz_recorder_service.dart';
import '../services/hifz_recording_playback_service.dart';

enum HifzPlaybackState { idle, loading, playing, paused, error }

class HifzRecordingController extends ChangeNotifier {
  HifzRecordingController({
    required HifzRecorderService recorder,
    required HifzRecordingFiles files,
    required HifzRecordingPlaybackService playback,
    required Future<RecitationRecording> Function(RecitationRecording)
    addRecording,
    required Future<void> Function(String) deleteRecording,
    Future<void> Function()? pauseGlobalAudio,
    String Function()? idFactory,
    DateTime Function()? clock,
  }) : _recorder = recorder,
       _files = files,
       _playback = playback,
       _addRecording = addRecording,
       _deleteRecording = deleteRecording,
       _pauseGlobalAudio = pauseGlobalAudio,
       _idFactory = idFactory ?? (() => const Uuid().v4()),
       _clock = clock ?? DateTime.now {
    _positionSubscription = playback.positionStream.listen((position) {
      _playbackPosition = position;
      notifyListeners();
    });
    _durationSubscription = playback.durationStream.listen((duration) {
      _playbackDuration = duration;
      notifyListeners();
    });
  }

  final HifzRecorderService _recorder;
  final HifzRecordingFiles _files;
  final HifzRecordingPlaybackService _playback;
  final Future<RecitationRecording> Function(RecitationRecording) _addRecording;
  final Future<void> Function(String) _deleteRecording;
  final Future<void> Function()? _pauseGlobalAudio;
  final String Function() _idFactory;
  final DateTime Function() _clock;

  HifzRecorderState _state = HifzRecorderState.idle;
  QuranRange? _range;
  Duration _elapsed = Duration.zero;
  RecordingAmplitude _amplitude = const RecordingAmplitude(current: 0, max: 0);
  final List<double> _waveform = <double>[];
  RecitationRecording? _current;
  RecitationRecording? _pendingRecording;
  String? _relativePath;
  HifzPlaybackState _playbackState = HifzPlaybackState.idle;
  Duration _playbackPosition = Duration.zero;
  Duration? _playbackDuration;
  String? _error;
  Timer? _timer;
  StreamSubscription<RecordingAmplitude>? _amplitudeSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  bool _disposed = false;

  HifzRecorderState get state => _state;
  QuranRange? get selectedRange => _range;
  Duration get elapsed => _elapsed;
  RecordingAmplitude get amplitude => _amplitude;
  List<double> get waveform => List.unmodifiable(_waveform);
  RecitationRecording? get currentRecording => _current;
  bool get hasPendingRecording => _pendingRecording != null;
  HifzPlaybackState get playbackState => _playbackState;
  Duration get playbackPosition => _playbackPosition;
  Duration? get playbackDuration => _playbackDuration;
  String? get error => _error;

  bool get isRecording =>
      _state == HifzRecorderState.recording ||
      _state == HifzRecorderState.paused;

  bool get isStopping => _state == HifzRecorderState.stopping;

  bool get hasActiveTake => isRecording || isStopping;

  /// Clears transient recording and playback state without disposing services.
  ///
  /// An active take must be stopped and saved or discarded first. Pending
  /// metadata is cleared, but this method never deletes files itself.
  Future<void> reset() async {
    if (hasActiveTake) {
      throw StateError('Stop recording before resetting the controller.');
    }
    _timer?.cancel();
    _timer = null;
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    try {
      await _playback.stop();
    } catch (_) {}
    _range = null;
    _elapsed = Duration.zero;
    _amplitude = const RecordingAmplitude(current: 0, max: 0);
    _waveform.clear();
    _current = null;
    _pendingRecording = null;
    _relativePath = null;
    _playbackState = HifzPlaybackState.idle;
    _playbackPosition = Duration.zero;
    _playbackDuration = null;
    _error = null;
    _state = HifzRecorderState.idle;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> selectRange(QuranRange range) async {
    if (hasActiveTake) {
      throw StateError('Stop recording before changing its range.');
    }
    if (_pendingRecording != null) {
      throw StateError('Save or discard the pending recording first.');
    }
    if (!range.isValid) throw ArgumentError('Select a valid Quran range.');
    await _playback.stop();
    _range = range;
    _current = null;
    _pendingRecording = null;
    _relativePath = null;
    _waveform.clear();
    _elapsed = Duration.zero;
    _amplitude = const RecordingAmplitude(current: 0, max: 0);
    _error = null;
    _playbackState = HifzPlaybackState.idle;
    _playbackPosition = Duration.zero;
    _playbackDuration = null;
    notifyListeners();
  }

  Future<void> openRecording(RecitationRecording recording) async {
    if (hasActiveTake || _pendingRecording != null) return;
    await _playback.stop();
    _current = recording;
    _pendingRecording = null;
    _relativePath = recording.relativePath;
    _range = QuranRange(
      start: QuranRef(surah: recording.surah, ayah: recording.startAyah),
      end: QuranRef(surah: recording.surah, ayah: recording.endAyah),
    );
    _elapsed = Duration.zero;
    _amplitude = const RecordingAmplitude(current: 0, max: 0);
    _waveform.clear();
    _playbackState = HifzPlaybackState.idle;
    _playbackPosition = Duration.zero;
    _playbackDuration = null;
    _error = null;
    notifyListeners();
  }

  Future<void> start() async {
    if (isRecording ||
        _state == HifzRecorderState.stopping ||
        _pendingRecording != null) {
      return;
    }
    final range = _range;
    if (range == null) {
      _fail('hifzSelectRangeFirst');
      return;
    }
    _error = null;
    try {
      if (!await _recorder.hasPermission()) {
        _state = HifzRecorderState.permissionDenied;
        notifyListeners();
        return;
      }
      await _pauseGlobalAudio?.call();
      await _playback.stop();
      final id = _idFactory();
      final file = await _files.allocate(id);
      _relativePath = '$id.m4a';
      await _recorder.start(file.path);
      _elapsed = Duration.zero;
      _waveform.clear();
      _amplitude = const RecordingAmplitude(current: 0, max: 0);
      _current = null;
      _pendingRecording = null;
      _playbackState = HifzPlaybackState.idle;
      _playbackPosition = Duration.zero;
      _playbackDuration = null;
      _state = HifzRecorderState.recording;
      _startTimer();
      await _amplitudeSubscription?.cancel();
      _amplitudeSubscription = _recorder.amplitudeStream.listen((sample) {
        _amplitude = sample;
        _waveform.add(sample.current.clamp(0.0, 1.0));
        if (_waveform.length > 96) _waveform.removeAt(0);
        notifyListeners();
      });
      notifyListeners();
    } catch (_) {
      await _removeAllocatedFile();
      _state = HifzRecorderState.error;
      _error = 'hifzRecordStartFailed';
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (_state != HifzRecorderState.recording) return;
    try {
      await _recorder.pause();
      _timer?.cancel();
      _state = HifzRecorderState.paused;
      _error = null;
      notifyListeners();
    } catch (_) {
      _error = 'hifzRecordPauseFailed';
      notifyListeners();
    }
  }

  Future<void> resume() async {
    if (_state != HifzRecorderState.paused) return;
    try {
      await _recorder.resume();
      _state = HifzRecorderState.recording;
      _startTimer();
      _error = null;
      notifyListeners();
    } catch (_) {
      _error = 'hifzRecordResumeFailed';
      notifyListeners();
    }
  }

  Future<void> stop() async {
    if (!isRecording) return;
    final previousState = _state;
    _state = HifzRecorderState.stopping;
    _timer?.cancel();
    notifyListeners();
    final Duration duration;
    try {
      duration = await _recorder.stop();
    } catch (_) {
      _state = previousState;
      if (previousState == HifzRecorderState.recording) _startTimer();
      _error = 'hifzRecordStopFailed';
      notifyListeners();
      return;
    }
    try {
      await _amplitudeSubscription?.cancel();
    } catch (_) {}
    _amplitudeSubscription = null;
    try {
      final range = _range!;
      final relativePath = _relativePath!;
      final recording = RecitationRecording(
        id: relativePath.substring(0, relativePath.length - '.m4a'.length),
        surah: range.start.surah,
        startAyah: range.start.ayah,
        endAyah: range.end.ayah,
        durationMs: duration.inMilliseconds > 0
            ? duration.inMilliseconds
            : _elapsed.inMilliseconds,
        createdAt: _clock(),
        relativePath: relativePath,
        evaluationStatus: HifzRecognitionStatus.unavailable,
      );
      _pendingRecording = recording;
      await _savePending();
    } catch (_) {
      _state = HifzRecorderState.error;
      _error = 'hifzRecordSaveFailed';
      notifyListeners();
    }
  }

  Future<void> retrySave() async {
    if (_pendingRecording == null || hasActiveTake) return;
    await _savePending();
  }

  Future<void> discardPending() async {
    if (_pendingRecording == null || hasActiveTake) return;
    final path = _pendingRecording!.relativePath;
    try {
      await _playback.stop();
      await _files.delete(path);
      _pendingRecording = null;
      _relativePath = null;
      _state = HifzRecorderState.ready;
      _error = null;
      notifyListeners();
    } catch (_) {
      _error = 'hifzDeleteFailed';
      notifyListeners();
    }
  }

  Future<void> _savePending() async {
    final recording = _pendingRecording;
    if (recording == null) return;
    try {
      _current = await _addRecording(recording);
      _pendingRecording = null;
      _state = HifzRecorderState.ready;
      _error = null;
      notifyListeners();
    } catch (_) {
      _state = HifzRecorderState.error;
      _error = 'hifzRecordSaveFailed';
      notifyListeners();
    }
  }

  Future<void> playCurrent() async {
    final recording = _current;
    if (recording == null) return;
    _playbackState = HifzPlaybackState.loading;
    _error = null;
    notifyListeners();
    try {
      final file = await _files.resolve(recording.relativePath);
      await _playback.load(file);
      await _playback.play();
      _playbackState = HifzPlaybackState.playing;
      notifyListeners();
    } catch (_) {
      _playbackState = HifzPlaybackState.error;
      _error = 'hifzPlaybackFailed';
      notifyListeners();
    }
  }

  Future<void> pausePlayback() async {
    try {
      await _playback.pause();
      _playbackState = HifzPlaybackState.paused;
      notifyListeners();
    } catch (_) {
      _error = 'hifzPlaybackFailed';
      notifyListeners();
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await _playback.seek(position);
    } catch (_) {
      _playbackState = HifzPlaybackState.error;
      _error = 'hifzPlaybackFailed';
      notifyListeners();
    }
  }

  Future<void> deleteCurrent() async {
    final recording = _current;
    if (recording == null || hasActiveTake) return;
    try {
      await _playback.stop();
      await _files.delete(recording.relativePath);
      await _deleteRecording(recording.id);
      _current = null;
      _relativePath = null;
      _playbackState = HifzPlaybackState.idle;
      _error = null;
      notifyListeners();
    } catch (_) {
      _error = 'hifzDeleteFailed';
      notifyListeners();
    }
  }

  Future<void> _removeAllocatedFile() async {
    final path = _relativePath;
    _relativePath = null;
    if (path == null) return;
    try {
      await _files.delete(path);
    } catch (_) {}
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed += const Duration(seconds: 1);
      notifyListeners();
    });
  }

  void _fail(String key) {
    _error = key;
    notifyListeners();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    await _amplitudeSubscription?.cancel();
    await _positionSubscription?.cancel();
    await _durationSubscription?.cancel();
    try {
      if (isRecording) await _recorder.stop();
    } catch (_) {}
    try {
      await _recorder.dispose();
    } catch (_) {}
    try {
      await _playback.dispose();
    } catch (_) {}
    super.dispose();
  }
}
