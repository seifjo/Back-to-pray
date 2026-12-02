import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/quran_reference.dart';
import '../models/hifz_enums.dart';
import '../providers/hifz_provider.dart';

Future<bool> showHifzEvaluationSheet(
  BuildContext context, {
  required QuranRange range,
  String? recordingId,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _HifzEvaluationSheet(range: range, recordingId: recordingId),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr('hifzEvaluationSaved'))));
  }
  return saved ?? false;
}

class _HifzEvaluationSheet extends StatefulWidget {
  const _HifzEvaluationSheet({required this.range, this.recordingId});

  final QuranRange range;
  final String? recordingId;

  @override
  State<_HifzEvaluationSheet> createState() => _HifzEvaluationSheetState();
}

class _HifzEvaluationSheetState extends State<_HifzEvaluationSheet> {
  final TextEditingController _notes = TextEditingController();
  HifzEvaluation _evaluation = HifzEvaluation.mastered;
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await context.read<HifzProvider>().submitEvaluation(
        range: widget.range,
        recordingId: widget.recordingId,
        evaluation: _evaluation,
        notes: _notes.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('hifzEvaluationFailed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = <HifzEvaluation, String>{
      HifzEvaluation.mastered: 'hifzEvaluationMastered',
      HifzEvaluation.needsRevision: 'hifzEvaluationNeedsRevision',
      HifzEvaluation.notMastered: 'hifzEvaluationNotMastered',
      HifzEvaluation.notTested: 'hifzEvaluationNotTested',
    };
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('hifzEvaluationTitle'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            RadioGroup<HifzEvaluation>(
              groupValue: _evaluation,
              onChanged: _saving
                  ? (_) {}
                  : (value) {
                      if (value != null) setState(() => _evaluation = value);
                    },
              child: Column(
                children: [
                  for (final entry in options.entries)
                    RadioListTile<HifzEvaluation>(
                      value: entry.key,
                      enabled: !_saving,
                      title: Text(context.tr(entry.value)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              enabled: !_saving,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.tr('hifzEvaluationNotes'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('hifzEvaluationDisclaimer'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.save),
              label: Text(context.tr('hifzEvaluationSubmit')),
            ),
          ],
        ),
      ),
    );
  }
}
