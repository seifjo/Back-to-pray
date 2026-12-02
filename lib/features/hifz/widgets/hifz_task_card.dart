import 'package:flutter/material.dart';

import '../../../core/navigation/quran_navigation.dart';
import '../../../data/quran_data.dart';
import '../../../l10n/app_localizations.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_plan.dart';

String hifzTaskTypeLabel(BuildContext context, HifzTaskType type) =>
    context.tr('hifzTask${type.name}');

class HifzTaskCard extends StatelessWidget {
  const HifzTaskCard({super.key, required this.task, this.onPractice});

  final HifzDailyTask task;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    final start = task.range.start;
    final end = task.range.end;
    final surah = QuranData.surahs.firstWhere((s) => s.number == start.surah);
    final name = context.isArabic ? surah.name : surah.englishName;
    final range = start.surah == end.surah
        ? '${start.ayah}–${end.ayah}'
        : '${start.surah}:${start.ayah}–${end.surah}:${end.ayah}';
    return Card(
      key: Key('hifz-task-${task.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                task.status == HifzTaskStatus.completed
                    ? Icons.check_circle_rounded
                    : Icons.menu_book_rounded,
              ),
              title: Text('$name · $range'),
              subtitle: Text(
                '${hifzTaskTypeLabel(context, task.type)} · '
                '${context.tr('hifzEstimatedMinutes').replaceAll('{count}', '${(task.estimatedSeconds / 60).ceil()}')}',
              ),
              onTap: () => QuranNavigation.openAyah(
                context,
                surahNumber: start.surah,
                ayahNumber: start.ayah,
                ayahTo: start.surah == end.surah ? end.ayah : null,
              ),
            ),
            if (task.status == HifzTaskStatus.completed)
              Text(context.tr('hifzTaskCompleted'))
            else if (onPractice != null)
              FilledButton.tonalIcon(
                onPressed: onPractice,
                icon: const Icon(Icons.school_rounded),
                label: Text(context.tr('hifzPractice')),
              ),
          ],
        ),
      ),
    );
  }
}
