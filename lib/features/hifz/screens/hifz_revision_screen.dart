import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/quran_reference.dart';
import '../domain/revision_scheduler.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_plan.dart';
import '../models/hifz_revision.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../widgets/hifz_range_picker.dart';
import 'hifz_session_screen.dart';

class HifzRevisionScreen extends StatelessWidget {
  const HifzRevisionScreen({super.key, this.recordingController});

  final HifzRecordingController? recordingController;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HifzProvider>().state;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weak = weakVerses(state.mastery, now: now);
    final overdue = overdueVerses(state.mastery, now: now);
    final dueToday = state.mastery
        .where((entry) {
          final due = entry.nextRevisionDate?.toLocal();
          if (!entry.ref.isValid || due == null) return false;
          final day = DateTime(due.year, due.month, due.day);
          return !day.isBefore(today) && !day.isAfter(today);
        })
        .toList(growable: false);
    final recent =
        state.mastery
            .where((entry) {
              final practiced = entry.lastPracticeDate?.toLocal();
              return entry.ref.isValid &&
                  practiced != null &&
                  !practiced.isBefore(now.subtract(const Duration(days: 7)));
            })
            .toList(growable: false)
          ..sort((a, b) => b.lastPracticeDate!.compareTo(a.lastPracticeDate!));
    final history = state.revisionSessions.toList(growable: false)
      ..sort((a, b) => b.date.compareTo(a.date));
    final candidates = <QuranRef, VerseMastery>{
      for (final entry in [...weak, ...overdue, ...dueToday]) entry.ref: entry,
    };
    final next = candidates.isEmpty ? null : candidates.values.first;

    final rows = <_RevisionRow>[
      if (next != null) ...[
        _RevisionStartRow(next),
        const _RevisionGapRow(height: 20),
      ],
      ..._sectionRows(
        title: context.tr('hifzRevisionToday'),
        emptyText: context.tr('hifzRevisionEmptyToday'),
        items: [for (final entry in dueToday) _RevisionMasteryRow(entry)],
      ),
      ..._sectionRows(
        title: context.tr('hifzRevisionOverdue'),
        emptyText: context.tr('hifzNoOverdueVerses'),
        items: [for (final entry in overdue) _RevisionMasteryRow(entry)],
      ),
      ..._sectionRows(
        title: context.tr('hifzRevisionWeakSection'),
        emptyText: context.tr('hifzNoWeakVerses'),
        items: [for (final entry in weak) _RevisionMasteryRow(entry)],
      ),
      ..._sectionRows(
        title: context.tr('hifzRevisionRecent'),
        emptyText: context.tr('hifzRevisionEmptyRecent'),
        items: [for (final entry in recent) _RevisionMasteryRow(entry)],
      ),
      ..._sectionRows(
        title: context.tr('hifzRevisionHistory'),
        emptyText: context.tr('hifzRevisionEmptyHistory'),
        items: [for (final session in history) _RevisionHistoryRow(session)],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzRevisionTitle'))),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          return switch (row) {
            _RevisionStartRow(:final entry) => FilledButton.icon(
              key: const Key('hifz-start-revision'),
              onPressed: () => _startRevision(context, entry),
              icon: const Icon(Icons.replay_rounded),
              label: Text(context.tr('hifzStartRevision')),
            ),
            _RevisionHeaderRow(:final title) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            _RevisionEmptyRow(:final text) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(text),
            ),
            _RevisionMasteryRow(:final entry) => _masteryCard(context, entry),
            _RevisionHistoryRow(:final session) => _historyCard(
              context,
              session,
            ),
            _RevisionGapRow(:final height) => SizedBox(height: height),
          };
        },
      ),
    );
  }

  List<_RevisionRow> _sectionRows({
    required String title,
    required String emptyText,
    required List<_RevisionRow> items,
  }) {
    return [
      _RevisionHeaderRow(title),
      if (items.isEmpty) _RevisionEmptyRow(emptyText) else ...items,
      const _RevisionGapRow(height: 12),
    ];
  }

  Widget _masteryCard(BuildContext context, VerseMastery entry) {
    final due = entry.nextRevisionDate?.toLocal();
    final evaluation = context.tr(_evaluationKey(entry.lastEvaluation));
    return Card(
      child: ListTile(
        title: Text(
          hifzRangeLabel(QuranRange(start: entry.ref, end: entry.ref)),
        ),
        subtitle: Text(
          [
            context.tr('hifzLastEvaluation').replaceAll('{value}', evaluation),
            context
                .tr('hifzRevisionAttempts')
                .replaceAll('{count}', '${entry.revisionAttempts}'),
            if (due != null)
              context
                  .tr('hifzRevisionDue')
                  .replaceAll(
                    '{date}',
                    MaterialLocalizations.of(context).formatMediumDate(due),
                  ),
          ].join('\n'),
        ),
        isThreeLine: true,
        onTap: () => _startRevision(context, entry),
      ),
    );
  }

  String _evaluationKey(HifzEvaluation? evaluation) => switch (evaluation) {
    HifzEvaluation.mastered => 'hifzEvaluationMastered',
    HifzEvaluation.needsRevision => 'hifzEvaluationNeedsRevision',
    HifzEvaluation.notMastered => 'hifzEvaluationNotMastered',
    HifzEvaluation.notTested || null => 'hifzEvaluationNotTested',
  };

  Future<void> _startRevision(BuildContext context, VerseMastery entry) {
    final range = QuranRange(start: entry.ref, end: entry.ref);
    final task = HifzDailyTask(
      id: 'revision-${entry.ref.surah}-${entry.ref.ayah}',
      planId: 'revision',
      date: DateTime.now(),
      type: HifzTaskType.olderRevision,
      range: range,
      estimatedSeconds: 0,
      status: HifzTaskStatus.pending,
    );
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HifzSessionScreen(
          task: task,
          revisionMode: true,
          recordingController: recordingController,
        ),
      ),
    );
  }

  Widget _historyCard(BuildContext context, RevisionSession session) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.check_circle_outline_rounded),
        title: Text(hifzRangeLabel(session.range)),
        subtitle: Text(
          '${MaterialLocalizations.of(context).formatMediumDate(session.date.toLocal())}\n'
          '${context.tr('hifzRevisionProgress').replaceAll('{completed}', '${session.completed}').replaceAll('{total}', '${session.total}')}',
        ),
        isThreeLine: true,
      ),
    );
  }
}

sealed class _RevisionRow {
  const _RevisionRow();
}

class _RevisionStartRow extends _RevisionRow {
  const _RevisionStartRow(this.entry);

  final VerseMastery entry;
}

class _RevisionHeaderRow extends _RevisionRow {
  const _RevisionHeaderRow(this.title);

  final String title;
}

class _RevisionEmptyRow extends _RevisionRow {
  const _RevisionEmptyRow(this.text);

  final String text;
}

class _RevisionMasteryRow extends _RevisionRow {
  const _RevisionMasteryRow(this.entry);

  final VerseMastery entry;
}

class _RevisionHistoryRow extends _RevisionRow {
  const _RevisionHistoryRow(this.session);

  final RevisionSession session;
}

class _RevisionGapRow extends _RevisionRow {
  const _RevisionGapRow({required this.height});

  final double height;
}
