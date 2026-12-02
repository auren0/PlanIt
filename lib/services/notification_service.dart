import 'dart:io' show Platform;
import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

String? notificationInitializationError;

const List<String> _supportedLocaleCodes = ['en', 'ru', 'de'];
Locale _activeNotificationLocale = const Locale('en');

Locale get activeNotificationLocale => _activeNotificationLocale;

void setNotificationLocale(Locale locale) {
  if (_supportedLocaleCodes.contains(locale.languageCode)) {
    _activeNotificationLocale = Locale(locale.languageCode);
  } else {
    _activeNotificationLocale = const Locale('en');
  }
}

class TaskNotificationContent {
  final String title;
  final String? body;

  const TaskNotificationContent({required this.title, required this.body});
}

@visibleForTesting
typedef ZonedScheduleHandler =
    Future<void> Function({
      required int id,
      required String? title,
      required String? body,
      required tz.TZDateTime scheduledDate,
      required NotificationDetails notificationDetails,
      required AndroidScheduleMode androidScheduleMode,
      required String? payload,
    });

@visibleForTesting
typedef CancelNotificationHandler = Future<void> Function(int id);

ZonedScheduleHandler? _testZonedScheduleHandler;
CancelNotificationHandler? _testCancelHandler;

@visibleForTesting
void setNotificationTestHandlers({
  ZonedScheduleHandler? onZonedSchedule,
  CancelNotificationHandler? onCancel,
}) {
  _testZonedScheduleHandler = onZonedSchedule;
  _testCancelHandler = onCancel;
}

@visibleForTesting
void resetNotificationTestHandlers() {
  _testZonedScheduleHandler = null;
  _testCancelHandler = null;
}

int getNotificationId(SaveTask task) {
  if (task.key is int) {
    return (task.key as int).abs() % 2147483647;
  }
  return (task.key?.hashCode ?? task.task.hashCode).abs() % 2147483647;
}

void _configureLocalTimezone() {
  try {
    tz.initializeTimeZones();
    final now = DateTime.now();
    final systemOffset = now.timeZoneOffset;

    // Find a matching location from the timezone database based on offset and name
    tz.Location? matchedLocation;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.name == now.timeZoneName) {
        matchedLocation = location;
        break;
      }
    }

    if (matchedLocation == null) {
      for (final location in tz.timeZoneDatabase.locations.values) {
        final locTz = location.timeZone(now.millisecondsSinceEpoch);
        if (locTz.offset == systemOffset.inMilliseconds) {
          matchedLocation = location;
          break;
        }
      }
    }

    if (matchedLocation != null) {
      tz.setLocalLocation(matchedLocation);
    } else {
      // Fallback: create a custom fixed-offset location matching current device offset
      final offsetMs = systemOffset.inMilliseconds;
      final customTz = tz.TimeZone(
        offsetMs,
        isDst: false,
        abbreviation: now.timeZoneName,
      );
      final customLoc = tz.Location(
        now.timeZoneName.isNotEmpty ? now.timeZoneName : 'Local',
        [tz.minTime],
        [0],
        [customTz],
      );
      tz.setLocalLocation(customLoc);
    }
  } catch (e) {
    debugPrint('Error configuring local timezone: $e');
  }
}

void _ensureTimezoneInitialized() {
  try {
    tz.local;
  } catch (_) {
    _configureLocalTimezone();
  }
}

Future<void> _loadPersistedNotificationLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('selected_locale');
    if (savedCode != null && _supportedLocaleCodes.contains(savedCode)) {
      _activeNotificationLocale = Locale(savedCode);
    }
  } catch (e) {
    debugPrint('Failed to load persisted notification locale: $e');
  }
}

Future<void> initNotifications() async {
  _configureLocalTimezone();
  await _loadPersistedNotificationLocale();

  const androidSettings = AndroidInitializationSettings('ic_notification');
  const iosSettings = DarwinInitializationSettings();
  const macSettings = DarwinInitializationSettings();
  const linuxSettings = LinuxInitializationSettings(
    defaultActionName: 'Open notification',
  );
  const windowsSettings = WindowsInitializationSettings(
    appName: 'PlanIt',
    appUserModelId: 'com.example.tasks_scheduler',
    guid: 'f4830b19-0d87-49ef-9174-2abbf4291b45',
  );

  const initializationSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
    macOS: macSettings,
    linux: linuxSettings,
    windows: windowsSettings,
  );

  try {
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
    notificationInitializationError = null;

    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final androidPlugin = flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
        await androidPlugin?.requestExactAlarmsPermission();
      } else if (Platform.isIOS) {
        final iosPlugin = flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      } else if (Platform.isMacOS) {
        final macPlugin = flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    }
  } catch (e, stack) {
    notificationInitializationError = e.toString();
    debugPrint('Failed to initialize notifications: $e\n$stack');
  }
}

