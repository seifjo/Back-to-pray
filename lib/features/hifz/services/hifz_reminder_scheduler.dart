import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/notification_service.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/hifz_reminder_planner.dart';
import '../models/hifz_enums.dart';
import '../models/hifz_reminders.dart';

class HifzReminderSyncResult {
  const HifzReminderSyncResult({
    required this.permissionGranted,
    required this.scheduledCount,
    required this.usedInexactAlarms,
    this.error,
  });

  final bool permissionGranted;
  final int scheduledCount;
  final bool usedInexactAlarms;
  final String? error;
}

abstract class HifzReminderGateway {
  Future<void> ensureReady();

  Future<bool> requestPermissions();

  Future<bool> schedule(
    HifzReminderOccurrence occurrence, {
    required String title,
    required String body,
  });

  Future<void> cancel(int id);
}

class NotificationServiceHifzReminderGateway implements HifzReminderGateway {
  NotificationServiceHifzReminderGateway({NotificationService? service})
    : _service = service ?? NotificationService();

  final NotificationService _service;

  @override
  Future<void> ensureReady() async {
    final result = await _service.ensureReady();
    if (!result.succeeded) {
      throw StateError(
        'Notification service initialization failed: ${result.error}',
      );
    }
  }

  @override
  Future<bool> requestPermissions() async {
    await ensureReady();
    return _service.requestPermissions();
  }

  @override
  Future<bool> schedule(
    HifzReminderOccurrence occurrence, {
    required String title,
    required String body,
  }) async {
    await ensureReady();
    final localizations = AppLocalizations(
      Locale(await HifzReminderScheduler._languageCode()),
    );
    return _service.scheduleZonedReminder(
      id: occurrence.id,
      title: title,
      body: body,
      when: occurrence.when,
      channelId: 'hifz_reminders',
      channelName: localizations.tr('hifzReminderChannelName'),
      channelDescription: localizations.tr('hifzReminderChannelDescription'),
      payload: occurrence.payload,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await ensureReady();
    await _service.cancelReminder(id);
  }
}

class HifzReminderScheduler {
  HifzReminderScheduler({required this.gateway, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final HifzReminderGateway gateway;
  final DateTime Function() _clock;
  HifzReminderSyncResult? _lastResult;

  HifzReminderSyncResult? get lastResult => _lastResult;

  Future<HifzReminderSyncResult> sync(
    HifzReminderPreferences preferences,
  ) async {
    try {
      await gateway.ensureReady();
    } catch (caught) {
      return _finish(
        HifzReminderSyncResult(
          permissionGranted: false,
          scheduledCount: 0,
          usedInexactAlarms: false,
          error: caught.toString(),
        ),
      );
    }

    String? error;
    for (var id = 4700; id <= 4713; id++) {
      try {
        await gateway.cancel(id);
      } catch (caught) {
        error ??= caught.toString();
      }
    }

    final enabled =
        preferences.memorizationEnabled || preferences.revisionEnabled;
    if (!enabled) {
      return _finish(
        HifzReminderSyncResult(
          permissionGranted: true,
          scheduledCount: 0,
          usedInexactAlarms: false,
          error: error,
        ),
      );
    }

    var permissionGranted = false;
    try {
      permissionGranted = await gateway.requestPermissions();
    } catch (caught) {
      error ??= caught.toString();
    }
    if (!permissionGranted) {
      return _finish(
        HifzReminderSyncResult(
          permissionGranted: false,
          scheduledCount: 0,
          usedInexactAlarms: false,
          error: error,
        ),
      );
    }

    final localizations = AppLocalizations(Locale(await _languageCode()));
    var scheduledCount = 0;
    var usedInexactAlarms = false;
    final occurrences = HifzReminderPlanner.plan(
      preferences: preferences,
      now: _clock(),
    );
    for (final occurrence in occurrences) {
      final copy = _copy(localizations, occurrence.kind);
      try {
        final exact = await gateway.schedule(
          occurrence,
          title: copy.title,
          body: copy.body,
        );
        scheduledCount++;
        usedInexactAlarms = usedInexactAlarms || !exact;
      } catch (caught) {
        error ??= caught.toString();
      }
    }
    return _finish(
      HifzReminderSyncResult(
        permissionGranted: true,
        scheduledCount: scheduledCount,
        usedInexactAlarms: usedInexactAlarms,
        error: error,
      ),
    );
  }

  HifzReminderSyncResult _finish(HifzReminderSyncResult result) {
    _lastResult = result;
    return result;
  }

  static ({String title, String body}) _copy(
    AppLocalizations localizations,
    HifzReminderKind kind,
  ) {
    final memorization = kind == HifzReminderKind.memorization;
    return (
      title: localizations.tr(
        memorization
            ? 'hifzReminderMemorizationTitle'
            : 'hifzReminderRevisionTitle',
      ),
      body: localizations.tr(
        memorization
            ? 'hifzReminderMemorizationBody'
            : 'hifzReminderRevisionBody',
      ),
    );
  }

  static Future<String> _languageCode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString('app_locale') == 'en' ? 'en' : 'ar';
  }
}
