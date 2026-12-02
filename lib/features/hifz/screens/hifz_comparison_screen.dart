import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/hifz_quran_source.dart';
import '../data/hifz_recording_files.dart';
import '../domain/plannable_ayah.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_recitation.dart';
import '../services/hifz_recording_playback_service.dart';
import '../services/speech_recognition_service.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_evaluation_sheet.dart';

class HifzComparisonScreen extends StatefulWidget {
  const HifzComparisonScreen({
    super.key,
    required this.recording,
    this.quranSource,
    this.recognitionService,
    this.playbackService,
    this.recordingFiles,
  });

  final RecitationRecording recording;
  final HifzQuranSource? quranSource;
  final SpeechRecognitionService? recognitionService;
  final HifzRecordingPlaybackService? playbackService;
  final HifzRecordingFiles? recordingFiles;

  @override
  State<HifzComparisonScreen> createState() => _HifzComparisonScreenState();
}

class _HifzComparisonScreenState extends State<HifzComparisonScreen> {
  late final HifzQuranSource _source;
  late final SpeechRecognitionService _recognition;
  late Future<List<PlannableAyah>> _ayahs;
  late Future<SpeechRecognitionAvailability> _availability;
  HifzRecordingPlaybackService? _playback;
  bool _playing = false;

  QuranRange get _range => QuranRange(
    start: QuranRef(
      surah: widget.recording.surah,
      ayah: widget.recording.startAyah,
    ),
    end: QuranRef(
      surah: widget.recording.surah,
      ayah: widget.recording.endAyah,
    ),
  );

  @override
  void initState() {
    super.initState();
    _source = widget.quranSource ?? HifzQuranSource();
    _recognition =
        widget.recognitionService ?? UnavailableSpeechRecognitionService();
    _ayahs = _source.load(_range);
    _availability = _recognition.availability();
  }

  @override
  void dispose() {
    if (widget.playbackService == null) {
      unawaited(_playback?.dispose() ?? Future<void>.value());
    }
    super.dispose();
  }

  Future<void> _replay() async {
    try {
      final playback = _playback ??=
          widget.playbackService ?? HifzRecordingPlaybackService();
      if (_playing) {
        await playback.pause();
        if (mounted) setState(() => _playing = false);
        return;
      }
      final files = widget.recordingFiles ?? HifzRecordingFiles();
      final file = await files.resolve(widget.recording.relativePath);
      await playback.load(file);
      await playback.play();
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('hifzPlaybackFailed'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzComparisonTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.mic),
              title: Text(context.tr('hifzRecordedRange')),
              subtitle: Text(
                _range.isValid
                    ? hifzRangeLabel(_range)
                    : context.tr('hifzRangeInvalid'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<SpeechRecognitionAvailability>(
            future: _availability,
            builder: (context, snapshot) {
              final availability = snapshot.data;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        availability == SpeechRecognitionAvailability.available
                            ? context.tr('hifzRecognitionAvailable')
                            : context.tr('hifzRecognitionUnavailable'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(context.tr('hifzRecognitionPrivacy')),
                      const SizedBox(height: 8),
                      Text(context.tr('hifzRecognitionNotTeacher')),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _replay,
            icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            label: Text(
              context.tr(_playing ? 'hifzPauseRecording' : 'hifzPlayRecording'),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('hifzCanonicalReference'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<PlannableAyah>>(
            future: _ayahs,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(context.tr('hifzTextLoadFailed'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final text = snapshot.data!
                  .map((ayah) => '${ayah.canonicalText} ﴿${ayah.ref.ayah}﴾')
                  .join('\n\n');
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    text,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: AppTheme.quranArabic,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => showHifzEvaluationSheet(
              context,
              range: _range,
              recordingId: widget.recording.id,
            ),
            icon: const Icon(Icons.fact_check),
            label: Text(context.tr('hifzManualEvaluation')),
          ),
        ],
      ),
    );
  }
}
