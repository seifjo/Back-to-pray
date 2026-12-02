import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/quran_navigation.dart';
import '../../../core/services/islamic_audio_player.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/quran_audio_settings_provider.dart';
import '../data/hifz_quran_source.dart';
import '../domain/plannable_ayah.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_plan.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../screens/hifz_recitation_screen.dart';
import '../services/hifz_listening_coordinator.dart';

class HifzSessionScreen extends StatefulWidget {
  const HifzSessionScreen({
    super.key,
    required this.task,
    this.revisionMode = false,
    this.quranSource,
    this.recordingController,
  });

  final HifzDailyTask task;
  final bool revisionMode;
  final HifzQuranSource? quranSource;
  final HifzRecordingController? recordingController;

  @override
  State<HifzSessionScreen> createState() => _HifzSessionScreenState();
}

class _HifzSessionScreenState extends State<HifzSessionScreen>
    with WidgetsBindingObserver {
  late final HifzQuranSource _source;
  late final HifzProvider _provider;
  late Future<List<PlannableAyah>> _ayahs;
  HifzListeningCoordinator? _listening;
  int _index = 0;
  late int _repetitions;
  bool _hidden = false;
  bool _group = false;
  bool _saving = false;
  bool _audioBusy = false;
  DateTime? _activeStartedAt;
  int _activeSeconds = 0;
  bool _practiceRecorded = false;

  @override
  void initState() {
    super.initState();
    _provider = context.read<HifzProvider>();
    _activeStartedAt = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    _source = widget.quranSource ?? HifzQuranSource();
    _ayahs = _loadAyahs();
    final preferences = context.read<HifzProvider>().state.preferences;
    _repetitions = preferences.repetitions;
    _group = preferences.portionMode != HifzPortionMode.ayah;
    _hidden =
        widget.revisionMode || widget.task.type == HifzTaskType.recitationTest;
    final player = context.read<IslamicAudioPlayer?>();
    if (player != null) {
      _listening = HifzListeningCoordinator(
        player: player,
        reciterId: preferences.reciterId,
        qualityKbps:
            context.read<QuranAudioSettingsProvider?>()?.ayahQualityKbps ?? 128,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_practiceRecorded) _activeStartedAt ??= DateTime.now();
    } else {
      _pausePracticeClock();
    }
  }

  void _pausePracticeClock() {
    final startedAt = _activeStartedAt;
    if (startedAt != null) {
      _activeSeconds += DateTime.now().difference(startedAt).inSeconds;
      _activeStartedAt = null;
    }
  }

  Future<void> _recordPractice() async {
    if (_practiceRecorded) return;
    _pausePracticeClock();
    if (_activeSeconds <= 0) return;
    _practiceRecorded = true;
    try {
      await _provider.recordPracticeSession(
        startedAt: DateTime.now().subtract(Duration(seconds: _activeSeconds)),
        endedAt: DateTime.now(),
        activeSeconds: _activeSeconds,
        taskId: widget.task.id,
      );
    } catch (_) {
      _practiceRecorded = false;
      rethrow;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_practiceRecorded) {
      _pausePracticeClock();
      if (_activeSeconds > 0) {
        unawaited(
          _provider
              .recordPracticeSession(
                startedAt: DateTime.now().subtract(
                  Duration(seconds: _activeSeconds),
                ),
                endedAt: DateTime.now(),
                activeSeconds: _activeSeconds,
                taskId: widget.task.id,
              )
              .catchError((Object _) {}),
        );
      }
    }
    unawaited(
      _listening?.stop().catchError((Object _) {}) ?? Future<void>.value(),
    );
    super.dispose();
  }

  Future<List<PlannableAyah>> _loadAyahs() {
    final future = _source.load(widget.task.range);
    // Attach immediately, including when retry fails before the next frame.
    unawaited(
      future.then<void>((_) {}, onError: (Object error, StackTrace stack) {}),
    );
    return future;
  }

  void _message(String key) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr(key))));
    }
  }

  Future<void> _play(List<PlannableAyah> ayahs) async {
    if (_listening == null) {
      _message('hifzAudioUnavailable');
      return;
    }
    setState(() => _audioBusy = true);
    try {
      await _listening!.playRange(
        _group
            ? widget.task.range
            : QuranRange(start: ayahs[_index].ref, end: ayahs[_index].ref),
        repetitions: _repetitions,
      );
    } catch (_) {
      _message('hifzAudioUnavailable');
    } finally {
      if (mounted) setState(() => _audioBusy = false);
    }
  }

  Future<void> _move(int index) async {
    try {
      await _listening?.stop();
    } catch (_) {
      _message('hifzAudioUnavailable');
    }
    if (mounted) setState(() => _index = index);
  }

  Future<void> _complete() async {
    setState(() => _saving = true);
    try {
      await _listening?.stop();
      if (!mounted) return;
      await _recordPractice();
      if (!mounted) return;
      if (widget.revisionMode) {
        await _provider.completeRevision(
          range: widget.task.range,
          completed: widget.task.range.refs.length,
          total: widget.task.range.refs.length,
        );
      } else {
        await _provider.completeTask(widget.task.id);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      _message('hifzTaskSaveFailed');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<HifzProvider>().state.tasks;
    final matching = tasks.where((task) => task.id == widget.task.id);
    final pending =
        widget.revisionMode ||
        (matching.isNotEmpty &&
            matching.first.status == HifzTaskStatus.pending);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzPractice'))),
      body: FutureBuilder<List<PlannableAyah>>(
        future: _ayahs,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.tr('hifzTextLoadFailed')),
                  TextButton(
                    onPressed: () => setState(() {
                      _ayahs = _loadAyahs();
                    }),
                    child: Text(context.tr('retry')),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final ayahs = snapshot.data!;
          if (ayahs.isEmpty) {
            return Center(child: Text(context.tr('hifzTextLoadFailed')));
          }
          final shown = _group ? ayahs : [ayahs[_index]];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                context
                    .tr('hifzSessionPosition')
                    .replaceAll(
                      '{current}',
                      '${_group ? ayahs.length : _index + 1}',
                    )
                    .replaceAll('{total}', '${ayahs.length}'),
              ),
              SwitchListTile(
                title: Text(context.tr('hifzGroupPractice')),
                value: _group,
                onChanged: _audioBusy || _saving
                    ? null
                    : (value) async {
                        await _move(_index);
                        if (mounted) setState(() => _group = value);
                      },
              ),
              OutlinedButton.icon(
                key: const Key('hifz-toggle-text'),
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
                label: Text(
                  context.tr(_hidden ? 'hifzRevealText' : 'hifzHideText'),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _hidden
                      ? Text(
                          context.tr('hifzTextHidden'),
                          textAlign: TextAlign.center,
                        )
                      : Text(
                          shown
                              .map((a) => '${a.canonicalText} ﴿${a.ref.ayah}﴾')
                              .join('\n\n'),
                          key: const Key('hifz-canonical-text'),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: AppTheme.quranArabic,
                        ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: _group || _index == 0 || _audioBusy || _saving
                        ? null
                        : () => _move(_index - 1),
                    child: Text(context.tr('previous')),
                  ),
                  OutlinedButton(
                    onPressed:
                        _group ||
                            _index == ayahs.length - 1 ||
                            _audioBusy ||
                            _saving
                        ? null
                        : () => _move(_index + 1),
                    child: Text(context.tr('next')),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _repetitions,
                decoration: InputDecoration(
                  labelText: context.tr('hifzReviewRepetitions'),
                ),
                items: [
                  for (var i = 1; i <= 20; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: _audioBusy
                    ? null
                    : (value) => setState(() => _repetitions = value!),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _audioBusy || _saving
                        ? null
                        : () => _play(ayahs),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(context.tr('hifzPlayRepeat')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await _listening?.stop();
                      } catch (_) {
                        _message('hifzAudioUnavailable');
                      }
                    },
                    icon: const Icon(Icons.stop),
                    label: Text(context.tr('hifzStopAudio')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('hifz-open-reader'),
                    onPressed: () => QuranNavigation.openAyah(
                      context,
                      surahNumber: widget.task.range.start.surah,
                      ayahNumber: widget.task.range.start.ayah,
                      ayahTo:
                          widget.task.range.start.surah ==
                              widget.task.range.end.surah
                          ? widget.task.range.end.ayah
                          : null,
                    ),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text(context.tr('hifzOpenReader')),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('hifz-open-recording'),
                    onPressed: _audioBusy || _saving
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            await _listening?.stop();
                            if (!mounted) return;
                            await navigator.push(
                              MaterialPageRoute<void>(
                                builder: (_) => HifzRecitationScreen(
                                  initialRange: widget.task.range,
                                  controller: widget.recordingController,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.mic),
                    label: Text(context.tr('hifzRecordRecitation')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(context.tr('hifzPracticeCompletionNote')),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('hifz-complete-task'),
                onPressed:
                    pending &&
                        !_saving &&
                        !_audioBusy &&
                        (_group || _index == ayahs.length - 1)
                    ? _complete
                    : null,
                icon: const Icon(Icons.check),
                label: Text(context.tr('hifzCompleteTask')),
              ),
            ],
          );
        },
      ),
    );
  }
}
