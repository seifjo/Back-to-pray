import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/islamic_audio_player.dart';
import '../../../l10n/app_localizations.dart';
import '../data/hifz_recording_files.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_recitation.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../services/hifz_recorder_service.dart';
import '../services/hifz_recording_playback_service.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_comparison_screen.dart';
import 'hifz_evaluation_sheet.dart';

class HifzRecitationScreen extends StatefulWidget {
  const HifzRecitationScreen({
    super.key,
    required this.initialRange,
    this.controller,
  });

  final QuranRange initialRange;
  final HifzRecordingController? controller;

  @override
  State<HifzRecitationScreen> createState() => _HifzRecitationScreenState();
}

class _HifzRecitationScreenState extends State<HifzRecitationScreen> {
  late final HifzRecordingController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<HifzProvider>();
    final player = context.read<IslamicAudioPlayer?>();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        HifzRecordingController(
          recorder: RecordHifzRecorderService(),
          files: HifzRecordingFiles(),
          playback: HifzRecordingPlaybackService(),
          addRecording: provider.addRecording,
          deleteRecording: provider.deleteRecording,
          pauseGlobalAudio: player?.pause,
        );
    if (!_controller.hasActiveTake && !_controller.hasPendingRecording) {
      unawaited(_controller.selectRange(widget.initialRange));
    }
  }

  @override
  void didUpdateWidget(covariant HifzRecitationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRange != widget.initialRange &&
        !_controller.hasActiveTake) {
      if (!_controller.hasActiveTake && !_controller.hasPendingRecording) {
        unawaited(_controller.selectRange(widget.initialRange));
      }
    }
  }

  @override
  void dispose() {
    if (_ownsController) unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('hifzDeleteRecording')),
        content: Text(context.tr('hifzDeleteRecordingConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.tr('hifzDeleteRecording')),
          ),
        ],
      ),
    );
    if (confirmed == true) await _controller.deleteCurrent();
  }

  Future<void> _review(RecitationRecording recording) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HifzComparisonScreen(recording: recording),
      ),
    );
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String? _errorKey() {
    final key = _controller.error;
    return key != null && key.startsWith('hifz') ? key : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzRecordingTitle'))),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(
                  hifzRangeLabel(
                    _controller.selectedRange ?? widget.initialRange,
                  ),
                ),
                subtitle: Text(context.tr('hifzRecordingPrivacy')),
              ),
            ),
            const SizedBox(height: 16),
            if (_controller.isRecording) ...[
              Text(
                _format(_controller.elapsed),
                key: const Key('hifz-recording-elapsed'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              HifzWaveform(samples: _controller.waveform),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (_controller.state == HifzRecorderState.recording)
                    FilledButton.tonalIcon(
                      onPressed: _controller.pause,
                      icon: const Icon(Icons.pause),
                      label: Text(context.tr('hifzRecordingPause')),
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed: _controller.resume,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(context.tr('hifzRecordingResume')),
                    ),
                  FilledButton.icon(
                    key: const Key('hifz-stop-recording'),
                    onPressed: _controller.stop,
                    icon: const Icon(Icons.stop),
                    label: Text(context.tr('hifzRecordingStop')),
                  ),
                ],
              ),
            ] else if (_controller.hasPendingRecording) ...[
              Text(context.tr('hifzRecordSaveFailed')),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _controller.retrySave,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('hifzRetrySave')),
              ),
              TextButton.icon(
                onPressed: _controller.discardPending,
                icon: const Icon(Icons.delete_outline),
                label: Text(context.tr('hifzDiscardRecording')),
              ),
            ] else ...[
              FilledButton.icon(
                key: const Key('hifz-start-recording'),
                onPressed: _controller.start,
                icon: const Icon(Icons.mic),
                label: Text(context.tr('hifzRecordingStart')),
              ),
              if (_controller.state == HifzRecorderState.permissionDenied) ...[
                const SizedBox(height: 12),
                Text(context.tr('hifzRecordingPermissionDenied')),
                Text(context.tr('hifzRecordingPermissionHelp')),
              ],
            ],
            if (_errorKey() case final key?) ...[
              const SizedBox(height: 12),
              Text(
                context.tr(key),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_controller.currentRecording case final recording?) ...[
              const SizedBox(height: 24),
              Text(
                context.tr('hifzRecordingSaved'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed:
                        _controller.playbackState == HifzPlaybackState.playing
                        ? _controller.pausePlayback
                        : _controller.playCurrent,
                    icon: Icon(
                      _controller.playbackState == HifzPlaybackState.playing
                          ? Icons.pause
                          : Icons.play_arrow,
                    ),
                    label: Text(
                      context.tr(
                        _controller.playbackState == HifzPlaybackState.playing
                            ? 'hifzPauseRecording'
                            : 'hifzPlayRecording',
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _review(recording),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(context.tr('hifzReviewRecording')),
                  ),
                  IconButton(
                    tooltip: context.tr('hifzDeleteRecording'),
                    onPressed: _confirmDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              if (_controller.playbackDuration != null &&
                  _controller.playbackDuration! > Duration.zero) ...[
                Slider(
                  value: _controller.playbackPosition.inMilliseconds
                      .clamp(0, _controller.playbackDuration!.inMilliseconds)
                      .toDouble(),
                  max: _controller.playbackDuration!.inMilliseconds.toDouble(),
                  onChanged: (value) =>
                      _controller.seek(Duration(milliseconds: value.round())),
                ),
              ],
            ],
            const SizedBox(height: 24),
            Text(context.tr('hifzRecognitionUnavailable')),
            const SizedBox(height: 8),
            Text(context.tr('hifzRecognitionPrivacy')),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => showHifzEvaluationSheet(
                context,
                range: _controller.selectedRange ?? widget.initialRange,
                recordingId: _controller.currentRecording?.id,
              ),
              icon: const Icon(Icons.fact_check),
              label: Text(context.tr('hifzManualEvaluation')),
            ),
          ],
        ),
      ),
    );
  }
}

class HifzWaveform extends StatelessWidget {
  const HifzWaveform({super.key, required this.samples});

  final List<double> samples;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 72,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WaveformPainter(
            samples: samples,
            color: scheme.primary,
            emptyColor: scheme.onSurface.withValues(alpha: 0.2),
          ),
          child: Semantics(
            label: context.tr('hifzRecordingTitle'),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.samples,
    required this.color,
    required this.emptyColor,
  });

  final List<double> samples;
  final Color color;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = samples.isEmpty ? emptyColor : color;
    if (samples.isEmpty) {
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        paint,
      );
      return;
    }
    final slot = size.width / 48;
    for (var index = 0; index < 48; index++) {
      final sampleIndex = samples.isEmpty
          ? 0
          : (index * samples.length ~/ 48).clamp(0, samples.length - 1);
      final amplitude = math.max(0.04, samples[sampleIndex]);
      final height = size.height * amplitude;
      final x = slot * index + slot / 2;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) =>
      oldDelegate.samples != samples || oldDelegate.color != color;
}
