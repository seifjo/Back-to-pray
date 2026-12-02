import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/notification_preferences.dart';
import '../../models/prayer_times.dart';
import 'notification_preferences_store.dart';
import 'prayer_notification_planner.dart';
import 'recovery_reminder_planner.dart';

int worshipReminderNotificationId(String activityId) {
  final slot = activityId.hashCode & 0x3ff;
  if (slot >= 600 && slot <= 615) return 4800 + slot - 600;
  return 4100 + slot;
}

class NotificationInitializationResult {
  const NotificationInitializationResult({required this.succeeded, this.error});

  final bool succeeded;
  final String? error;
}

/// Schedules the five daily prayer reminders from calculated prayer times.
class NotificationService {
  static final NotificationService instance = NotificationService._();

  factory NotificationService({
    NotificationPreferencesStore? preferencesStore,
  }) {
    return instance;
  }

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final NotificationPreferencesStore _preferencesStore;

  static const String _channelName = 'Prayer times';
  static const String _channelDescription =
      'Reminders at calculated prayer times';

  bool _timezoneReady = false;
  bool _initialized = false;
  bool _permissionsRequested = false;
  String? _initializationError;
  Future<NotificationInitializationResult>? _initializationFuture;

  String? get initializationError => _initializationError;

  @visibleForTesting
  void resetForTest() {
    _timezoneReady = false;
    _initialized = false;
    _permissionsRequested = false;
    _initializationError = null;
    _initializationFuture = null;
  }

  NotificationService._({NotificationPreferencesStore? preferencesStore})
    : _preferencesStore = preferencesStore ?? NotificationPreferencesStore();

  Future<void> initialize() async {
    final result = await ensureReady();
    if (result.succeeded && !_permissionsRequested) {
      _permissionsRequested = true;
      await requestPermissions();
    }
  }

  Future<NotificationInitializationResult> ensureReady() {
    if (_initialized) {
      return Future.value(
        const NotificationInitializationResult(succeeded: true),
      );
    }
    return _initializationFuture ??= _initialize().whenComplete(() {
      _initializationFuture = null;
    });
  }

  Future<NotificationInitializationResult> _initialize() async {
    _initializationError = null;
    try {
      await _ensureLocalTimezone();

      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_stat_alnoor',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _notifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );
      await _migrateLegacyWorshipReminderIds();
      _initialized = true;
      return const NotificationInitializationResult(succeeded: true);
    } catch (e) {
      final error = e.toString();
      _initializationError = error;
      // Keep the app usable if notifications cannot start.
      // ignore: avoid_print
      print('Error initializing NotificationService: $e');
      return NotificationInitializationResult(succeeded: false, error: error);
    }
  }