DateTime? calculateReminderDateTime({
  required DateTime? taskDate,
  required bool hasDate,
  required bool hasTime,
  required String reminderType,
  DateTime? customReminderDateTime,
}) {
  if (reminderType == 'none') {
    return null;
  }

  if (reminderType == 'custom') {
    return customReminderDateTime;
  }

  if (taskDate == null) {
    return null;
  }

  // Base reference time for task
  DateTime baseDateTime;
  if (!hasTime) {
    // Sensible reminder for date-only task: default to 09:00 on the task date
    baseDateTime = DateTime(taskDate.year, taskDate.month, taskDate.day, 9, 0);
  } else {
    baseDateTime = taskDate;
  }

  switch (reminderType) {
    case 'at_time':
      return baseDateTime;
    case '5m':
      return baseDateTime.subtract(const Duration(minutes: 5));
    case '15m':
      return baseDateTime.subtract(const Duration(minutes: 15));
    case '30m':
      return baseDateTime.subtract(const Duration(minutes: 30));
    case '1h':
      return baseDateTime.subtract(const Duration(hours: 1));
    case '1d':
      return baseDateTime.subtract(const Duration(days: 1));
    case '2d':
      return baseDateTime.subtract(const Duration(days: 2));
    case '7d':
      return baseDateTime.subtract(const Duration(days: 7));
    default:
      return null;
  }
}

DateTime? resolveTaskReminderDateTime(SaveTask task) {
  if (task.reminderType != 'none') {
    return calculateReminderDateTime(
      taskDate: task.dateTime,
      hasDate: task.hasDate,
      hasTime: task.hasTime,
      reminderType: task.reminderType,
      customReminderDateTime: task.reminderDateTime,
    );
  }

  if (task.hasDate && task.hasTime && task.dateTime != null) {
    // Backward compatibility for legacy tasks that had date & time but reminderType was 'none'
    // Legacy behavior scheduled 10 minutes before the task time
    return task.dateTime!.subtract(const Duration(minutes: 10));
  }

  return null;
}

String formatTaskScheduledDateForNotification(
  DateTime scheduledDate, {
  required bool hasTime,
  required String localeCode,
}) {
  final effectiveCode = _supportedLocaleCodes.contains(localeCode)
      ? localeCode
      : 'en';
  final dateValue = hasTime
      ? scheduledDate
      : DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);

  try {
    final formatter = hasTime
        ? DateFormat.yMMMd(effectiveCode).add_jm()
        : DateFormat.yMMMd(effectiveCode);
    return formatter.format(dateValue);
  } catch (_) {
    final fallbackFormatter = hasTime
        ? DateFormat.yMMMd('en').add_jm()
        : DateFormat.yMMMd('en');
    return fallbackFormatter.format(dateValue);
  }
}

String? _reminderDescriptionForTask(SaveTask task, AppLocalizations l10n) {
  switch (task.reminderType) {
    case 'at_time':
      return l10n.reminderAtTime;
    case '5m':
      return l10n.reminder5m;
    case '15m':
      return l10n.reminder15m;
    case '30m':
      return l10n.reminder30m;
    case '1h':
      return l10n.reminder1h;
    case '1d':
      return l10n.reminder1d;
    case '2d':
      return l10n.reminder2d;
    case '7d':
      return l10n.reminder7d;
    case 'custom':
      return l10n.reminderCustom;
    case 'none':
      if (task.hasDate && task.hasTime && task.dateTime != null) {
        return l10n.reminder10m;
      }
      return null;
    default:
      return null;
  }
}

TaskNotificationContent buildTaskNotificationContent(
  SaveTask task, {
  Locale? locale,
}) {
  final effectiveLocale =
      locale != null && _supportedLocaleCodes.contains(locale.languageCode)
      ? Locale(locale.languageCode)
      : _activeNotificationLocale;
  final l10n = lookupAppLocalizations(effectiveLocale);

  final bodyLines = <String>[];

  if (task.hasDate && task.dateTime != null) {
    final formattedDate = formatTaskScheduledDateForNotification(
      task.dateTime!,
      hasTime: task.hasTime,
      localeCode: effectiveLocale.languageCode,
    );
    bodyLines.add(l10n.notificationScheduled(formattedDate));
  }

  final reminderDescription = _reminderDescriptionForTask(task, l10n);
  if (reminderDescription != null) {
    bodyLines.add(l10n.notificationReminder(reminderDescription));
  }

  final trimmedNote = task.note?.trim();
  if (trimmedNote != null && trimmedNote.isNotEmpty) {
    bodyLines.add(trimmedNote);
  }

  return TaskNotificationContent(
    title: task.task,
    body: bodyLines.isEmpty ? null : bodyLines.join('\n'),
  );
}

