import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/quran_navigation.dart';
import '../../../core/services/islamic_audio_player.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/quran_audio_settings_provider.dart';
import '../data/hifz_quran_source.dart';
import '../domain/hifz_test_generator.dart';
import '../domain/plannable_ayah.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_plan.dart';
import '../providers/hifz_provider.dart';
import '../services/hifz_listening_coordinator.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_evaluation_sheet.dart';

class HifzTestScreen extends StatefulWidget {
  const HifzTestScreen({
    super.key,
    this.initialMode,
    this.quranSource,
    this.randomSeed,
  });

  final HifzTestMode? initialMode;
  final HifzQuranSource? quranSource;
  final int? randomSeed;

  @override
  State<HifzTestScreen> createState() => _HifzTestScreenState();
}

class _HifzTestScreenState extends State<HifzTestScreen> {
  late final HifzQuranSource _source;
  late final HifzProvider _provider;
  HifzTestMode? _selectedMode;
  bool _started = false;
  List<HifzTestQuestion> _questions = const [];
  int _index = 0;
  bool _revealed = false;
  bool _finishing = false;
  Future<List<PlannableAyah>>? _ayahs;
  HifzListeningCoordinator? _listening;

  static const _modeLabels = <HifzTestMode, String>{
    HifzTestMode.openBook: 'hifzTestOpenBook',
    HifzTestMode.closedBook: 'hifzTestClosedBook',
    HifzTestMode.missingAyah: 'hifzTestMissingAyah',
    HifzTestMode.randomMemorized: 'hifzTestRandomMemorized',
    HifzTestMode.fullSurah: 'hifzTestFullSurah',
    HifzTestMode.randomRange: 'hifzTestRandomRange',
    HifzTestMode.weakVerses: 'hifzTestWeakVerses',
  };