  Future<bool> requestPermissions() async {
    try {
      var granted = true;
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final requested = await android.requestNotificationsPermission();
        if (requested != null) granted = requested;
        try {
          await android.requestExactAlarmsPermission();
        } catch (_) {
          // Exact alarms are optional. Scheduling falls back to inexact alarms.
        }
      }

      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        granted =
            await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return granted;
    } catch (_) {
      // Tests / unsupported hosts have no plugin implementation.
      return false;
    }
  }

  Future<bool?> notificationsEnabled() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return android.areNotificationsEnabled();
    }
    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final options = await ios.checkPermissions();
      return options?.isEnabled;
    }
    return null;
  }

  /// Replace prayer alerts without touching other reminders.
  Future<void> reschedulePrayerNotifications({
    required PrayerTimes today,
    required PrayerTimes tomorrow,
    DateTime? now,
  }) async {
    await initialize();
    final preferences = await _preferencesStore.load();
    final language = await _languageCode();
    final alerts = PrayerNotificationPlanner.plan(
      today: today,
      tomorrow: tomorrow,
      now: now ?? DateTime.now(),
      preferences: preferences,
    );

    for (final id in PrayerNotificationPlanner.idForPrayer.values) {
      try {
        await _notifications.cancel(id);
      } catch (_) {}
    }

    final stop = language == 'en' ? 'Stop' : 'إيقاف';
    final payload = [
      for (final alert in alerts)
        {
          'id': alert.id,
          'when': alert.when.millisecondsSinceEpoch,
          'title': NotificationCopy.prayerTitle(alert.prayerKey, language),
          'body': NotificationCopy.prayerBody(alert.prayerKey, language),
          'mode': preferences.soundMode.name,
          'sound': alert.prayerKey == 'fajr' ? 'fajr' : 'adhan',
          'stop': stop,
        },
    ];

    try {
      final scheduled = await const MethodChannel(
        'alnoor/device',
      ).invokeMethod<bool>('schedulePrayerAlerts', {'alerts': payload});
      if (scheduled == true) return;
    } catch (_) {}

    for (final alert in alerts) {
      try {
        await _schedule(
          id: alert.id,
          title: NotificationCopy.prayerTitle(alert.prayerKey, language),
          body: NotificationCopy.prayerBody(alert.prayerKey, language),
          when: alert.when,
          payload: alert.prayerKey,
          soundMode: preferences.soundMode,
        );
      } catch (_) {}
    }
  }

  /// Used when only today's calculated times are available.
  Future<void> schedulePrayerNotifications(PrayerTimes prayerTimes) async {
    final tomorrow = prayerTimes.date.add(const Duration(days: 1));
    await reschedulePrayerNotifications(
      today: prayerTimes,
      tomorrow: PrayerTimes(
        fajr: prayerTimes.fajr.add(const Duration(days: 1)),
        sunrise: prayerTimes.sunrise.add(const Duration(days: 1)),
        dhuhr: prayerTimes.dhuhr.add(const Duration(days: 1)),
        asr: prayerTimes.asr.add(const Duration(days: 1)),
        maghrib: prayerTimes.maghrib.add(const Duration(days: 1)),
        isha: prayerTimes.isha.add(const Duration(days: 1)),
        date: tomorrow,
      ),
    );
  }

  Future<void> cancelPrayerNotifications() async {
    for (final id in PrayerNotificationPlanner.idForPrayer.values) {
      await _notifications.cancel(id);
    }
    try {
      await const MethodChannel('alnoor/device').invokeMethod<bool>(
        'schedulePrayerAlerts',
        {'alerts': <Map<String, Object>>[]},
      );
    } catch (_) {}
  }

  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  Future<bool> scheduleZonedReminder({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    await _ensureLocalTimezone();
    return _zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledTime: tz.TZDateTime.from(when, tz.local),
      details: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@drawable/ic_stat_alnoor',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  Future<void> cancelReminder(int id) => _notifications.cancel(id);

  Future<void> showTestNotification({AdhanSoundMode? soundMode}) async {
    await initialize();
    final preferences = await _preferencesStore.load();
    final language = await _languageCode();
    final mode = soundMode ?? preferences.soundMode;
    final title = language == 'en'
        ? 'Al Noor notification test'
        : 'تجربة تنبيه النور';
    final body = language == 'en'
        ? 'This is a preview of your selected prayer alert.'
        : 'هذه معاينة لتنبيه الصلاة حسب إعدادك.';
    final stop = language == 'en' ? 'Stop' : 'إيقاف';
    final posted = await const MethodChannel('alnoor/device')
        .invokeMethod<bool>('previewPrayerAlert', {
          'id': 9001,
          'title': title,
          'body': body,
          'mode': mode.name,
          'sound': 'adhan',
          'stop': stop,
        });
    if (posted != true) {
      throw Exception('notification');
    }
  }

  static const _legacyWorshipCollisionMigrationKey =
      'worship_reminder_collision_migration_v1';

  int _worshipReminderId(String activityId) =>
      worshipReminderNotificationId(activityId);

  Future<void> _migrateLegacyWorshipReminderIds() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_legacyWorshipCollisionMigrationKey) == true) return;
    Object? firstError;
    for (var id = 4700; id <= 4715; id++) {
      try {
        await _notifications.cancel(id);
      } catch (error) {
        firstError ??= error;
      }
    }
    if (firstError != null) {
      throw StateError(
        'Unable to migrate legacy worship reminder IDs: $firstError',
      );
    }
    await prefs.setBool(_legacyWorshipCollisionMigrationKey, true);
  }

  Future<void> cancelWorshipTrackerReminder(String activityId) async {
    try {
      await _notifications.cancel(_worshipReminderId(activityId));
    } catch (_) {}
  }

  static const _hijriReminderBaseId = 5300;

  int _hijriReminderId(String occurrenceId) {
    return _hijriReminderBaseId + (occurrenceId.hashCode & 0x3ff);
  }

  Future<void> cancelHijriEventReminders(String eventDefinitionId) async {
    // Cancel a band of ids derived from definition so re-sync does not duplicate.
    for (var i = 0; i < 64; i++) {
      final probe = '${eventDefinitionId}_$i';
      try {
        await _notifications.cancel(_hijriReminderId(probe));
      } catch (_) {}
    }
  }

  Future<void> cancelHijriOccurrenceReminder(String occurrenceId) async {
    try {
      await _notifications.cancel(_hijriReminderId(occurrenceId));
    } catch (_) {}
  }

  /// Schedules one local reminder for an Islamic calendar occurrence.
  Future<void> scheduleHijriEventReminder({
    required String occurrenceId,
    required String eventDefinitionId,
    required String titleEn,
    required String titleAr,
    required DateTime when,
  }) async {
    await _ensureLocalTimezone();
    await cancelHijriOccurrenceReminder(occurrenceId);
    final language = await _languageCode();
    final title = NotificationCopy.pick(language, en: titleEn, ar: titleAr);
    final body = NotificationCopy.hijriBody(language);

    const androidDetails = AndroidNotificationDetails(
      'hijri_events',
      'Islamic calendar events',
      channelDescription: 'Optional reminders for Islamic calendar occasions',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    try {
      await _zonedSchedule(
        id: _hijriReminderId(occurrenceId),
        title: title,
        body: body,
        scheduledTime: tz.TZDateTime.from(when, tz.local),
        details: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'hijri_event:$eventDefinitionId:$occurrenceId',
      );
    } catch (_) {}
  }

  /// Gentle optional checklist / journey reminder. Does not mark anything complete.
  Future<void> scheduleWorshipTrackerReminder({
    required String activityId,
    required String titleEn,
    required String titleAr,
    required int hour,
    required int minute,
  }) async {
    await _ensureLocalTimezone();
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    final language = await _languageCode();
    final title = NotificationCopy.pick(language, en: titleEn, ar: titleAr);
    final isJourney = activityId.startsWith('journey_');
    final body = isJourney
        ? NotificationCopy.journeyBody(language)
        : NotificationCopy.worshipBody(language);

    const androidDetails = AndroidNotificationDetails(
      'worship_tracker',
      'Worship Tracker',
      channelDescription: 'Optional personal worship checklist reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    await cancelWorshipTrackerReminder(activityId);
    try {
      await _zonedSchedule(
        id: _worshipReminderId(activityId),
        title: title,
        body: body,
        scheduledTime: tz.TZDateTime.from(when, tz.local),
        details: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'worship_tracker:$activityId',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  static const int _recoveryDailyCheckInId = 4199;

  Future<void> cancelRecoveryDailyCheckIn() async {
    try {
      await _notifications.cancel(_recoveryDailyCheckInId);
    } catch (_) {}
  }

  Future<void> cancelRecoveryMotivationSlots() async {
    for (
      var id = RecoveryReminderPlanner.motivationIdBase;
      id <= RecoveryReminderPlanner.motivationIdMax;
      id++
    ) {
      try {
        await _notifications.cancel(id);
      } catch (_) {}
    }
  }

  Future<void> cancelAllRecoveryReminders() async {
    await cancelRecoveryDailyCheckIn();
    await cancelRecoveryMotivationSlots();
  }

  /// Privacy-safe daily nudge — no journey or habit identifiers in copy.
  Future<void> scheduleRecoveryDailyCheckIn({
    required int hour,
    required int minute,
  }) async {
    await _ensureLocalTimezone();
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    final language = await _languageCode();
    final copy = NotificationCopy.recoveryCheckIn(language);

    const androidDetails = AndroidNotificationDetails(
      'recovery_support',
      'Recovery support',
      channelDescription:
          'Optional discreet reminders for your recovery journey',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    await cancelRecoveryDailyCheckIn();
    try {
      await _zonedSchedule(
        id: _recoveryDailyCheckInId,
        title: copy.title,
        body: copy.body,
        scheduledTime: tz.TZDateTime.from(when, tz.local),
        details: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'recovery_check_in',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  /// One-shot motivation slots in ID band 4200–4299.
  Future<void> scheduleRecoveryMotivationSlots({
    required int intervalHours,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int quietStartHour,
    required int quietEndHour,
    DateTime? now,
  }) async {
    await _ensureLocalTimezone();
    await cancelRecoveryMotivationSlots();
    final language = await _languageCode();
    final titles = NotificationCopy.recoveryMotivationTitles(language);
    final bodies = NotificationCopy.recoveryMotivationBodies(language);
    final slots = RecoveryReminderPlanner.planMotivationSlots(
      now: now ?? DateTime.now(),
      intervalHours: intervalHours,
      startHour: startHour,
      startMinute: startMinute,
      endHour: endHour,
      endMinute: endMinute,
      quietStartHour: quietStartHour,
      quietEndHour: quietEndHour,
    );

    const androidDetails = AndroidNotificationDetails(
      'recovery_support',
      'Recovery support',
      channelDescription:
          'Optional discreet reminders for your recovery journey',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    for (var i = 0; i < slots.length; i++) {
      final title = titles[i % titles.length];
      final body = bodies[i % bodies.length];
      try {
        await _zonedSchedule(
          id: RecoveryReminderPlanner.motivationNotificationId(i),
          title: title,
          body: body,
          scheduledTime: tz.TZDateTime.from(slots[i], tz.local),
          details: const NotificationDetails(
            android: androidDetails,
            iOS: DarwinNotificationDetails(),
          ),
          payload: 'recovery_motivation',
        );
      } catch (_) {}
    }
  }

  Future<void> scheduleEndOfDayReminder({int hour = 22, int minute = 0}) async {
    await _ensureLocalTimezone();
    final now = DateTime.now();
    var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    final language = await _languageCode();
    final copy = NotificationCopy.endOfDay(language);

    const androidDetails = AndroidNotificationDetails(
      'daily_reminder',
      'Daily reminders',
      channelDescription: 'Daily check-in reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    await _zonedSchedule(
      id: 1000,
      title: copy.title,
      body: copy.body,
      scheduledTime: tz.TZDateTime.from(scheduledDate, tz.local),
      details: const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> showAchievementUnlocked({
    required String titleEn,
    required String titleAr,
    required int xpReward,
  }) async {
    final language = await _languageCode();
    final title = NotificationCopy.achievementTitle(
      language,
      titleEn: titleEn,
      titleAr: titleAr,
    );
    final body = NotificationCopy.achievementBody(language, xpReward);
    await _notifications.show(
      2000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'achievements',
          'Achievements',
          icon: '@drawable/ic_stat_alnoor',
          importance: Importance.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> rememberTimezone(String locationName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('device_timezone', locationName);
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(locationName));
    _timezoneReady = true;
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String payload,
    required AdhanSoundMode soundMode,
  }) async {
    await _ensureLocalTimezone();
    final scheduledTime = tz.TZDateTime.from(when, tz.local);
    var details = _details(soundMode, prayerKey: payload);
    try {
      await _zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledTime: scheduledTime,
        details: details,
        payload: payload,
      );
    } catch (_) {
      await _zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledTime: scheduledTime,
        details: _plainDetails(),
        payload: payload,
      );
    }
  }

  Future<bool> _zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTime,
    required NotificationDetails details,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
        matchDateTimeComponents: matchDateTimeComponents,
      );
      return true;
    } catch (_) {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
        matchDateTimeComponents: matchDateTimeComponents,
      );
      return false;
    }
  }

  NotificationDetails _details(AdhanSoundMode mode, {String? prayerKey}) {
    final fajr = prayerKey == 'fajr';
    final channelId = switch (mode) {
      AdhanSoundMode.silent => 'prayer_silent_v5',
      AdhanSoundMode.shortTone => 'prayer_short_v5',
      AdhanSoundMode.adhan => fajr ? 'prayer_fajr_adhan_v5' : 'prayer_adhan_v5',
    };
    final playSound = mode != AdhanSoundMode.silent;
    final AndroidNotificationSound? sound = mode == AdhanSoundMode.adhan
        ? RawResourceAndroidNotificationSound(fajr ? 'fajr' : 'adhan')
        : null;

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        icon: '@drawable/ic_stat_alnoor',
        playSound: playSound,
        enableVibration: playSound,
        sound: sound,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: playSound,
      ),
    );
  }

  NotificationDetails _plainDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'prayer_plain_v5',
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        icon: '@drawable/ic_stat_alnoor',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<void> _ensureLocalTimezone() async {
    if (_timezoneReady) return;
    tz_data.initializeTimeZones();
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('device_timezone');
      if (saved != null && saved.isNotEmpty) {
        tz.setLocalLocation(tz.getLocation(saved));
        _timezoneReady = true;
        return;
      }
    } catch (_) {}
    tz.setLocalLocation(tz.UTC);
    _timezoneReady = true;
  }

  Future<String> _languageCode() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('app_locale') ?? 'ar';
    return code == 'en' ? 'en' : 'ar';
  }
}

/// Locale-strict notification copy used at schedule time.
class NotificationCopy {
  NotificationCopy._();

  static String pick(
    String language, {
    required String en,
    required String ar,
  }) {
    return language == 'en' ? en : ar;
  }

  static String prayerTitle(String prayerKey, String language) {
    const english = {
      'fajr': 'Time for Fajr',
      'dhuhr': 'Time for Dhuhr',
      'asr': 'Time for Asr',
      'maghrib': 'Time for Maghrib',
      'isha': 'Time for Isha',
    };
    const arabic = {
      'fajr': 'حان وقت صلاة الفجر',
      'dhuhr': 'حان وقت صلاة الظهر',
      'asr': 'حان وقت صلاة العصر',
      'maghrib': 'حان وقت صلاة المغرب',
      'isha': 'حان وقت صلاة العشاء',
    };
    final names = language == 'en' ? english : arabic;
    return names[prayerKey] ?? names['fajr']!;
  }

  static String prayerBody(String prayerKey, String language) {
    if (language == 'en') {
      const english = {
        'fajr': 'It is time for the Fajr prayer.',
        'dhuhr': 'It is time for the Dhuhr prayer.',
        'asr': 'It is time for the Asr prayer.',
        'maghrib': 'It is time for the Maghrib prayer.',
        'isha': 'It is time for the Isha prayer.',
      };
      return english[prayerKey] ?? english['isha']!;
    }
    const arabic = {
      'fajr':
          '﴿وَقُرْآنَ الْفَجْرِ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا﴾ الإسراء: 78',
      'dhuhr':
          '﴿حَافِظُوا عَلَى الصَّلَوَاتِ وَالصَّلَاةِ الْوُسْطَىٰ﴾ البقرة: 238',
      'asr':
          '﴿وَأَقِمِ الصَّلَاةَ طَرَفَيِ النَّهَارِ وَزُلَفًا مِّنَ اللَّيْلِ﴾ هود: 114',
      'maghrib': '﴿وَأَقِمِ الصَّلَاةَ لِذِكْرِي﴾ طه: 14',
      'isha':
          '﴿إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا﴾ النساء: 103',
    };
    return arabic[prayerKey] ?? arabic['isha']!;
  }

  static String hijriBody(String language) => pick(
    language,
    en: 'Reminder for an upcoming Islamic occasion.',
    ar: 'تذكير بمناسبة إسلامية قادمة.',
  );

  static String worshipBody(String language) => pick(
    language,
    en: 'A gentle reminder for your personal checklist. Mark it only when you are ready.',
    ar: 'تذكير لطيف بقائمتك الشخصية. سجّلها فقط عندما تكون مستعدًا.',
  );

  static String journeyBody(String language) => pick(
    language,
    en: 'A gentle reminder for your spiritual journey.',
    ar: 'تذكير لطيف برحلتك الروحية.',
  );

  static ({String title, String body}) endOfDay(String language) {
    return (
      title: pick(language, en: 'End of day reminder', ar: 'تذكير نهاية اليوم'),
      body: pick(
        language,
        en: 'Did you complete your commitment today? Record your progress now.',
        ar: 'هل أكملت التزامك اليوم؟ سجّل تقدمك الآن',
      ),
    );
  }

  static String achievementTitle(
    String language, {
    required String titleEn,
    required String titleAr,
  }) {
    final name = pick(language, en: titleEn, ar: titleAr);
    return pick(
      language,
      en: 'New achievement: $name',
      ar: 'إنجاز جديد: $name',
    );
  }

  static String achievementBody(String language, int xpReward) =>
      pick(language, en: '+$xpReward XP', ar: '+$xpReward نقطة');

  static ({String title, String body}) recoveryCheckIn(String language) => (
    title: pick(language, en: 'Al Noor', ar: 'النور'),
    body: pick(
      language,
      en: 'Open your journey and log today when you are ready.',
      ar: 'افتح رحلتك وسجّل إحصائيات يومك',
    ),
  );

  static List<String> recoveryMotivationTitles(String language) =>
      language == 'en'
      ? const [
          'Al Noor',
          'A gentle reminder',
          'Al Noor',
          'Stay present',
          'Al Noor',
          'You matter',
        ]
      : const [
          'النور',
          'تذكير لطيف',
          'النور',
          'ابقَ حاضرًا',
          'النور',
          'أنت تستحق العناية',
        ];

  static List<String> recoveryMotivationBodies(String language) {
    if (language == 'en') {
      return const [
        'A quiet moment for yourself. Open the app when it feels right.',
        'Strength grows step by step. Keep going at your own pace.',
        'Today is a new chance. You do not have to be perfect.',
        'Pause, breathe, and remember why you started.',
        'Small choices add up. You are not alone in this.',
        'Be kind to yourself. Progress is not always visible.',
        'When it feels hard, reach for something good instead.',
        'Your effort matters, even on difficult days.',
        'Hope is allowed. Take the next gentle step.',
        'Consistency is built slowly — one day at a time.',
        'You have come farther than you think.',
        'Mercy and patience are part of the path.',
      ];
    }
    return const [
      'لحظة هادئة لنفسك. افتح التطبيق عندما تشعر بالراحة.',
      'القوة تُبنى خطوة بخطوة. تابع على وتيرتك.',
      'يوم جديد وفرصة جديدة. لا يلزم أن تكون مثاليًا.',
      'توقف، تنفس، وتذكر لماذا بدأت.',
      'الخيارات الصغيرة تتراكم. لست وحدك.',
      'كن لطيفًا مع نفسك. التقدم ليس دائمًا ظاهرًا.',
      'عندما يصعب الأمر، اختر شيئًا خيرًا بدلًا منه.',
      'جهدك له قيمة حتى في الأيام الصعبة.',
      'الأمل مسموح. خذ الخطوة التالية بلطف.',
      'الثبات يُبنى ببطء — يومًا بعد يوم.',
      'قطعت مسافة أبعد مما تظن.',
      'الرحمة والصبر جزء من الطريق.',
    ];
  }
}
