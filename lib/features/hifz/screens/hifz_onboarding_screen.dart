import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../data/quran_reciters_catalog.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/adaptive_planner.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_profile.dart';
import '../providers/hifz_provider.dart';
import '../widgets/hifz_range_picker.dart';

/// Six-step memorization setup used for first-time onboarding and later edits.
///
/// First-run onboarding is rendered inline by `HifzFeatureScreen` and must not
/// pop when it finishes: the provider rebuild swaps it for `HifzHomeScreen`.
/// The editor opened from the home screen pops back to home instead, which is
/// why that instance is created with [isEditor].
class HifzOnboardingScreen extends StatefulWidget {
  const HifzOnboardingScreen({super.key, this.isEditor = false});

  /// True when this screen was pushed from [HifzHomeScreen] to edit answers.
  final bool isEditor;

  @override
  State<HifzOnboardingScreen> createState() => _HifzOnboardingScreenState();
}

class _HifzOnboardingScreenState extends State<HifzOnboardingScreen> {
  static const int _stepCount = 6;
  static const List<int> _minutePresets = [15, 30, 45, 60];
  static const _pageCurve = Curves.easeOutCubic;
  static const _pageDuration = Duration(milliseconds: 260);

  final PageController _pages = PageController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _customMinutes = TextEditingController();

  late final String _goalId;
  late final int _initialMinutes;
  late HifzMemorizationLevel _level;
  late List<QuranRange> _memorized;
  late List<QuranRange> _reviseFirst;
  int? _minutePreset;
  late Set<int> _studyDays;
  late TimeOfDay _studyTime;
  late bool _separateSessions;
  late HifzGoalType _goalType;
  late List<QuranRange> _goalRanges;
  DateTime? _targetDate;
  late HifzPortionMode _portionMode;
  late int _groupSize;
  late String _reciterId;
  late int _repetitions;

  int _index = 0;
  String? _stepErrorKey;
  bool _saving = false;
  Future<List<PlannerResult>>? _preview;

  void _loadPreview() {
    _preview = context.read<HifzProvider>().previewInitialPlan(
      profile: _profile(completed: false),
      goal: _goal(),
      preferences: _preferences(),
      selections: _selections(),
    );
    unawaited(
      _preview!.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {},
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final state = context.read<HifzProvider>().state;
    final profile = state.profile;
    final preferences = state.preferences;
    final goal = state.goal;

    _name.text = profile?.displayName ?? '';
    _level = profile?.level ?? HifzMemorizationLevel.beginner;
    _memorized = List<QuranRange>.of(state.selections.memorized);
    _reviseFirst = List<QuranRange>.of(state.selections.reviseFirst);
    _initialMinutes = preferences.dailyMinutes;
    _minutePreset = _minutePresets.contains(preferences.dailyMinutes)
        ? preferences.dailyMinutes
        : null;
    if (_minutePreset == null) {
      _customMinutes.text = '${preferences.dailyMinutes}';
    }
    _studyDays = preferences.studyDays.isEmpty
        ? {1, 2, 3, 4, 5}
        : preferences.studyDays.toSet();
    _studyTime = TimeOfDay(
      hour: preferences.studyTimeMinutes ~/ 60,
      minute: preferences.studyTimeMinutes % 60,
    );
    _separateSessions = preferences.separateSessions;
    _portionMode = preferences.portionMode;
    _groupSize = preferences.groupSize;
    _reciterId =
        QuranRecitersCatalog.all.any(
          (reciter) => reciter.id == preferences.reciterId,
        )
        ? preferences.reciterId
        : QuranRecitersCatalog.defaultReciterId;
    _repetitions = preferences.repetitions;
    _goalType = goal?.type ?? HifzGoalType.surah;
    _goalRanges = goal == null
        ? <QuranRange>[]
        : List<QuranRange>.of(goal.targetRanges);
    _targetDate = goal?.targetDate;
    _goalId = goal?.id ?? const Uuid().v4();
  }

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _customMinutes.dispose();
    super.dispose();
  }