Future<void> _performZonedSchedule({
  required int id,
  required String? title,
  required String? body,
  required tz.TZDateTime scheduledDate,
  required NotificationDetails notificationDetails,
  required AndroidScheduleMode androidScheduleMode,
  required String? payload,
}) {
  if (_testZonedScheduleHandler != null) {
    return _testZonedScheduleHandler!(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: androidScheduleMode,
      payload: payload,
    );
  }
  return flutterLocalNotificationsPlugin.zonedSchedule(
    id,
    title,
    body,
    scheduledDate,
    notificationDetails,
    androidScheduleMode: androidScheduleMode,
    payload: payload,
  );
}

Future<void> _performCancel(int id) {
  if (_testCancelHandler != null) {
    return _testCancelHandler!(id);
  }
  return flutterLocalNotificationsPlugin.cancel(id);
}

Future<void> scheduleTaskNotification(
  SaveTask task, {
  Locale? locale,
  DateTime? now,
}) async {
  if (notificationInitializationError != null) {
    return;
  }
  final id = getNotificationId(task);

  // Prevent duplicate notifications by cancelling any existing schedule first
  await cancelTaskNotification(task);

  // Reminders only apply to incomplete tasks
  if (task.isDone == true) {
    return;
  }

  final reminderTime = resolveTaskReminderDateTime(task);
  if (reminderTime == null) {
    return;
  }

  final current = now ?? DateTime.now();
  // Validate reminder timestamp and prevent scheduling in the past
  if (!reminderTime.isAfter(current)) {
    return;
  }

  final content = buildTaskNotificationContent(task, locale: locale);
  final body = content.body;
  final hasBody = body != null && body.isNotEmpty;

  final androidDetails = AndroidNotificationDetails(
    'task_channel_id',
    'Task Reminders',
    channelDescription: 'Reminders for scheduled tasks',
    importance: Importance.max,
    priority: Priority.high,
    icon: 'ic_notification',
    styleInformation: hasBody
        ? BigTextStyleInformation(
            body,
            contentTitle: content.title,
            htmlFormatBigText: false,
            htmlFormatContentTitle: false,
          )
        : null,
  );

  final notificationDetails = NotificationDetails(
    android: androidDetails,
    iOS: const DarwinNotificationDetails(),
    macOS: const DarwinNotificationDetails(),
    windows: const WindowsNotificationDetails(),
  );

  _ensureTimezoneInitialized();
  final scheduledTZ = tz.TZDateTime.from(reminderTime, tz.local);

  try {
    // Attempt exact scheduling first
    await _performZonedSchedule(
      id: id,
      title: content.title,
      body: body,
      scheduledDate: scheduledTZ,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'task_$id',
    );
    debugPrint('Exact notification scheduled for task $id at $reminderTime');
  } catch (e) {
    debugPrint('Exact alarm scheduling failed, trying inexact fallback: $e');
    try {
      // Fallback to inexact scheduling when exact alarm access is unavailable
      await _performZonedSchedule(
        id: id,
        title: content.title,
        body: body,
        scheduledDate: scheduledTZ,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'task_$id',
      );
      debugPrint(
        'Inexact notification scheduled for task $id at $reminderTime',
      );
    } catch (fallbackError) {
      debugPrint('Failed to schedule notification (fallback): $fallbackError');
      rethrow;
    }
  }
}

Future<void> reconcileTaskNotifications(
  Iterable<SaveTask> tasks, {
  Locale? locale,
  DateTime? now,
}) async {
  for (final task in tasks) {
    if (task.isDone == true) {
      await cancelTaskNotification(task);
    } else {
      await scheduleTaskNotification(task, locale: locale, now: now);
    }
  }
}

Future<void> cancelTaskNotification(SaveTask task) async {
  if (notificationInitializationError != null) {
    return;
  }
  final id = getNotificationId(task);
  try {
    await _performCancel(id);
  } catch (e) {
    debugPrint('Error cancelling notification: $e');
  }
}

Future<void> cancelNotification(int id) async {
  if (notificationInitializationError != null) {
    return;
  }
  try {
    await _performCancel(id);
  } catch (e) {
    debugPrint('Error cancelling notification: $e');
  }
}

Future<void> showTestNotification({
  required String title,
  required String body,
  required String channelName,
  required String channelDescription,
}) async {
  if (notificationInitializationError != null) {
    return;
  }
  final androidDetails = AndroidNotificationDetails(
    'test_channel',
    channelName,
    channelDescription: channelDescription,
    importance: Importance.max,
    priority: Priority.high,
    icon: 'ic_notification',
  );

  final notificationDetails = NotificationDetails(
    android: androidDetails,
    iOS: const DarwinNotificationDetails(),
    macOS: const DarwinNotificationDetails(),
    windows: const WindowsNotificationDetails(),
  );

  await flutterLocalNotificationsPlugin.show(
    0,
    title,
    body,
    notificationDetails,
  );
}
