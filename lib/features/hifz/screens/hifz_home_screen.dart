import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/quran_reciters_catalog.dart';
import '../../../l10n/app_localizations.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_profile.dart';
import '../providers/hifz_provider.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_onboarding_screen.dart';
import 'hifz_daily_plan_screen.dart';

/// Summary shown after onboarding approval.
///
/// Shows saved setup and opens the approved daily workload.
class HifzHomeScreen extends StatelessWidget {
  const HifzHomeScreen({super.key, this.onOpenDailyPlan, this.onOpenSettings});

  final VoidCallback? onOpenDailyPlan;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HifzProvider>();
    final state = provider.state;
    final profile = state.profile;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('hifzTitle')),
        actions: [
          IconButton(
            key: const Key('hifz-open-settings'),
            tooltip: context.tr('hifzOpenSettings'),
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: context.tr('hifzEditSetup'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const HifzOnboardingScreen(isEditor: true),
                ),
              );
            },
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _HeroCard(
            name: profile?.displayName ?? context.tr('hifzHomeNameFallback'),
            level: _levelLabel(context, profile?.level),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  _SummaryRow(
                    icon: Icons.flag_rounded,
                    label: context.tr('hifzHomeGoal'),
                    value: _goalSummary(context, state.goal),
                  ),
                  _SummaryRow(
                    icon: Icons.timer_outlined,
                    label: context.tr('hifzHomeDailyMinutes'),
                    value: context
                        .tr('hifzMinutesValue')
                        .replaceAll(
                          '{count}',
                          '${state.preferences.dailyMinutes}',
                        ),
                  ),
                  _SummaryRow(
                    icon: Icons.calendar_month_rounded,
                    label: context.tr('hifzHomeStudyDays'),
                    value: context
                        .tr('hifzDayCount')
                        .replaceAll(
                          '{count}',
                          '${state.preferences.studyDays.length}',
                        ),
                  ),
                  _SummaryRow(
                    icon: Icons.headphones_rounded,
                    label: context.tr('hifzHomeReciter'),
                    value: _reciterName(context, state.preferences.reciterId),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('hifz-open-daily-plan'),
              leading: const Icon(Icons.today_rounded),
              title: Text(context.tr('hifzDailyPlan')),
              subtitle: Text(
                provider.currentPlan == null
                    ? context.tr('hifzNoApprovedPlan')
                    : context
                          .tr('hifzTaskProgress')
                          .replaceAll(
                            '{done}',
                            '${provider.todayTasks.where((t) => t.status == HifzTaskStatus.completed).length}',
                          )
                          .replaceAll(
                            '{total}',
                            '${provider.todayTasks.length}',
                          ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap:
                  onOpenDailyPlan ??
                  () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const HifzDailyPlanScreen(),
                    ),
                  ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.accentGold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: 20,
                  color: AppTheme.accentGold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr('hifzPracticeCompletionNote'),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: scheme.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _levelLabel(
    BuildContext context,
    HifzMemorizationLevel? level,
  ) {
    return switch (level) {
      HifzMemorizationLevel.beginner => context.tr('hifzLevelBeginner'),
      HifzMemorizationLevel.surahs => context.tr('hifzLevelSurahs'),
      HifzMemorizationLevel.juz => context.tr('hifzLevelJuz'),
      HifzMemorizationLevel.extensive => context.tr('hifzLevelExtensive'),
      null => context.tr('hifzLevelBeginner'),
    };
  }

  static String _goalSummary(BuildContext context, HifzGoal? goal) {
    if (goal == null) return context.tr('hifzNoGoal');
    final typeLabel = switch (goal.type) {
      HifzGoalType.surah => context.tr('hifzGoalSurah'),
      HifzGoalType.juz => context.tr('hifzGoalJuz'),
      HifzGoalType.multipleJuz => context.tr('hifzGoalMultipleJuz'),
      HifzGoalType.completeQuran => context.tr('hifzGoalCompleteQuran'),
      HifzGoalType.maintain => context.tr('hifzGoalMaintain'),
    };
    if (goal.targetRanges.isEmpty) return typeLabel;
    final ranges = goal.targetRanges
        .where((range) => range.isValid)
        .map(hifzRangeLabel)
        .join(' · ');
    if (ranges.isEmpty) return typeLabel;
    return '$typeLabel · $ranges';
  }

  static String _reciterName(BuildContext context, String id) {
    for (final reciter in QuranRecitersCatalog.all) {
      if (reciter.id == id) {
        return context.isArabic ? reciter.nameAr : reciter.nameEn;
      }
    }
    // Never name a reciter the user did not choose.
    return context.tr('reciterUnavailable');
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.name, required this.level});

  final String name;
  final String level;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
              child: const Icon(
                Icons.menu_book_rounded,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('hifzHomeGreeting'),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      level,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryGreen,
                      ),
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
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.onSurface.withValues(alpha: 0.55)),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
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