  @override
  void initState() {
    super.initState();
    _source = widget.quranSource ?? HifzQuranSource();
    _provider = context.read<HifzProvider>();
    _selectedMode = widget.initialMode;
    if (_selectedMode != null) _start(_selectedMode!);
    final preferences = _provider.state.preferences;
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
  void dispose() {
    unawaited(
      _listening?.stop().catchError((Object _) {}) ?? Future<void>.value(),
    );
    super.dispose();
  }

  List<MemorizationSegment> _scope() {
    final state = _provider.state;
    return <MemorizationSegment>[
      for (final segment in state.segments)
        if (segment.range.isValid) segment,
      for (final range in state.selections.memorized)
        if (range.isValid)
          MemorizationSegment(
            id: 'selected-${range.start.absoluteAyah}-${range.end.absoluteAyah}',
            range: range,
            status: HifzMasteryLevel.memorized,
            createdAt: DateTime.fromMillisecondsSinceEpoch(0),
            source: 'selection',
          ),
      for (final entry in state.mastery)
        if (entry.ref.isValid &&
            (entry.level == HifzMasteryLevel.memorized ||
                entry.level == HifzMasteryLevel.mastered))
          MemorizationSegment(
            id: 'mastery-${entry.ref.absoluteAyah}',
            range: QuranRange(start: entry.ref, end: entry.ref),
            status: entry.level,
            createdAt: DateTime.fromMillisecondsSinceEpoch(0),
            source: 'mastery',
          ),
    ];
  }

  void _start(HifzTestMode mode) {
    final questions = HifzTestGenerator.generate(
      mode: mode,
      scope: _scope(),
      mastery: _provider.state.mastery,
      randomSeed: widget.randomSeed,
    );
    setState(() {
      _selectedMode = mode;
      _started = true;
      _questions = questions;
      _index = 0;
      _revealed = false;
      _ayahs = questions.isEmpty ? null : _loadQuestion(questions.first);
    });
  }

  Future<List<PlannableAyah>> _loadQuestion(HifzTestQuestion question) {
    final prompt = question.promptRef;
    final loadPrompt = prompt != null && prompt != question.answerRef;
    return Future.wait([
      _source.load(question.range),
      if (loadPrompt) _source.load(QuranRange(start: prompt, end: prompt)),
    ]).then((parts) => parts.expand((ayahs) => ayahs).toList());
  }

  void _move(int index) {
    setState(() {
      _index = index;
      _revealed = false;
      _ayahs = _loadQuestion(_questions[index]);
    });
  }

  Future<void> _listen() async {
    final coordinator = _listening;
    if (coordinator == null) {
      _message('hifzAudioUnavailable');
      return;
    }
    try {
      await coordinator.playRange(
        _questions[_index].range,
        repetitions: _provider.state.preferences.repetitions,
      );
    } catch (_) {
      _message('hifzAudioUnavailable');
    }
  }

  void _message(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    try {
      await _listening?.stop();
      for (final question in _questions) {
        if (!mounted) return;
        final saved = await showHifzEvaluationSheet(
          context,
          range: question.range,
        );
        if (!saved) break;
      }
      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _started = false;
          _questions = const [];
          _selectedMode = null;
          _ayahs = null;
        });
      }
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final started = _started;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzTestsTitle'))),
      body: started ? _buildSession(context) : _buildMenu(context),
    );
  }

  Widget _buildMenu(BuildContext context) {
    final scope = _scope();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          scope.isEmpty
              ? context.tr('hifzTestEmpty')
              : scope
                    .map((segment) => hifzRangeLabel(segment.range))
                    .toSet()
                    .join(' · '),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        RadioGroup<HifzTestMode>(
          groupValue: _selectedMode,
          onChanged: (mode) {
            if (mode != null) setState(() => _selectedMode = mode);
          },
          child: Column(
            children: [
              for (final entry in _modeLabels.entries)
                RadioListTile<HifzTestMode>(
                  value: entry.key,
                  title: Text(context.tr(entry.value)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _selectedMode == null
              ? null
              : () => _start(_selectedMode!),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(context.tr('hifzStartTest')),
        ),
      ],
    );
  }

  Widget _buildSession(BuildContext context) {
    if (_questions.isEmpty) {
      return Center(child: Text(context.tr('hifzTestEmpty')));
    }
    final question = _questions[_index];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context
              .tr('hifzTestResult')
              .replaceAll('{current}', '${_index + 1}')
              .replaceAll('{total}', '${_questions.length}'),
        ),
        const SizedBox(height: 8),
        Text(
          hifzRangeLabel(question.range),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<PlannableAyah>>(
          future: _ayahs,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(context.tr('hifzTextLoadFailed'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final ayahs = snapshot.data!;
            final prompt = question.promptRef;
            final answer = question.answerRef;
            final showPrompt =
                prompt != null && answer != null && prompt != answer;
            final promptText = showPrompt
                ? ayahs
                      .where((ayah) => ayah.ref == prompt)
                      .map((ayah) => '${ayah.canonicalText} ﴿${ayah.ref.ayah}﴾')
                      .join('\n\n')
                : '';
            final answerText = ayahs
                .where((ayah) => question.range.contains(ayah.ref))
                .map((ayah) => '${ayah.canonicalText} ﴿${ayah.ref.ayah}﴾')
                .join('\n\n');
            final hidden = question.requiresHiddenText && !_revealed;
            return Column(
              children: [
                if (showPrompt)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        promptText,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: AppTheme.quranArabic,
                      ),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: hidden
                        ? Text(
                            context.tr('hifzTextHidden'),
                            textAlign: TextAlign.center,
                          )
                        : Text(
                            answerText,
                            key: const Key('hifz-test-canonical-text'),
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: AppTheme.quranArabic,
                          ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (question.requiresHiddenText)
              OutlinedButton.icon(
                onPressed: () => setState(() => _revealed = !_revealed),
                icon: Icon(_revealed ? Icons.visibility_off : Icons.visibility),
                label: Text(
                  context.tr(
                    _revealed ? 'hifzTestHideAnswer' : 'hifzTestAnswer',
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: _listen,
              icon: const Icon(Icons.headphones_rounded),
              label: Text(context.tr('hifzPlayRepeat')),
            ),
            OutlinedButton.icon(
              onPressed: () => QuranNavigation.openAyah(
                context,
                surahNumber: question.range.start.surah,
                ayahNumber: question.range.start.ayah,
                ayahTo: question.range.start.surah == question.range.end.surah
                    ? question.range.end.ayah
                    : null,
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(context.tr('hifzOpenReader')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_index < _questions.length - 1)
          FilledButton.tonalIcon(
            onPressed: () => _move(_index + 1),
            icon: const Icon(Icons.next_plan_rounded),
            label: Text(context.tr('next')),
          )
        else
          FilledButton.icon(
            key: const Key('hifz-finish-test'),
            onPressed: _finishing ? null : _finish,
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(context.tr('hifzTestFinish')),
          ),
      ],
    );
  }
}