  String? get _displayName {
    final value = _name.text.trim();
    return value.isEmpty ? null : value;
  }

  int? get _minutes {
    final preset = _minutePreset;
    if (preset != null) return preset;
    final parsed = int.tryParse(_customMinutes.text.trim());
    if (parsed == null || parsed < 10 || parsed > 180) return null;
    return parsed;
  }

  bool get _goalUsesRanges =>
      _goalType == HifzGoalType.surah ||
      _goalType == HifzGoalType.juz ||
      _goalType == HifzGoalType.multipleJuz;

  HifzProfile _profile({required bool completed}) {
    return HifzProfile(
      displayName: _displayName,
      level: _level,
      onboardingCompleted: completed,
    );
  }

  HifzGoal _goal() {
    return HifzGoal(
      id: _goalId,
      type: _goalType,
      targetRanges: _goalUsesRanges
          ? List<QuranRange>.of(_goalRanges)
          : const <QuranRange>[],
      targetDate: _targetDate,
    );
  }

  HifzPreferences _preferences() {
    return HifzPreferences(
      // Never invent a value the user did not choose: an unparseable custom
      // entry falls back to the minutes that were stored when this screen
      // opened. Completion still re-validates step 3 before saving.
      dailyMinutes: _minutes ?? _initialMinutes,
      studyDays: _studyDays.toList()..sort(),
      studyTimeMinutes: _studyTime.hour * 60 + _studyTime.minute,
      separateSessions: _separateSessions,
      portionMode: _portionMode,
      groupSize: _groupSize,
      reciterId: _reciterId,
      repetitions: _repetitions,
    );
  }

  MemorizationSelections _selections() {
    return MemorizationSelections(
      memorized: List<QuranRange>.of(_memorized),
      reviseFirst: List<QuranRange>.of(_reviseFirst),
    );
  }

  String? _validateStep(int index) {
    switch (index) {
      case 2:
        if (_minutes == null) return 'hifzValidationMinutes';
        if (_studyDays.isEmpty) return 'hifzValidationStudyDays';
        return null;
      case 3:
        if (_goalUsesRanges && _goalRanges.isEmpty) {
          return 'hifzValidationGoalRequired';
        }
        return null;
      case 4:
        if (_groupSize < 1 || _groupSize > 20) {
          return 'hifzValidationGroupSize';
        }
        if (_repetitions < 1 || _repetitions > 20) {
          return 'hifzValidationRepetitions';
        }
        return null;
      default:
        return null;
    }
  }

  void _showMessage(String key) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<bool> _saveDraft() async {
    final provider = context.read<HifzProvider>();
    try {
      await provider.saveOnboardingDraft(
        profile: _profile(completed: false),
        goal: _index >= 3 ? _goal() : null,
        preferences: _preferences(),
        selections: _selections(),
      );
      return true;
    } catch (_) {
      if (mounted) _showMessage('hifzSaveDraftFailed');
      return false;
    }
  }

  Future<void> _next() async {
    if (_saving) return;
    final errorKey = _validateStep(_index);
    if (errorKey != null) {
      setState(() => _stepErrorKey = errorKey);
      return;
    }
    setState(() => _stepErrorKey = null);

    if (_index < _stepCount - 1) {
      setState(() => _saving = true);
      final saved = await _saveDraft();
      if (!mounted) return;
      setState(() => _saving = false);
      if (!saved) return;
      setState(() {
        _index += 1;
        if (_index == _stepCount - 1) _loadPreview();
      });
      await _pages.animateToPage(
        _index,
        duration: _pageDuration,
        curve: _pageCurve,
      );
    } else {
      await _approve();
    }
  }

