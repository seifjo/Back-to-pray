import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/hifz_statistics_calculator.dart';
import '../models/hifz_enums.dart';
import '../providers/hifz_provider.dart';
import '../widgets/hifz_activity_chart.dart';
import '../widgets/hifz_goal_progress_ring.dart';
import '../widgets/hifz_mastery_distribution.dart';

class HifzStatisticsScreen extends StatefulWidget {
  const HifzStatisticsScreen({super.key});

  @override
  State<HifzStatisticsScreen> createState() => _HifzStatisticsScreenState();
}

class _HifzStatisticsScreenState extends State<HifzStatisticsScreen> {
  int _periodDays = 7;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HifzProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzStatisticsTitle'))),
      body: _buildBody(context, provider, scheme),
    );
  }

  Widget _buildBody(
    BuildContext context,
    HifzProvider provider,
    ColorScheme scheme,
  ) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.storageUnavailable) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 48, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                context.tr('hifzLoadErrorTitle'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('hifzLoadErrorBody'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final now = DateTime.now();
    final statistics = HifzStatisticsCalculator.calculate(
      state: provider.state,
      now: now,
      periodDays: _periodDays,
    );
    final today = DateTime(now.year, now.month, now.day);
    final periodStart = DateTime(
      today.year,
      today.month,
      today.day - _periodDays + 1,
    );
    final overdueInPeriod = provider.state.tasks.where((task) {
      final day = task.date.toLocal();
      final date = DateTime(day.year, day.month, day.day);
      return (task.type == HifzTaskType.recentRevision ||
              task.type == HifzTaskType.olderRevision) &&
          task.status == HifzTaskStatus.pending &&
          !date.isBefore(periodStart) &&
          date.isBefore(today);
    }).length;
    final goalExplanation = statistics.goalAyahsTotal == 0
        ? context.tr('hifzGoalZeroExplanation')
        : context.tr('hifzMemorizedAyahs');
    final goalSemanticLabel = context
        .tr('hifzGoalSemantic')
        .replaceAll('{completed}', '${statistics.goalAyahsCompleted}')
        .replaceAll('{total}', '${statistics.goalAyahsTotal}')
        .replaceAll('{explanation}', goalExplanation);
    final masteryLabels = <HifzMasteryLevel, String>{
      HifzMasteryLevel.notAssessed: context.tr('hifzMasteryNotAssessed'),
      HifzMasteryLevel.practiced: context.tr('hifzMasteryPracticed'),
      HifzMasteryLevel.memorized: context.tr('hifzMasteryMemorized'),
      HifzMasteryLevel.mastered: context.tr('hifzMasteryMastered'),
      HifzMasteryLevel.needsRevision: context.tr('hifzMasteryNeedsRevision'),
    };
    final trackedAyahs = statistics.masteryDistribution.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    final activitySummary = context
        .tr('hifzActivitySummary')
        .replaceAll('{tasks}', '${statistics.completedTasksLast30Days}')
        .replaceAll(
          '{minutes}',
          '${_minutes(statistics.activityDays.fold<int>(0, (sum, day) => sum + day.practiceSeconds))}',
        );
    final hasActivity =
        statistics.completedTasksLast30Days > 0 ||
        statistics.activityDays.any((day) => day.practiceSeconds > 0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('hifzStatisticsSubtitle'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: context.tr('hifzGoalProgress'),
            child: Column(
              children: [
                HifzGoalProgressRing(
                  key: const Key('hifz-goal-progress'),
                  completed: statistics.goalAyahsCompleted,
                  total: statistics.goalAyahsTotal,
                  semanticLabel: goalSemanticLabel,
                ),
                const SizedBox(height: 12),
                Text(
                  context
                      .tr('hifzGoalAyahs')
                      .replaceAll(
                        '{completed}',
                        '${statistics.goalAyahsCompleted}',
                      )
                      .replaceAll('{total}', '${statistics.goalAyahsTotal}'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (statistics.goalAyahsTotal == 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.tr('hifzGoalZeroExplanation'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzMemorizedAyahs'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${statistics.memorizedAyahs}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                _LabelValue(
                  label: context
                      .tr('hifzMemorizedSurahs')
                      .replaceAll(
                        '{count}',
                        '${statistics.totalMemorizedSurahs}',
                      ),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzPartiallyMemorizedSurahs')
                      .replaceAll(
                        '{count}',
                        '${statistics.partiallyMemorizedSurahs}',
                      ),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzMemorizedJuz')
                      .replaceAll('{count}', '${statistics.totalMemorizedJuz}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzMasteryDistribution'),
            child: HifzMasteryDistribution(
              distribution: statistics.masteryDistribution,
              labels: masteryLabels,
              summary: context
                  .tr('hifzMasterySummary')
                  .replaceAll('{count}', '$trackedAyahs'),
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzRevisionHealth'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('hifzRevisionPeriod'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('hifz-period-7'),
                      label: Text(context.tr('hifzPeriod7')),
                      selected: _periodDays == 7,
                      onSelected: (_) => setState(() => _periodDays = 7),
                    ),
                    ChoiceChip(
                      key: const Key('hifz-period-30'),
                      label: Text(context.tr('hifzPeriod30')),
                      selected: _periodDays == 30,
                      onSelected: (_) => setState(() => _periodDays = 30),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  context
                      .tr('hifzRevisionCompletion')
                      .replaceAll(
                        '{completed}',
                        '${statistics.revisionTasksCompleted}',
                      )
                      .replaceAll('{due}', '${statistics.revisionTasksDue}'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _LabelValue(
                  label: overdueInPeriod == 1
                      ? context.tr('hifzOverdueRevisionTask')
                      : context
                            .tr('hifzOverdueRevisionTasks')
                            .replaceAll('{count}', '$overdueInPeriod'),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzWeakVersesCount')
                      .replaceAll('{count}', '${statistics.weakVerseCount}'),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzOverdueVersesCount')
                      .replaceAll('{count}', '${statistics.overdueVerseCount}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzActivity'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('hifzActivityLast30'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
                HifzActivityChart(
                  days: statistics.activityDays,
                  tasksLabel: context.tr('hifzTaskActivityLegend'),
                  practiceLabel: context.tr('hifzPracticeActivityLegend'),
                  summary: activitySummary,
                ),
                if (!hasActivity) ...[
                  const SizedBox(height: 12),
                  Text(context.tr('hifzActivityEmpty')),
                ],
                const SizedBox(height: 16),
                _MetricTile(
                  icon: Icons.timer_outlined,
                  label: context.tr('hifzActivePractice'),
                  value: context
                      .tr('hifzActivePracticeValue')
                      .replaceAll(
                        '{count}',
                        '${_minutes(statistics.totalPracticeSeconds)}',
                      ),
                  detail: context
                      .tr('hifzPracticeLast7')
                      .replaceAll(
                        '{count}',
                        '${_minutes(statistics.practiceSecondsLast7Days)}',
                      ),
                ),
                _MetricTile(
                  icon: Icons.mic_none_rounded,
                  label: context.tr('hifzRecordingTitle'),
                  value: statistics.recordingCount == 1
                      ? context.tr('hifzRecordingCountOne')
                      : context
                            .tr('hifzRecordingCount')
                            .replaceAll(
                              '{count}',
                              '${statistics.recordingCount}',
                            ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('hifzStreaks'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                _LabelValue(
                  label: context
                      .tr('hifzCurrentStreakValue')
                      .replaceAll('{count}', '${statistics.currentStreak}'),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzBestStreakValue')
                      .replaceAll('{count}', '${statistics.bestStreak}'),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzCompletedLast7')
                      .replaceAll(
                        '{count}',
                        '${statistics.completedTasksLast7Days}',
                      ),
                ),
                _LabelValue(
                  label: context
                      .tr('hifzCompletedLast30')
                      .replaceAll(
                        '{count}',
                        '${statistics.completedTasksLast30Days}',
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('hifzStatisticsNote'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }

  static int _minutes(int seconds) => (seconds / 60).round();
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _LabelValue extends StatelessWidget {
  const _LabelValue({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Text(label),
  );
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(detail!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
