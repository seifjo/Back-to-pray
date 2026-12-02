import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/islamic_audio_player.dart';
import '../../../l10n/app_localizations.dart';
import '../data/hifz_recording_files.dart';
import '../domain/quran_reference.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../services/hifz_recorder_service.dart';
import '../services/hifz_recording_playback_service.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_daily_plan_screen.dart';
import 'hifz_home_screen.dart';
import 'hifz_recitation_screen.dart';
import 'hifz_revision_screen.dart';
import 'hifz_settings_screen.dart';
import 'hifz_statistics_screen.dart';

/// Persistent five-tab Hifz hub.
///
/// A supplied recording controller is owned by the caller and forwarded to
/// every route that can start recitation. Standalone use creates a controller
/// for the shell's lifetime. [IndexedStack] keeps each tab's navigation and
/// local state alive while the user moves between destinations.
class HifzShell extends StatefulWidget {
  const HifzShell({super.key, this.recordingController});

  final HifzRecordingController? recordingController;

  @override
  State<HifzShell> createState() => _HifzShellState();
}

class _HifzShellState extends State<HifzShell> {
  late final HifzRecordingController _controller;
  late final bool _ownsController;
  int _index = 0;
  List<QuranRange> _pendingRecitationRanges = <QuranRange>[];
  QuranRange? _explicitRecitationRange;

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

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HifzSettingsScreen(recordingController: _controller),
      ),
    );
  }

  QuranRange? _savedRecitationRange(HifzProvider provider) {
    final state = provider.state;
    return _firstValid(state.selections.reviseFirst) ??
        _firstValid(state.selections.memorized) ??
        _firstValid(state.goal?.targetRanges ?? const <QuranRange>[]);
  }

  QuranRange? _firstValid(Iterable<QuranRange> ranges) {
    for (final range in ranges) {
      if (range.isValid) return range;
    }
    return null;
  }

  Widget _recitationTab(HifzProvider provider) {
    final range = _savedRecitationRange(provider) ?? _explicitRecitationRange;
    if (range != null) {
      return HifzRecitationScreen(initialRange: range, controller: _controller);
    }
    return _RecitationRangeSelection(
      ranges: _pendingRecitationRanges,
      onChanged: (ranges) => setState(() => _pendingRecitationRanges = ranges),
      onOpen: () => setState(() {
        _explicitRecitationRange = _pendingRecitationRanges.first;
      }),
    );
  }

  void _selectDestination(int index) {
    if (index == 2) {
      final range =
          _savedRecitationRange(context.read<HifzProvider>()) ??
          _explicitRecitationRange;
      if (range != null &&
          !_controller.hasActiveTake &&
          !_controller.hasPendingRecording) {
        unawaited(_controller.selectRange(range));
      }
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HifzProvider>();
    return Scaffold(
      body: IndexedStack(
        key: const Key('hifz-tab-stack'),
        index: _index,
        children: [
          HifzHomeScreen(
            onOpenDailyPlan: () => setState(() => _index = 1),
            onOpenSettings: _openSettings,
          ),
          HifzDailyPlanScreen(recordingController: _controller),
          _recitationTab(provider),
          HifzRevisionScreen(recordingController: _controller),
          const HifzStatisticsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectDestination,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: context.tr('hifzHomeTitle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today_rounded),
            label: context.tr('hifzDailyPlan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.mic_none_rounded),
            selectedIcon: const Icon(Icons.mic_rounded),
            label: context.tr('hifzRecordingTitle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.replay_outlined),
            selectedIcon: const Icon(Icons.replay_rounded),
            label: context.tr('hifzRevisionTitle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            selectedIcon: const Icon(Icons.insights_rounded),
            label: context.tr('hifzStatisticsTitle'),
          ),
        ],
      ),
    );
  }
}

class _RecitationRangeSelection extends StatelessWidget {
  const _RecitationRangeSelection({
    required this.ranges,
    required this.onChanged,
    required this.onOpen,
  });

  final List<QuranRange> ranges;
  final ValueChanged<List<QuranRange>> onChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzRecordingTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('hifzRecitationNoSavedRange')),
          const SizedBox(height: 16),
          HifzRangePicker(ranges: ranges, onChanged: onChanged),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('hifz-open-recitation-range'),
            onPressed: ranges.isEmpty ? null : onOpen,
            icon: const Icon(Icons.mic_rounded),
            label: Text(context.tr('hifzOpenRecitationRange')),
          ),
          const SizedBox(height: 20),
          Text(context.tr('hifzPortionPageUnavailable')),
        ],
      ),
    );
  }
}
