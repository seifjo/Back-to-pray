import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/islamic_audio_player.dart';
import '../../../l10n/app_localizations.dart';
import '../data/hifz_recording_files.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../services/hifz_recorder_service.dart';
import '../services/hifz_recording_playback_service.dart';
import 'hifz_onboarding_screen.dart';
import 'hifz_shell.dart';

/// Entry destination for the Hifz feature.
///
/// Owns the single recording controller used by every tab and pushed session.
/// Loading, storage failure, onboarding, and the five-tab hub are chosen from
/// provider state. A failed load remains a valid, non-throwing destination.
class HifzFeatureScreen extends StatefulWidget {
  const HifzFeatureScreen({super.key, this.recordingController});

  /// Optional injection for tests and embedders. The feature disposes only a
  /// controller it created itself.
  final HifzRecordingController? recordingController;

  @override
  State<HifzFeatureScreen> createState() => _HifzFeatureScreenState();
}

class _HifzFeatureScreenState extends State<HifzFeatureScreen> {
  late final HifzRecordingController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<HifzProvider>();
    final player = context.read<IslamicAudioPlayer?>();
    _ownsController = widget.recordingController == null;
    _controller =
        widget.recordingController ??
        HifzRecordingController(
          recorder: RecordHifzRecorderService(),
          files: HifzRecordingFiles(),
          playback: HifzRecordingPlaybackService(),
          addRecording: provider.addRecording,
          deleteRecording: provider.deleteRecording,
          pauseGlobalAudio: player?.pause,
        );
  }

  @override
  void dispose() {
    if (_ownsController) unawaited(_controller.dispose());
    super.dispose();
  }

  void _guardRouteExit(bool didPop) {
    if (!didPop && _controller.hasActiveTake) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('hifzExitRecordingGuard'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: Consumer<HifzProvider>(
        builder: (context, provider, _) => _destination(provider),
      ),
      builder: (context, child) => PopScope(
        canPop: !_controller.hasActiveTake,
        onPopInvokedWithResult: (didPop, result) => _guardRouteExit(didPop),
        child: child!,
      ),
    );
  }

  Widget _destination(HifzProvider provider) {
    if (provider.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('hifzTitle'))),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 14),
              Text(context.tr('hifzLoading')),
            ],
          ),
        ),
      );
    }
    if (provider.storageUnavailable) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('hifzTitle'))),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  context.tr('hifzLoadErrorTitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('hifzLoadErrorBody'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.5,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (provider.needsOnboarding) {
      return const HifzOnboardingScreen();
    }
    return HifzShell(recordingController: _controller);
  }
}
