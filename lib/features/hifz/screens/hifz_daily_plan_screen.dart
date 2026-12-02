import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../models/hifz_enums.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../widgets/hifz_progress_header.dart';
import '../widgets/hifz_task_card.dart';
import 'hifz_session_screen.dart';

class HifzDailyPlanScreen extends StatefulWidget {
  const HifzDailyPlanScreen({super.key, this.recordingController});

  final HifzRecordingController? recordingController;

  @override
  State<HifzDailyPlanScreen> createState() => _HifzDailyPlanScreenState();
}

class _HifzDailyPlanScreenState extends State<HifzDailyPlanScreen> {
  bool _busy = false;

  Future<void> _generate() async {
    setState(() => _busy = true);
    final provider = context.read<HifzProvider>();
    try {
      if (provider.currentPlan == null) {
        await provider.generateInitialPlan();
      } else {
        await provider.regenerateFuturePlan(reason: 'daily_plan_refreshed');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('hifzPlanFailed'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HifzProvider>();
    final tasks = provider.todayTasks;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final overdue = provider.overdueTasks.length;
    final plan = provider.currentPlan;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzDailyPlan'))),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (provider.storageUnavailable)
                  Text(context.tr('hifzLoadErrorBody'))
                else ...[
                  if (plan == null)
                    Text(context.tr('hifzNoApprovedPlan'))
                  else ...[
                    HifzProgressHeader(
                      completed: tasks
                          .where((t) => t.status == HifzTaskStatus.completed)
                          .length,
                      total: tasks.length,
                      estimatedSeconds: tasks.fold(
                        0,
                        (sum, t) => sum + t.estimatedSeconds,
                      ),
                    ),
                    if (overdue > 0)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          context
                              .tr('hifzOverdueNotice')
                              .replaceAll('{count}', '$overdue'),
                        ),
                      ),
                    if (tasks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(context.tr('hifzRestDay')),
                      ),
                    for (final task in tasks)
                      HifzTaskCard(
                        task: task,
                        onPractice: _busy
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => HifzSessionScreen(
                                      task: task,
                                      recordingController:
                                          widget.recordingController,
                                    ),
                                  ),
                                );
                              },
                      ),
                    const SizedBox(height: 16),
                    Text(
                      context.tr('hifzWeekPreview'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (var offset = 0; offset < 7; offset++)
                      Builder(
                        builder: (context) {
                          final date = DateTime(
                            today.year,
                            today.month,
                            today.day + offset,
                          );
                          final dayTasks = plan.tasks.where((task) {
                            final local = task.date.toLocal();
                            return local.year == date.year &&
                                local.month == date.month &&
                                local.day == date.day &&
                                task.status != HifzTaskStatus.rescheduled &&
                                task.status != HifzTaskStatus.skipped;
                          });
                          return ListTile(
                            title: Text(
                              MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(date),
                            ),
                            subtitle: Text(
                              context
                                  .tr('hifzEstimatedMinutes')
                                  .replaceAll(
                                    '{count}',
                                    '${(dayTasks.fold<int>(0, (sum, t) => sum + t.estimatedSeconds) / 60).ceil()}',
                                  ),
                            ),
                          );
                        },
                      ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy || provider.needsOnboarding
                        ? null
                        : _generate,
                    icon: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: Text(
                      context.tr(
                        plan == null ? 'hifzGeneratePlan' : 'hifzRefreshPlan',
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
