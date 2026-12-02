import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../models/hifz_reminders.dart';
import '../providers/hifz_provider.dart';
import '../providers/hifz_recording_controller.dart';
import '../services/hifz_reminder_scheduler.dart';
import 'hifz_onboarding_screen.dart';

/// Hifz-only settings for setup, reminders, privacy, and local deletion.
///
/// The shared controller is required so clear-all can refuse to run during an
/// active take and can reset transient playback/recording state after deletion.
class HifzSettingsScreen extends StatefulWidget {
  const HifzSettingsScreen({super.key, required this.recordingController});

  final HifzRecordingController recordingController;

  @override
  State<HifzSettingsScreen> createState() => _HifzSettingsScreenState();
}

class _HifzSettingsScreenState extends State<HifzSettingsScreen> {
  late HifzReminderPreferences _draft;
  bool _savingReminders = false;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    _draft = context.read<HifzProvider>().state.reminders;
  }

  void _updateDraft(HifzReminderPreferences next) {
    setState(() {
      _draft = next;
    });
  }

  void _toggleDay(int day) {
    final days = _draft.activeDays.toSet();
    if (!days.remove(day)) days.add(day);
    _updateDraft(_draft.copyWith(activeDays: days.toList()));
  }

  Future<void> _pickTime(
    int initialMinutes,
    ValueChanged<int> onChanged,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initialMinutes ~/ 60,
        minute: initialMinutes % 60,
      ),
    );
    if (picked != null && mounted) {
      onChanged(picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _saveReminders() async {
    if (_savingReminders || _clearing) return;
    final provider = context.read<HifzProvider>();
    setState(() => _savingReminders = true);
    try {
      await provider.updateReminders(_draft);
      if (!mounted) return;
      setState(() {
        _savingReminders = false;
      });
      _showMessage(context.tr('hifzRemindersSaved'));
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingReminders = false);
      _showMessage(context.tr('hifzRemindersSaveFailed'), error: true);
    }
  }

  Future<void> _confirmClearAll() async {
    if (_clearing || _savingReminders) return;
    if (_showRecordingGuardIfNeeded()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('hifzClearAllTitle')),
        content: Text(dialogContext.tr('hifzClearAllExplanation')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('cancel')),
          ),
          FilledButton(
            key: const Key('hifz-confirm-clear'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.tr('hifzClearAllConfirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (_showRecordingGuardIfNeeded()) return;

    final provider = context.read<HifzProvider>();
    setState(() => _clearing = true);
    try {
      await provider.clearAllHifzData();
      await widget.recordingController.reset();
      if (!mounted) return;
      setState(() => _clearing = false);
      _showMessage(context.tr('hifzClearAllSuccess'));
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _clearing = false);
      _showMessage(context.tr('hifzClearAllFailed'), error: true);
    }
  }

  bool _showRecordingGuardIfNeeded() {
    if (!widget.recordingController.hasActiveTake) return false;
    _showMessage(context.tr('hifzClearAllRecordingGuard'), error: true);
    return true;
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  String _formatTime(BuildContext context, int minutesAfterMidnight) {
    final time = TimeOfDay(
      hour: minutesAfterMidnight ~/ 60,
      minute: minutesAfterMidnight % 60,
    );
    return MaterialLocalizations.of(context).formatTimeOfDay(time);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HifzProvider>();
    final controlsEnabled = !_savingReminders && !_clearing;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifzSettingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _SectionCard(
            title: context.tr('hifzSettingsSetupTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('hifzSettingsSetupBody')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('hifz-open-setup-editor'),
                  onPressed: controlsEnabled
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const HifzOnboardingScreen(isEditor: true),
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(context.tr('hifzSettingsOpenSetup')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzRemindersTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('hifzRemindersBody')),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('hifz-memorization-reminder-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzMemorizationReminder')),
                  subtitle: Text(context.tr('hifzMemorizationReminderTime')),
                  value: _draft.memorizationEnabled,
                  onChanged: controlsEnabled
                      ? (value) => _updateDraft(
                          _draft.copyWith(memorizationEnabled: value),
                        )
                      : null,
                ),
                ListTile(
                  key: const Key('hifz-memorization-reminder-time'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzMemorizationReminderTime')),
                  subtitle: Text(
                    _formatTime(context, _draft.memorizationTimeMinutes),
                  ),
                  trailing: const Icon(Icons.schedule_outlined),
                  onTap: controlsEnabled
                      ? () => _pickTime(
                          _draft.memorizationTimeMinutes,
                          (minutes) => _updateDraft(
                            _draft.copyWith(memorizationTimeMinutes: minutes),
                          ),
                        )
                      : null,
                ),
                const Divider(height: 24),
                SwitchListTile(
                  key: const Key('hifz-revision-reminder-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzRevisionReminder')),
                  subtitle: Text(context.tr('hifzRevisionReminderTime')),
                  value: _draft.revisionEnabled,
                  onChanged: controlsEnabled
                      ? (value) => _updateDraft(
                          _draft.copyWith(revisionEnabled: value),
                        )
                      : null,
                ),
                ListTile(
                  key: const Key('hifz-revision-reminder-time'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzRevisionReminderTime')),
                  subtitle: Text(
                    _formatTime(context, _draft.revisionTimeMinutes),
                  ),
                  trailing: const Icon(Icons.schedule_outlined),
                  onTap: controlsEnabled
                      ? () => _pickTime(
                          _draft.revisionTimeMinutes,
                          (minutes) => _updateDraft(
                            _draft.copyWith(revisionTimeMinutes: minutes),
                          ),
                        )
                      : null,
                ),
                const Divider(height: 24),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.tr('hifzReminderDays'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        key: Key('hifz-reminder-day-$day'),
                        label: Text(context.tr('hifzDay$day')),
                        selected: _draft.activeDays.contains(day),
                        onSelected: controlsEnabled
                            ? (_) => _toggleDay(day)
                            : null,
                      ),
                  ],
                ),
                const Divider(height: 24),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.tr('hifzQuietHours'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 4),
                Text(context.tr('hifzQuietHoursHelp')),
                ListTile(
                  key: const Key('hifz-quiet-hours-start'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzQuietHoursStart')),
                  subtitle: Text(
                    _formatTime(context, _draft.quietStartMinutes),
                  ),
                  trailing: const Icon(Icons.bedtime_outlined),
                  onTap: controlsEnabled
                      ? () => _pickTime(
                          _draft.quietStartMinutes,
                          (minutes) => _updateDraft(
                            _draft.copyWith(quietStartMinutes: minutes),
                          ),
                        )
                      : null,
                ),
                ListTile(
                  key: const Key('hifz-quiet-hours-end'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('hifzQuietHoursEnd')),
                  subtitle: Text(_formatTime(context, _draft.quietEndMinutes)),
                  trailing: const Icon(Icons.wb_sunny_outlined),
                  onTap: controlsEnabled
                      ? () => _pickTime(
                          _draft.quietEndMinutes,
                          (minutes) => _updateDraft(
                            _draft.copyWith(quietEndMinutes: minutes),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('hifz-save-reminders'),
                  onPressed: controlsEnabled ? _saveReminders : null,
                  icon: _savingReminders
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(context.tr('hifzSaveReminders')),
                ),
                if (provider.reminderStatus case final status?) ...[
                  const SizedBox(height: 12),
                  _ReminderStatus(status: status),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzPrivacyTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('hifzSettingsPrivacyBody')),
                const SizedBox(height: 12),
                Text(context.tr('hifzRecordingPrivacy')),
                const SizedBox(height: 12),
                Text(context.tr('hifzRecognitionUnavailable')),
                const SizedBox(height: 8),
                Text(context.tr('hifzRecognitionPrivacy')),
                const SizedBox(height: 8),
                Text(context.tr('hifzRecognitionNotTeacher')),
                const SizedBox(height: 12),
                Text(context.tr('hifzPortionPageUnavailable')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: context.tr('hifzClearAllTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('hifzClearAllExplanation')),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('hifz-clear-all'),
                  onPressed: controlsEnabled ? _confirmClearAll : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  icon: _clearing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_forever_outlined),
                  label: Text(context.tr('hifzClearAllConfirm')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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

class _ReminderStatus extends StatelessWidget {
  const _ReminderStatus({required this.status});

  final HifzReminderSyncResult status;

  @override
  Widget build(BuildContext context) {
    final messages = <String>[];
    if (status.error != null) {
      messages.add(context.tr('hifzReminderSyncFailed'));
    } else if (!status.permissionGranted) {
      messages.add(context.tr('hifzReminderPermissionDenied'));
    } else if (status.usedInexactAlarms) {
      messages.add(context.tr('hifzReminderInexact'));
      if (status.scheduledCount > 0) {
        messages.add(
          context
              .tr('hifzReminderScheduled')
              .replaceAll('{count}', '${status.scheduledCount}'),
        );
      }
    } else if (status.scheduledCount > 0) {
      messages.add(
        context
            .tr('hifzReminderScheduled')
            .replaceAll('{count}', '${status.scheduledCount}'),
      );
    } else {
      messages.add(context.tr('hifzReminderNone'));
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final message in messages)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(message),
            ),
        ],
      ),
    );
  }
}