  Future<void> _approve() async {
    for (final index in const [2, 3, 4]) {
      final errorKey = _validateStep(index);
      if (errorKey != null) {
        setState(() {
          _index = index;
          _stepErrorKey = errorKey;
        });
        _pages.jumpToPage(index);
        return;
      }
    }

    final provider = context.read<HifzProvider>();
    setState(() => _saving = true);
    try {
      await provider.approveOnboarding(
        profile: _profile(completed: true),
        goal: _goal(),
        preferences: _preferences(),
        selections: _selections(),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('hifzCompleteFailed');
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.isEditor) Navigator.of(context).pop();
  }

  void _back() {
    if (_index == 0) return;
    setState(() {
      _index -= 1;
      _stepErrorKey = null;
    });
    _pages.animateToPage(_index, duration: _pageDuration, curve: _pageCurve);
  }

  Future<void> _pickStudyTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _studyTime,
    );
    if (picked == null || !mounted) return;
    setState(() => _studyTime = picked);
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() => _targetDate = picked);
  }

  String _levelLabel(HifzMemorizationLevel level) {
    return switch (level) {
      HifzMemorizationLevel.beginner => context.tr('hifzLevelBeginner'),
      HifzMemorizationLevel.surahs => context.tr('hifzLevelSurahs'),
      HifzMemorizationLevel.juz => context.tr('hifzLevelJuz'),
      HifzMemorizationLevel.extensive => context.tr('hifzLevelExtensive'),
    };
  }

  String _goalTypeLabel(HifzGoalType type) {
    return switch (type) {
      HifzGoalType.surah => context.tr('hifzGoalSurah'),
      HifzGoalType.juz => context.tr('hifzGoalJuz'),
      HifzGoalType.multipleJuz => context.tr('hifzGoalMultipleJuz'),
      HifzGoalType.completeQuran => context.tr('hifzGoalCompleteQuran'),
      HifzGoalType.maintain => context.tr('hifzGoalMaintain'),
    };
  }

  String _portionLabel(HifzPortionMode mode) {
    return switch (mode) {
      HifzPortionMode.ayah => context.tr('hifzPortionAyah'),
      HifzPortionMode.group => context.tr('hifzPortionGroup'),
      HifzPortionMode.custom => context.tr('hifzPortionCustom'),
    };
  }

  String _reciterName(String id) {
    for (final reciter in QuranRecitersCatalog.all) {
      if (reciter.id == id) {
        return context.isArabic ? reciter.nameAr : reciter.nameEn;
      }
    }
    return id;
  }

  String get _goalSummary {
    if (!_goalUsesRanges) return _goalTypeLabel(_goalType);
    final labels = _goalRanges
        .where((range) => range.isValid)
        .map(hifzRangeLabel)
        .join(' · ');
    if (labels.isEmpty) return context.tr('hifzNoGoal');
    return labels;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.tr('close'),
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          context.tr('hifzOnboardingTitle'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _StepHeader(index: _index, count: _stepCount),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) => setState(() => _index = index),
                children: [
                  _stepPage(0, _profileStep()),
                  _stepPage(1, _memorizationStep()),
                  _stepPage(2, _availabilityStep()),
                  _stepPage(3, _goalStep()),
                  _stepPage(4, _preferencesStep()),
                  _stepPage(5, _reviewStep()),
                ],
              ),
            ),
            if (_stepErrorKey != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  context.tr(_stepErrorKey!),
                  style: TextStyle(
                    color: scheme.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (_index > 0)
                    OutlinedButton.icon(
                      key: const Key('hifz-onboarding-back'),
                      onPressed: _saving ? null : _back,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(context.tr('previous')),
                    ),
                  FilledButton.icon(
                    key: const Key('hifz-onboarding-next'),
                    onPressed: _saving ? null : _next,
                    icon: Icon(
                      _index == _stepCount - 1
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                    ),
                    label: Text(
                      _index == _stepCount - 1
                          ? context.tr('hifzApprove')
                          : context.tr('next'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepPage(int index, Widget child) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('hifzStep${index + 1}Title'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('hifzStep${index + 1}Subtitle'),
            style: TextStyle(
              height: 1.45,
              color: scheme.onSurface.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _sectionLabel(String key) {
    return Text(
      context.tr(key),
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    );
  }

  Widget _profileStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: context.tr('hifzNameLabel'),
            hintText: context.tr('hifzNameHint'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel('hifzLevelLabel'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final level in HifzMemorizationLevel.values)
              ChoiceChip(
                label: Text(_levelLabel(level)),
                selected: _level == level,
                onSelected: (_) => setState(() => _level = level),
              ),
          ],
        ),
      ],
    );
  }

  Widget _memorizationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('hifzMemorizedLabel'),
        const SizedBox(height: 8),
        HifzRangePicker(
          ranges: _memorized,
          onChanged: (ranges) => setState(() => _memorized = ranges),
        ),
        const SizedBox(height: 22),
        _sectionLabel('hifzReviseFirstLabel'),
        const SizedBox(height: 8),
        HifzRangePicker(
          ranges: _reviseFirst,
          onChanged: (ranges) => setState(() => _reviseFirst = ranges),
        ),
      ],
    );
  }

  Widget _availabilityStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('hifzDailyMinutesLabel'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final minutes in _minutePresets)
              ChoiceChip(
                label: Text(switch (minutes) {
                  15 => context.tr('hifzMinutes10to15'),
                  30 => context.tr('hifzMinutes20to30'),
                  45 => context.tr('hifzMinutes45'),
                  _ => context.tr('hifzMinutes60'),
                }),
                selected: _minutePreset == minutes,
                onSelected: (_) => setState(() => _minutePreset = minutes),
              ),
            ChoiceChip(
              label: Text(context.tr('hifzMinutesCustom')),
              selected: _minutePreset == null,
              onSelected: (_) => setState(() => _minutePreset = null),
            ),
          ],
        ),
        if (_minutePreset == null) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customMinutes,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.tr('hifzCustomMinutesLabel'),
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 20),
        _sectionLabel('hifzStudyDaysLabel'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var day = 1; day <= 7; day++)
              FilterChip(
                label: Text(context.tr('hifzDay$day')),
                selected: _studyDays.contains(day),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _studyDays.add(day);
                  } else {
                    _studyDays.remove(day);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule_rounded),
          title: Text(context.tr('hifzPreferredTimeLabel')),
          trailing: Text(
            _studyTime.format(context),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          onTap: _pickStudyTime,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('hifzSeparateSessions')),
          subtitle: Text(context.tr('hifzSeparateSessionsHelp')),
          value: _separateSessions,
          onChanged: (value) => setState(() => _separateSessions = value),
        ),
      ],
    );
  }

  Widget _goalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('hifzGoalTypeLabel'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in HifzGoalType.values)
              ChoiceChip(
                label: Text(_goalTypeLabel(type)),
                selected: _goalType == type,
                onSelected: (_) => setState(() => _goalType = type),
              ),
          ],
        ),
        if (_goalUsesRanges) ...[
          const SizedBox(height: 20),
          _sectionLabel('hifzTargetRangesLabel'),
          const SizedBox(height: 8),
          HifzRangePicker(
            ranges: _goalRanges,
            onChanged: (ranges) => setState(() => _goalRanges = ranges),
          ),
        ],
        const SizedBox(height: 20),
        _sectionLabel('hifzTargetDateLabel'),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                _targetDate == null
                    ? context.tr('hifzTargetDateNone')
                    : MaterialLocalizations.of(
                        context,
                      ).formatCompactDate(_targetDate!),
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
            if (_targetDate == null)
              TextButton(
                onPressed: _pickTargetDate,
                child: Text(context.tr('hifzTargetDatePick')),
              )
            else
              IconButton(
                tooltip: context.tr('hifzTargetDateClear'),
                onPressed: () => setState(() => _targetDate = null),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
      ],
    );
  }

  Widget _preferencesStep() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('hifzPortionModeLabel'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mode in HifzPortionMode.values)
              ChoiceChip(
                label: Text(_portionLabel(mode)),
                selected: _portionMode == mode,
                onSelected: (_) => setState(() => _portionMode = mode),
              ),
          ],
        ),
        if (_portionMode == HifzPortionMode.group) ...[
          const SizedBox(height: 4),
          _CounterRow(
            label: context.tr('hifzGroupSizeLabel'),
            value: _groupSize,
            onChanged: (value) => setState(() => _groupSize = value),
          ),
        ],
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _reciterId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: context.tr('hifzReciterLabel'),
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final reciter in QuranRecitersCatalog.all)
              DropdownMenuItem(
                value: reciter.id,
                child: Text(
                  context.isArabic ? reciter.nameAr : reciter.nameEn,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _reciterId = value);
          },
        ),
        _CounterRow(
          label: context.tr('hifzRepetitionsLabel'),
          value: _repetitions,
          onChanged: (value) => setState(() => _repetitions = value),
        ),
        const SizedBox(height: 12),
        Card(
          color: scheme.secondary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.layers_clear_rounded,
                      size: 20,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('hifzPortionPage'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('hifzPortionPageUnavailable'),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: scheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewStep() {
    final scheme = Theme.of(context).colorScheme;
    final minutes = _minutes ?? _initialMinutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_preview != null)
          FutureBuilder<List<PlannerResult>>(
            future: _preview,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(context.tr('hifzPlanFailed')),
                        TextButton(
                          onPressed: () => setState(_loadPreview),
                          child: Text(context.tr('retry')),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                );
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.tr('hifzWeekPreview'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final day in snapshot.data!)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            MaterialLocalizations.of(
                              context,
                            ).formatMediumDate(day.plan.startDate.toLocal()),
                          ),
                          subtitle: Text(
                            context
                                .tr('hifzEstimatedMinutes')
                                .replaceAll(
                                  '{count}',
                                  '${(day.plan.tasks.fold<int>(0, (sum, t) => sum + t.estimatedSeconds) / 60).ceil()}',
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                _ReviewRow(
                  label: context.tr('hifzReviewName'),
                  value: _displayName ?? context.tr('hifzHomeNameFallback'),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewLevel'),
                  value: _levelLabel(_level),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewGoal'),
                  value: _goalSummary,
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewMinutes'),
                  value: context
                      .tr('hifzMinutesValue')
                      .replaceAll('{count}', '$minutes'),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewDays'),
                  value: (List<int>.of(_studyDays)..sort())
                      .map((day) => context.tr('hifzDay$day'))
                      .join(' · '),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewTime'),
                  value: _studyTime.format(context),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewReciter'),
                  value: _reciterName(_reciterId),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewRepetitions'),
                  value: '$_repetitions',
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewPortion'),
                  value: _portionLabel(_portionMode),
                ),
                _ReviewRow(
                  label: context.tr('hifzReviewSeparateSessions'),
                  value: _separateSessions
                      ? context.tr('hifzYes')
                      : context.tr('hifzNo'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: scheme.secondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('hifzReviewHonestNote'),
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('hifzTargetDateLabel'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          _targetDate == null
              ? context.tr('hifzTargetDateNone')
              : MaterialLocalizations.of(
                  context,
                ).formatCompactDate(_targetDate!),
          style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.7)),
        ),
      ],
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context
                .tr('hifzStepOf')
                .replaceAll('{current}', '${index + 1}')
                .replaceAll('{total}', '$count'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var step = 0; step < count; step++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: step == count - 1 ? 0 : 4,
                    ),
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: step <= index
                            ? scheme.primary
                            : scheme.onSurface.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          tooltip: context.tr('hifzDecrease'),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          tooltip: context.tr('hifzIncrease'),
          onPressed: value < 20 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
