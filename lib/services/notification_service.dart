import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

String? notificationInitializationError;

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

Future<void> initNotifications() async {
  _configureLocalTimezone();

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

Future<void> scheduleTaskNotification(SaveTask task) async {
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

  DateTime? reminderTime;

  // Check if task has the new reminder structure
  if (task.reminderType != 'none') {
    reminderTime = calculateReminderDateTime(
      taskDate: task.dateTime,
      hasDate: task.hasDate,
      hasTime: task.hasTime,
      reminderType: task.reminderType,
      customReminderDateTime: task.reminderDateTime,
    );
  } else if (task.hasDate && task.hasTime && task.dateTime != null) {
    // Backward compatibility for legacy tasks that had date & time but reminderType was 'none'
    // Legacy behavior scheduled 10 minutes before the task time
    reminderTime = task.dateTime!.subtract(const Duration(minutes: 10));
  }

  if (reminderTime == null) {
    return;
  }

  final now = DateTime.now();
  // Validate reminder timestamp and prevent scheduling in the past
  if (!reminderTime.isAfter(now)) {
    return;
  }

  final trimmedNote = task.note?.trim();
  final hasNote = trimmedNote != null && trimmedNote.isNotEmpty;

  final androidDetails = AndroidNotificationDetails(
    'task_channel_id',
    'Task Reminders',
    channelDescription: 'Reminders for scheduled tasks',
    importance: Importance.max,
    priority: Priority.high,
    icon: 'ic_notification',
    styleInformation: hasNote
        ? BigTextStyleInformation(
            trimmedNote,
            contentTitle: task.task,
            htmlFormatBigText: false,
            htmlFormatContentTitle: false,
          )
        : null,
  );

  final notificationDetails = NotificationDetails(
    android: androidDetails,
    iOS: const DarwinNotificationDetails(),
    macOS: const DarwinNotificationDetails(),
  );

  final scheduledTZ = tz.TZDateTime.from(reminderTime, tz.local);

  try {
    // Attempt exact scheduling first
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      task.task,
      hasNote ? trimmedNote : null,
      scheduledTZ,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'task_$id',
    );
    debugPrint('Exact notification scheduled for task $id at $reminderTime');
  } catch (e) {
    debugPrint('Exact alarm scheduling failed, trying inexact fallback: $e');
    try {
      // Fallback to inexact scheduling when exact alarm access is unavailable
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        task.task,
        hasNote ? trimmedNote : null,
        scheduledTZ,
        notificationDetails,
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

Future<void> cancelTaskNotification(SaveTask task) async {
  if (notificationInitializationError != null) {
    return;
  }
  final id = getNotificationId(task);
  try {
    await flutterLocalNotificationsPlugin.cancel(id);
  } catch (e) {
    debugPrint('Error cancelling notification: $e');
  }
}

Future<void> cancelNotification(int id) async {
  if (notificationInitializationError != null) {
    return;
  }
  try {
    await flutterLocalNotificationsPlugin.cancel(id);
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
  );

  await flutterLocalNotificationsPlugin.show(
    0,
    title,
    body,
    notificationDetails,
  );
}
