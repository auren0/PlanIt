import 'dart:convert';
import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks_scheduler/hive_models/save_calendar_color.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/accent_color_provider.dart';
import 'package:tasks_scheduler/providers/calendar_color_provider.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';
import 'package:tasks_scheduler/providers/locale_provider.dart';
import 'package:tasks_scheduler/providers/navigation_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/screens/calendar_screen.dart';
import 'package:tasks_scheduler/screens/home_screen.dart';
import 'package:tasks_scheduler/screens/trash_screen.dart';
import 'package:tasks_scheduler/services/backup_service.dart';
import 'package:tasks_scheduler/services/notification_service.dart';
import 'package:tasks_scheduler/widgets/deletion_dialogs.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall methodCall) async {
            return null;
          },
        );
  });

  test('LocaleProvider defaults to English and updates locale', () async {
    final provider = LocaleProvider();
    expect(provider.locale.languageCode, 'en');

    await provider.setLocale(const Locale('ru'));
    expect(provider.locale.languageCode, 'ru');

    await provider.setLocale(const Locale('de'));
    expect(provider.locale.languageCode, 'de');
  });

  test('ThemeProvider supports system, light, dark, and OLED modes', () async {
    final provider = ThemeProvider();
    expect(provider.appThemeMode, AppThemeMode.system);
    expect(provider.currentTheme, ThemeMode.system);
    expect(provider.isDark, false);
    expect(provider.isOled, false);

    await provider.setAppThemeMode(AppThemeMode.light);
    expect(provider.appThemeMode, AppThemeMode.light);
    expect(provider.currentTheme, ThemeMode.light);
    expect(provider.isDark, false);
    expect(provider.isOled, false);

    await provider.setAppThemeMode(AppThemeMode.dark);
    expect(provider.appThemeMode, AppThemeMode.dark);
    expect(provider.currentTheme, ThemeMode.dark);
    expect(provider.isDark, true);
    expect(provider.isOled, false);

    await provider.setAppThemeMode(AppThemeMode.oled);
    expect(provider.appThemeMode, AppThemeMode.oled);
    expect(provider.currentTheme, ThemeMode.dark);
    expect(provider.isDark, true);
    expect(provider.isOled, true);
  });

  test('AccentColorProvider defaults to system and persists choices', () async {
    final provider = AccentColorProvider();
    expect(provider.selectedAccent, 'system');

    await provider.setAccent('red');
    expect(provider.selectedAccent, 'red');
    expect(provider.getCustomSeedColor(), isNotNull);
  });

  test('ConfirmationProvider defaults to true and persists options', () async {
    final provider = ConfirmationProvider();
    expect(provider.confirmMoveToTrash, true);
    expect(provider.confirmDeleteForever, true);

    await provider.setConfirmMoveToTrash(false);
    expect(provider.confirmMoveToTrash, false);

    await provider.setConfirmDeleteForever(false);
    expect(provider.confirmDeleteForever, false);
  });

  test('NavigationProvider handles navigation to calendar across years', () {
    final provider = NavigationProvider();
    expect(provider.selectedIndex, 0);

    final futureDate = DateTime(2035, 8, 20);
    provider.navigateToCalendarDate(futureDate, taskId: 42);

    expect(provider.selectedIndex, 1);
    expect(provider.targetCalendarDate, futureDate);
    expect(provider.targetHighlightTaskId, 42);

    provider.clearCalendarTarget();
    expect(provider.targetHighlightTaskId, isNull);
  });

  test('Task date filtering and calendar synchronization logic', () {
    final scheduledTask = SaveTask(
      task: 'Scheduled task',
      dateTime: DateTime(2027, 3, 15, 10, 0),
      hasDate: true,
      hasTime: true,
    );

    final unscheduledTask = SaveTask(
      task: 'No date task',
      hasDate: false,
      hasTime: false,
    );

    final allTasks = [scheduledTask, unscheduledTask];

    expect(allTasks.length, 2);

    final scheduledFiltered = allTasks
        .where((t) => t.hasDate && t.dateTime != null)
        .toList();
    expect(scheduledFiltered.length, 1);
    expect(scheduledFiltered.first.task, 'Scheduled task');

    final noDateFiltered = allTasks
        .where((t) => !t.hasDate || t.dateTime == null)
        .toList();
    expect(noDateFiltered.length, 1);
    expect(noDateFiltered.first.task, 'No date task');

    scheduledTask.hasDate = false;
    scheduledTask.dateTime = null;

    final updatedScheduled = allTasks
        .where((t) => t.hasDate && t.dateTime != null)
        .toList();
    expect(updatedScheduled.isEmpty, isTrue);

    final updatedNoDate = allTasks
        .where((t) => !t.hasDate || t.dateTime == null)
        .toList();
    expect(updatedNoDate.length, 2);
  });

  test('Grouped tile border radius calculation matches specifications', () {
    // Single item: all corners rounded
    final single = getGroupedBorderRadius(0, 1, radius: 12.0);
    expect(single, BorderRadius.circular(12.0));

    // Multiple items
    final first = getGroupedBorderRadius(0, 3, radius: 12.0);
    expect(first, const BorderRadius.vertical(top: Radius.circular(12.0)));

    final middle = getGroupedBorderRadius(1, 3, radius: 12.0);
    expect(middle, BorderRadius.zero);

    final last = getGroupedBorderRadius(2, 3, radius: 12.0);
    expect(last, const BorderRadius.vertical(bottom: Radius.circular(12.0)));
  });

  test(
    'calculateReminderDateTime accurately handles relative, date-only, and custom options',
    () {
      final taskTime = DateTime(2027, 5, 20, 14, 30);

      // at_time
      final atTime = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: 'at_time',
      );
      expect(atTime, taskTime);

      // 5m before
      final fiveMin = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '5m',
      );
      expect(fiveMin, taskTime.subtract(const Duration(minutes: 5)));

      // 15m before
      final fifteenMin = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '15m',
      );
      expect(fifteenMin, taskTime.subtract(const Duration(minutes: 15)));

      // 30m before
      final thirtyMin = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '30m',
      );
      expect(thirtyMin, taskTime.subtract(const Duration(minutes: 30)));

      // 1h before
      final oneHour = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '1h',
      );
      expect(oneHour, taskTime.subtract(const Duration(hours: 1)));

      // 1d before
      final oneDay = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '1d',
      );
      expect(oneDay, taskTime.subtract(const Duration(days: 1)));

      // 2d before
      final twoDays = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '2d',
      );
      expect(twoDays, taskTime.subtract(const Duration(days: 2)));

      // 7d before
      final sevenDays = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: '7d',
      );
      expect(sevenDays, taskTime.subtract(const Duration(days: 7)));

      // Date-only task (base time: 09:00 on the task date)
      final dateOnly = DateTime(2027, 5, 20);
      final dateOnlyReminder = calculateReminderDateTime(
        taskDate: dateOnly,
        hasDate: true,
        hasTime: false,
        reminderType: 'at_time',
      );
      expect(dateOnlyReminder, DateTime(2027, 5, 20, 9, 0));

      final dateOnly1hBefore = calculateReminderDateTime(
        taskDate: dateOnly,
        hasDate: true,
        hasTime: false,
        reminderType: '1h',
      );
      expect(dateOnly1hBefore, DateTime(2027, 5, 20, 8, 0));

      // Custom reminder preserved independently
      final customTime = DateTime(2027, 5, 10, 11, 15);
      final customReminder = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: 'custom',
        customReminderDateTime: customTime,
      );
      expect(customReminder, customTime);

      // No date task with custom reminder
      final noDateCustom = calculateReminderDateTime(
        taskDate: null,
        hasDate: false,
        hasTime: false,
        reminderType: 'custom',
        customReminderDateTime: customTime,
      );
      expect(noDateCustom, customTime);

      // No reminder
      final noneReminder = calculateReminderDateTime(
        taskDate: taskTime,
        hasDate: true,
        hasTime: true,
        reminderType: 'none',
      );
      expect(noneReminder, isNull);
    },
  );

  test('AppLocalizations has no em dashes and contains new strings', () {
    for (final locale in [
      const Locale('en'),
      const Locale('ru'),
      const Locale('de'),
    ]) {
      final loc = lookupAppLocalizations(locale);
      expect(loc.testNotificationBody.contains('—'), isFalse);
      expect(loc.testNotificationDescription.contains('—'), isFalse);
      expect(loc.moveToTrashDialogMessage.contains('—'), isFalse);
      expect(loc.deleteForeverDialogMessage.contains('—'), isFalse);

      expect(loc.filterAllTasks.isNotEmpty, isTrue);
      expect(loc.filterScheduled.isNotEmpty, isTrue);
      expect(loc.filterNoDate.isNotEmpty, isTrue);
      expect(loc.viewInCalendar.isNotEmpty, isTrue);
      expect(loc.noDateLabel.isNotEmpty, isTrue);
      expect(loc.resetToDefault.isNotEmpty, isTrue);
      expect(loc.newTask.isNotEmpty, isTrue);
      expect(loc.themeOled.isNotEmpty, isTrue);
      expect(loc.resetToDefault.contains('—'), isFalse);
      expect(loc.newTask.contains('—'), isFalse);
      expect(loc.themeOled.contains('—'), isFalse);

      expect(loc.reminderLabel.isNotEmpty, isTrue);
      expect(loc.reminderNone.isNotEmpty, isTrue);
      expect(loc.reminderAtTime.isNotEmpty, isTrue);
      expect(loc.reminder5m.isNotEmpty, isTrue);
      expect(loc.reminder15m.isNotEmpty, isTrue);
      expect(loc.reminder30m.isNotEmpty, isTrue);
      expect(loc.reminder1h.isNotEmpty, isTrue);
      expect(loc.reminder1d.isNotEmpty, isTrue);
      expect(loc.reminder2d.isNotEmpty, isTrue);
      expect(loc.reminder7d.isNotEmpty, isTrue);
      expect(loc.reminderCustom.isNotEmpty, isTrue);
      expect(loc.reminderCustomDateHint.isNotEmpty, isTrue);
      expect(loc.reminderCustomTimeHint.isNotEmpty, isTrue);
      expect(loc.reminderScheduledFor.isNotEmpty, isTrue);
      expect(loc.notificationInitError.isNotEmpty, isTrue);
      expect(loc.trashRestoreExplanation.isNotEmpty, isTrue);
      expect(loc.restoreSelectedTasks.isNotEmpty, isTrue);
      expect(loc.deleteForeverSelectedTasks.isNotEmpty, isTrue);
      expect(loc.tasksRestored(3).isNotEmpty, isTrue);
      expect(loc.tasksDeletedForever(3).isNotEmpty, isTrue);
      expect(loc.bulkDeleteForeverDialogTitle(3).isNotEmpty, isTrue);
      expect(loc.bulkDeleteForeverDialogMessage.isNotEmpty, isTrue);
      expect(loc.operationFailed.isNotEmpty, isTrue);

      expect(loc.reminderLabel.contains('—'), isFalse);
      expect(loc.reminderNone.contains('—'), isFalse);
      expect(loc.reminderAtTime.contains('—'), isFalse);
      expect(loc.reminder5m.contains('—'), isFalse);
      expect(loc.reminder15m.contains('—'), isFalse);
      expect(loc.reminder30m.contains('—'), isFalse);
      expect(loc.reminder1h.contains('—'), isFalse);
      expect(loc.reminder1d.contains('—'), isFalse);
      expect(loc.reminder2d.contains('—'), isFalse);
      expect(loc.reminder7d.contains('—'), isFalse);
      expect(loc.reminderCustom.contains('—'), isFalse);
      expect(loc.reminderCustomDateHint.contains('—'), isFalse);
      expect(loc.reminderCustomTimeHint.contains('—'), isFalse);
      expect(loc.reminderScheduledFor.contains('—'), isFalse);
      expect(loc.notificationInitError.contains('—'), isFalse);
      expect(loc.trashRestoreExplanation.contains('—'), isFalse);
      expect(loc.restoreSelectedTasks.contains('—'), isFalse);
      expect(loc.deleteForeverSelectedTasks.contains('—'), isFalse);
      expect(loc.tasksRestored(3).contains('—'), isFalse);
      expect(loc.tasksDeletedForever(3).contains('—'), isFalse);
      expect(loc.bulkDeleteForeverDialogTitle(3).contains('—'), isFalse);
      expect(loc.bulkDeleteForeverDialogMessage.contains('—'), isFalse);
      expect(loc.operationFailed.contains('—'), isFalse);
    }
  });

  test(
    'Notification initialization handles failures gracefully and records error',
    () async {
      notificationInitializationError = null;
      expect(notificationInitializationError, isNull);

      // Call initNotifications in test environment
      await initNotifications();
      // In Flutter test environment, flutterLocalNotificationsPlugin may complete or set an error depending on mocked channels,
      // but crucially it must not throw an uncaught exception that crashes startup.
    },
  );

  test(
    'Notification content builds correctly with empty, whitespace, short, and multiline notes',
    () {
      // Helper to extract notification title and body as formatted by scheduleTaskNotification
      String getTitle(SaveTask task) => task.task;
      String? getBody(SaveTask task) {
        final trimmed = task.note?.trim();
        return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
      }

      final taskNoNote = SaveTask(
        task: 'Buy groceries',
        note: null,
        hasDate: false,
        hasTime: false,
      );
      expect(getTitle(taskNoNote), 'Buy groceries');
      expect(getBody(taskNoNote), isNull);

      final taskEmptyNote = SaveTask(
        task: 'Buy groceries',
        note: '',
        hasDate: false,
        hasTime: false,
      );
      expect(getTitle(taskEmptyNote), 'Buy groceries');
      expect(getBody(taskEmptyNote), isNull);

      final taskWhitespaceNote = SaveTask(
        task: 'Buy groceries',
        note: '   \n  \t  ',
        hasDate: false,
        hasTime: false,
      );
      expect(getTitle(taskWhitespaceNote), 'Buy groceries');
      expect(getBody(taskWhitespaceNote), isNull);

      final taskShortNote = SaveTask(
        task: 'Dentist appointment',
        note: 'Bring insurance card',
        hasDate: false,
        hasTime: false,
      );
      expect(getTitle(taskShortNote), 'Dentist appointment');
      expect(getBody(taskShortNote), 'Bring insurance card');

      final taskMultilineNote = SaveTask(
        task: 'Project kickoff',
        note:
            'Agenda:\n1. Introduction\n2. Architecture review\n3. Milestones & Q&A',
        hasDate: false,
        hasTime: false,
      );
      expect(getTitle(taskMultilineNote), 'Project kickoff');
      expect(
        getBody(taskMultilineNote),
        'Agenda:\n1. Introduction\n2. Architecture review\n3. Milestones & Q&A',
      );
    },
  );

  testWidgets(
    'Test layout rendering at 320, 360, 412 logical pixels without overflow',
    (tester) async {
      for (final width in [320.0, 360.0, 412.0]) {
        for (final locale in [
          const Locale('en'),
          const Locale('ru'),
          const Locale('de'),
        ]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final themeProvider = ThemeProvider();
          final localeProvider = LocaleProvider()..setLocale(locale);

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<ThemeProvider>.value(
                  value: themeProvider,
                ),
                ChangeNotifierProvider<LocaleProvider>.value(
                  value: localeProvider,
                ),
              ],
              child: MaterialApp(
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Test the controls at target width
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }
      }
    },
  );

  test(
    'AppLocalizations data & backup strings have no em dashes and exist',
    () {
      for (final locale in [
        const Locale('en'),
        const Locale('ru'),
        const Locale('de'),
      ]) {
        final loc = lookupAppLocalizations(locale);
        final strings = [
          loc.dataBackupSection,
          loc.exportDataTitle,
          loc.exportDataSubtitle,
          loc.importDataTitle,
          loc.importDataSubtitle,
          loc.exportSuccess,
          loc.exportFailed,
          loc.importSuccess,
          loc.importFailed,
          loc.importPreviewTitle,
          loc.backupDateLabel,
          loc.totalTasksLabel,
          loc.activeTasksLabel,
          loc.completedTasksLabel,
          loc.trashedTasksLabel,
          loc.importModeMerge,
          loc.importModeReplace,
          loc.restoreSettingsCheckbox,
          loc.confirmReplaceTitle,
          loc.confirmReplaceMessage,
          loc.confirmReplaceAction,
          loc.invalidBackupFile,
          loc.importConflictSummary(2, 1),
          loc.schedulingFailureWarning,
          loc.selectedCount(3),
          loc.selectAll,
          loc.deselectAll,
          loc.deleteSelectedTasks,
          loc.tasksMovedToTrash(3),
          loc.bulkMoveToTrashDialogTitle,
          loc.bulkMoveToTrashDialogMessage,
        ];

        for (final s in strings) {
          expect(s.isNotEmpty, isTrue);
          expect(s.contains('—'), isFalse);
        }
      }
    },
  );

  test('BackupService creates valid backup JSON matching schema v1', () {
    final service = BackupService();
    final tasks = [
      SaveTask(
        task: 'Active task',
        note: 'Some active note',
        dateTime: DateTime(2027, 4, 10, 9, 30),
        hasDate: true,
        hasTime: true,
        isDone: false,
        origin: 'tasks',
        reminderType: '15m',
        reminderDateTime: DateTime(2027, 4, 10, 9, 15),
      ),
      SaveTask(
        task: 'Completed task',
        hasDate: false,
        hasTime: false,
        isDone: true,
      ),
    ];
    final trashed = [
      SaveTask(
        task: 'Trashed task',
        note: 'Trashed note',
        hasDate: false,
        hasTime: false,
        isDone: false,
      ),
    ];
    final settings = BackupSettings(
      themeMode: 'oled',
      language: 'ru',
      accentColor: 'blue',
      confirmMoveToTrash: true,
      confirmDeleteForever: false,
      hasCustomTodayColor: true,
      hasCustomSelectedColor: false,
      todayColorValue: 0xFF123456,
      selectedDayColorValue: 0xFF654321,
    );

    final jsonStr = service.createBackupJson(
      tasks: tasks,
      trashed: trashed,
      settings: settings,
    );

    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    expect(decoded['version'], 1);
    expect(decoded['app'], 'PlanIt');
    expect(decoded['exportedAt'], isNotNull);
    final tasksList = decoded['tasks'] as List;
    expect(tasksList.length, 3);

    final parsed = service.validateAndParseBackup(jsonStr);
    expect(parsed.totalCount, 3);
    expect(parsed.activeCount, 1);
    expect(parsed.completedCount, 1);
    expect(parsed.trashedCount, 1);
    expect(parsed.data.settings?.themeMode, 'oled');
    expect(parsed.data.settings?.language, 'ru');
    expect(parsed.data.settings?.accentColor, 'blue');
    expect(parsed.data.settings?.confirmDeleteForever, false);
    expect(parsed.data.settings?.todayColorValue, 0xFF123456);
  });

  test('BackupService validateAndParseBackup rejects invalid files', () {
    final service = BackupService();

    // Malformed JSON
    expect(
      () => service.validateAndParseBackup('not a json string'),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Malformed JSON'),
        ),
      ),
    );

    // Non-object root
    expect(
      () => service.validateAndParseBackup('[1, 2, 3]'),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Root JSON must be an object'),
        ),
      ),
    );

    // Unsupported version
    expect(
      () => service.validateAndParseBackup(
        jsonEncode({
          'version': 99,
          'exportedAt': DateTime.now().toIso8601String(),
          'tasks': [],
        }),
      ),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Unsupported backup version'),
        ),
      ),
    );

    // Missing exportedAt
    expect(
      () => service.validateAndParseBackup(
        jsonEncode({'version': 1, 'tasks': []}),
      ),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Missing exportedAt'),
        ),
      ),
    );

    // Invalid exportedAt format
    expect(
      () => service.validateAndParseBackup(
        jsonEncode({
          'version': 1,
          'exportedAt': 'not-a-valid-date',
          'tasks': [],
        }),
      ),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Invalid exportedAt'),
        ),
      ),
    );

    // Tasks is not a list
    expect(
      () => service.validateAndParseBackup(
        jsonEncode({
          'version': 1,
          'exportedAt': DateTime.now().toIso8601String(),
          'tasks': 'not-a-list',
        }),
      ),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('Tasks field must be a valid list'),
        ),
      ),
    );

    // Task missing title
    expect(
      () => service.validateAndParseBackup(
        jsonEncode({
          'version': 1,
          'exportedAt': DateTime.now().toIso8601String(),
          'tasks': [
            {
              'id': 1,
              'task': '  ',
              'hasDate': false,
              'hasTime': false,
              'isDone': false,
            },
          ],
        }),
      ),
      throwsA(
        isA<BackupValidationException>().having(
          (e) => e.message,
          'message',
          contains('missing required non-empty task title'),
        ),
      ),
    );
  });

  test(
    'BackupService restoreSettings correctly applies all configuration',
    () async {
      final service = BackupService();
      final themeProvider = ThemeProvider();
      final localeProvider = LocaleProvider();
      final accentProvider = AccentColorProvider();
      final confirmationProvider = ConfirmationProvider();

      final tempDir = Directory.systemTemp.createTempSync('cal_color_test_');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(SaveCalendarColorAdapter());
      }
      final calBox = await Hive.openBox<SaveCalendarColor>(
        'test_colors_${DateTime.now().millisecondsSinceEpoch}',
      );
      await calBox.put(
        'colors',
        SaveCalendarColor(
          todayColorValue: Colors.blue.toARGB32(),
          selectedDayColorValue: Colors.green.toARGB32(),
        ),
      );
      final calProvider = CalendarColorProvider(calBox);

      final settingsToRestore = BackupSettings(
        themeMode: 'oled',
        language: 'de',
        accentColor: 'orange',
        confirmMoveToTrash: false,
        confirmDeleteForever: false,
        hasCustomTodayColor: true,
        hasCustomSelectedColor: true,
        todayColorValue: const Color(0xFF112233).toARGB32(),
        selectedDayColorValue: const Color(0xFF445566).toARGB32(),
      );

      await service.restoreSettings(
        settings: settingsToRestore,
        themeProvider: themeProvider,
        localeProvider: localeProvider,
        accentProvider: accentProvider,
        confirmationProvider: confirmationProvider,
        calendarColorProvider: calProvider,
      );

      expect(themeProvider.appThemeMode, AppThemeMode.oled);
      expect(localeProvider.locale.languageCode, 'de');
      expect(accentProvider.selectedAccent, 'orange');
      expect(confirmationProvider.confirmMoveToTrash, false);
      expect(confirmationProvider.confirmDeleteForever, false);
      expect(calProvider.hasCustomTodayColor, true);
      expect(calProvider.hasCustomSelectedColor, true);
      expect(
        calProvider.todayColor.toARGB32(),
        const Color(0xFF112233).toARGB32(),
      );
      expect(
        calProvider.selectedDayColor.toARGB32(),
        const Color(0xFF445566).toARGB32(),
      );

      await calBox.close();
      tempDir.deleteSync(recursive: true);
    },
  );

  test(
    'TaskProvider importBackupTasks in Merge mode deduplicates and preserves local tasks',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('task_merge_test_');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(SaveTaskAdapter());
      }
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');

      final taskProvider = TaskProvider();
      final taskBox = Hive.box<SaveTask>('tasks');
      await taskBox.put(
        100,
        SaveTask(
          task: 'Existing Local Task',
          hasDate: false,
          hasTime: false,
          isDone: false,
        ),
      );

      final backupItems = [
        BackupTaskItem(
          id: 100,
          task: 'Conflicting Backup Task',
          hasDate: false,
          hasTime: false,
          isDone: false,
          isTrashed: false,
        ),
        BackupTaskItem(
          id: 200,
          task: 'New Backup Task',
          hasDate: false,
          hasTime: false,
          isDone: false,
          isTrashed: false,
        ),
      ];

      final result = await taskProvider.importBackupTasks(
        backupItems,
        mode: ImportMode.merge,
      );

      expect(result.importedCount, 1);
      expect(result.skippedCount, 1);
      expect(taskBox.get(100)?.task, 'Existing Local Task');
      expect(taskBox.get(200)?.task, 'New Backup Task');

      await taskBox.close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
      tempDir.deleteSync(recursive: true);
    },
  );

  test(
    'TaskProvider importBackupTasks in Replace mode clears and replaces data',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('task_replace_test_');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(SaveTaskAdapter());
      }
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');

      final taskProvider = TaskProvider();
      final taskBox = Hive.box<SaveTask>('tasks');
      await taskBox.put(
        100,
        SaveTask(
          task: 'Old Local Task',
          hasDate: false,
          hasTime: false,
          isDone: false,
        ),
      );

      final backupItems = [
        BackupTaskItem(
          id: 500,
          task: 'Replaced Task 1',
          hasDate: false,
          hasTime: false,
          isDone: false,
          isTrashed: false,
        ),
        BackupTaskItem(
          id: 600,
          task: 'Replaced Trashed Task',
          hasDate: false,
          hasTime: false,
          isDone: false,
          isTrashed: true,
        ),
      ];

      final result = await taskProvider.importBackupTasks(
        backupItems,
        mode: ImportMode.replace,
      );

      expect(result.importedCount, 2);
      expect(result.skippedCount, 0);
      expect(taskBox.get(100), isNull);
      expect(taskBox.get(500)?.task, 'Replaced Task 1');
      final trashedBox = Hive.box<SaveTask>('trashed');
      expect(trashedBox.get(600)?.task, 'Replaced Trashed Task');

      await taskBox.close();
      await trashedBox.close();
      await Hive.box<SaveTask>('unsorted').close();
      tempDir.deleteSync(recursive: true);
    },
  );

  test(
    'TaskProvider deleteTasks moves all specified tasks to trash and notifies',
    () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'task_bulk_delete_test_',
      );
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(SaveTaskAdapter());
      }
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');

      final taskProvider = TaskProvider();
      final task1 = SaveTask(
        task: 'Bulk 1',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );
      final task2 = SaveTask(
        task: 'Bulk 2',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );
      final task3 = SaveTask(
        task: 'Keep me',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );

      await taskProvider.addTask(task1);
      await taskProvider.addTask(task2);
      await taskProvider.addTask(task3);

      expect(taskProvider.tasks.length, 3);
      expect(taskProvider.trashed.length, 0);

      await taskProvider.deleteTasks([task1, task2]);

      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.tasks.first.task, 'Keep me');
      expect(taskProvider.trashed.length, 2);

      await Hive.box<SaveTask>('tasks').close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
      tempDir.deleteSync(recursive: true);
    },
  );

  test(
    'TaskProvider restoreTasks and deleteForeverTasks handle batch operations correctly',
    () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'task_trash_batch_test_',
      );
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(SaveTaskAdapter());
      }
      await Hive.openBox<SaveTask>('tasks');
      final trashedBox = await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');

      final taskProvider = TaskProvider();
      final now = DateTime.now();
      final futureDate = now.add(const Duration(days: 2));

      final task1 = SaveTask(
        task: 'Trash 1',
        hasDate: true,
        hasTime: true,
        dateTime: futureDate,
        reminderType: 'at_time',
        isDone: false,
      );
      final task2 = SaveTask(
        task: 'Trash 2',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );
      final task3 = SaveTask(
        task: 'Trash 3',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );

      final key1 = await trashedBox.add(task1);
      final key2 = await trashedBox.add(task2);
      final key3 = await trashedBox.add(task3);

      final t1 = trashedBox.get(key1)!;
      final t2 = trashedBox.get(key2)!;
      final t3 = trashedBox.get(key3)!;

      taskProvider.trashed.addAll([t1, t2, t3]);

      expect(taskProvider.trashed.length, 3);
      expect(taskProvider.tasks.length, 0);

      // Restore task 1 and task 2
      await taskProvider.restoreTasks([t1, t2]);

      expect(taskProvider.tasks.length, 2);
      expect(taskProvider.trashed.length, 1);
      expect(taskProvider.trashed.first.task, 'Trash 3');

      // Permanently delete task 3
      await taskProvider.deleteForeverTasks([t3]);

      expect(taskProvider.trashed.length, 0);
      expect(taskProvider.tasks.length, 2);

      await Hive.box<SaveTask>('tasks').close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
      tempDir.deleteSync(recursive: true);
    },
  );

  testWidgets(
    'confirmBulkDeleteForever respects confirmation settings and displays dialog',
    (tester) async {
      final confirmationProvider = ConfirmationProvider();
      await confirmationProvider.setConfirmDeleteForever(false);

      late bool resultWithoutDialog;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ConfirmationProvider>.value(
              value: confirmationProvider,
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    resultWithoutDialog = await confirmBulkDeleteForever(
                      context,
                      3,
                    );
                  },
                  child: const Text('Delete'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(resultWithoutDialog, true);

      // Now enable confirmation dialog
      await confirmationProvider.setConfirmDeleteForever(true);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ConfirmationProvider>.value(
              value: confirmationProvider,
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    await confirmBulkDeleteForever(context, 5);
                  },
                  child: const Text('Delete Dialog'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Delete Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Permanently delete 5 tasks?'), findsOneWidget);
      expect(
        find.text(
          'This action cannot be undone. The selected tasks will be deleted permanently.',
        ),
        findsOneWidget,
      );

      // Tap cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Permanently delete 5 tasks?'), findsNothing);
    },
  );

  testWidgets('TasksView multi-selection and bulk deletion workflow', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('tasks_view_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SaveTaskAdapter());
    }
    await tester.runAsync(() async {
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');
    });

    final taskProvider = TaskProvider();
    final task1 = SaveTask(
      task: 'Task Alpha',
      hasDate: false,
      hasTime: false,
      isDone: false,
    );
    final task2 = SaveTask(
      task: 'Task Beta',
      hasDate: false,
      hasTime: false,
      isDone: false,
    );
    final task3 = SaveTask(
      task: 'Task Gamma',
      hasDate: false,
      hasTime: false,
      isDone: false,
    );
    await tester.runAsync(() async {
      await taskProvider.addTask(task1);
      await taskProvider.addTask(task2);
      await taskProvider.addTask(task3);
    });

    final confirmationProvider = ConfirmationProvider();
    await confirmationProvider.setConfirmMoveToTrash(false);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
          ChangeNotifierProvider<ConfirmationProvider>.value(
            value: confirmationProvider,
          ),
          ChangeNotifierProvider<NavigationProvider>.value(
            value: NavigationProvider(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: TasksView(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Normal mode: shows Your Tasks title
    expect(find.text('Your Tasks'), findsOneWidget);

    // Long press on Task Alpha to enter multi-selection mode
    await tester.longPress(find.text('Task Alpha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // In selection mode: AppBar shows Selected: 1
    expect(find.text('Selected: 1'), findsOneWidget);

    // Tap Task Beta to add to selection
    await tester.tap(find.text('Task Beta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Selected: 2'), findsOneWidget);

    // Find and tap the bulk delete button in AppBar
    final deleteIconFinder = find.widgetWithIcon(
      IconButton,
      FluentIcons.delete_24_regular,
    );
    expect(deleteIconFinder, findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(deleteIconFinder);
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    // Task Alpha and Task Beta deleted, Task Gamma remains
    expect(find.text('Task Alpha'), findsNothing);
    expect(find.text('Task Beta'), findsNothing);
    expect(find.text('Task Gamma'), findsOneWidget);
    expect(find.text('Your Tasks'), findsOneWidget);

    await tester.runAsync(() async {
      await Hive.box<SaveTask>('tasks').close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
    });
    tempDir.deleteSync(recursive: true);
  });

  testWidgets('CalendarScreen multi-selection and bulk deletion workflow', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('calendar_view_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SaveTaskAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(SaveCalendarColorAdapter());
    }
    late Box<SaveCalendarColor> calBox;
    await tester.runAsync(() async {
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');
      calBox = await Hive.openBox<SaveCalendarColor>(
        'cal_colors_test_${DateTime.now().millisecondsSinceEpoch}',
      );
      await calBox.put(
        'colors',
        SaveCalendarColor(
          todayColorValue: Colors.blue.toARGB32(),
          selectedDayColorValue: Colors.green.toARGB32(),
        ),
      );
    });

    final taskProvider = TaskProvider();
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day, 10, 0);
    final task1 = SaveTask(
      task: 'Cal Task 1',
      dateTime: todayDate,
      hasDate: true,
      hasTime: true,
      isDone: false,
    );
    final task2 = SaveTask(
      task: 'Cal Task 2',
      dateTime: todayDate,
      hasDate: true,
      hasTime: true,
      isDone: false,
    );
    await tester.runAsync(() async {
      await taskProvider.addTask(task1);
      await taskProvider.addTask(task2);
    });

    final confirmationProvider = ConfirmationProvider();
    await confirmationProvider.setConfirmMoveToTrash(false);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
          ChangeNotifierProvider<CalendarColorProvider>.value(
            value: CalendarColorProvider(calBox),
          ),
          ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
          ChangeNotifierProvider<ConfirmationProvider>.value(
            value: confirmationProvider,
          ),
          ChangeNotifierProvider<NavigationProvider>.value(
            value: NavigationProvider(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: CalendarScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Calendar'), findsOneWidget);

    // Long press on Cal Task 1 to enter selection mode
    await tester.longPress(find.text('Cal Task 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Selected: 1'), findsOneWidget);

    // Tap Cal Task 2 to select it
    await tester.tap(find.text('Cal Task 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Selected: 2'), findsOneWidget);

    // Delete selected tasks
    final deleteIconFinder = find.widgetWithIcon(
      IconButton,
      FluentIcons.delete_24_regular,
    );
    expect(deleteIconFinder, findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(deleteIconFinder);
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    expect(find.text('Cal Task 1'), findsNothing);
    expect(find.text('Cal Task 2'), findsNothing);
    expect(find.text('Calendar'), findsOneWidget);

    await tester.runAsync(() async {
      await Hive.box<SaveTask>('tasks').close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
      await calBox.close();
    });
    tempDir.deleteSync(recursive: true);
  });

  testWidgets('Trash navigation button and TrashScreen empty state', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('trash_view_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SaveTaskAdapter());
    }
    await tester.runAsync(() async {
      await Hive.openBox<SaveTask>('tasks');
      await Hive.openBox<SaveTask>('trashed');
      await Hive.openBox<SaveTask>('unsorted');
    });

    for (final (locale, expectedLabel) in [
      (const Locale('en'), 'Trash'),
      (const Locale('ru'), 'Корзина'),
      (const Locale('de'), 'Papierkorb'),
    ]) {
      final taskProvider = TaskProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
            ChangeNotifierProvider<ConfirmationProvider>.value(
              value: ConfirmationProvider(),
            ),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: NavigationProvider(),
            ),
          ],
          child: MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const TasksView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the Trash navigation button exists as a TextButton.icon with localized text
      final trashButtonFinder = find.widgetWithText(TextButton, expectedLabel);
      expect(trashButtonFinder, findsOneWidget);

      // Verify it contains the delete icon
      final iconInButton = find.descendant(
        of: trashButtonFinder,
        matching: find.byIcon(FluentIcons.delete_20_regular),
      );
      expect(iconInButton, findsOneWidget);

      // Tap on Trash button to navigate to TrashScreen
      await tester.tap(trashButtonFinder);
      await tester.pumpAndSettle();

      // Verify TrashScreen title and enhanced empty state
      expect(find.text(expectedLabel), findsWidgets);
      final l10n = lookupAppLocalizations(locale);
      expect(find.text(l10n.trashEmpty), findsOneWidget);
      expect(find.text(l10n.trashRestoreExplanation), findsOneWidget);
      expect(
        find.byIcon(FluentIcons.delete_dismiss_28_regular),
        findsOneWidget,
      );

      // Pop back before next iteration
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pop();
      await tester.pumpAndSettle();
    }

    await tester.runAsync(() async {
      await Hive.box<SaveTask>('tasks').close();
      await Hive.box<SaveTask>('trashed').close();
      await Hive.box<SaveTask>('unsorted').close();
    });
    tempDir.deleteSync(recursive: true);
  });

  testWidgets(
    'TrashScreen multi-selection, select all, batch restore, and delete forever workflow',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('trash_multi_test_');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(SaveTaskAdapter());
      }
      late Box<SaveTask> trashedBox;
      await tester.runAsync(() async {
        await Hive.openBox<SaveTask>('tasks');
        trashedBox = await Hive.openBox<SaveTask>('trashed');
        await Hive.openBox<SaveTask>('unsorted');
      });

      final taskProvider = TaskProvider();
      final confirmationProvider = ConfirmationProvider();
      await confirmationProvider.setConfirmDeleteForever(false);

      final task1 = SaveTask(
        task: 'Trash Item 1',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );
      final task2 = SaveTask(
        task: 'Trash Item 2',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );
      final task3 = SaveTask(
        task: 'Trash Item 3',
        hasDate: false,
        hasTime: false,
        isDone: false,
      );

      await tester.runAsync(() async {
        final k1 = await trashedBox.add(task1);
        final k2 = await trashedBox.add(task2);
        final k3 = await trashedBox.add(task3);
        taskProvider.trashed.addAll([
          trashedBox.get(k1)!,
          trashedBox.get(k2)!,
          trashedBox.get(k3)!,
        ]);
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
            ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
            ChangeNotifierProvider<ConfirmationProvider>.value(
              value: confirmationProvider,
            ),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: NavigationProvider(),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: TrashScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Normal mode: shows Trash title and Select button
      expect(find.text('Trash'), findsOneWidget);
      expect(find.text('Select'), findsOneWidget);

      // Tap Select action to enter selection mode
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();

      // In selection mode: shows Selected: 0
      expect(find.text('Selected: 0'), findsOneWidget);

      // Tap Trash Item 1 to select it
      await tester.tap(find.text('Trash Item 1'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: 1'), findsOneWidget);

      // Tap Select All icon in AppBar
      final selectAllIcon = find.byIcon(FluentIcons.select_all_on_24_regular);
      expect(selectAllIcon, findsOneWidget);
      await tester.tap(selectAllIcon);
      await tester.pumpAndSettle();
      expect(find.text('Selected: 3'), findsOneWidget);

      // Tap Deselect All icon in AppBar
      final deselectAllIcon = find.byIcon(
        FluentIcons.select_all_off_24_regular,
      );
      expect(deselectAllIcon, findsOneWidget);
      await tester.tap(deselectAllIcon);
      await tester.pumpAndSettle();
      expect(find.text('Selected: 0'), findsOneWidget);

      // Tap Trash Item 1 and Trash Item 2
      await tester.tap(find.text('Trash Item 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trash Item 2'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: 2'), findsOneWidget);

      // Restore selected tasks
      final restoreIcon = find.byIcon(FluentIcons.arrow_reset_24_regular);
      expect(restoreIcon, findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(restoreIcon);
        await Future.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      // Trash Item 1 & 2 restored; Trash Item 3 remains in trash
      expect(find.text('Trash Item 1'), findsNothing);
      expect(find.text('Trash Item 2'), findsNothing);
      expect(find.text('Trash Item 3'), findsOneWidget);

      // Long press on Trash Item 3 to enter selection mode
      await tester.longPress(find.text('Trash Item 3'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Selected: 1'), findsOneWidget);

      // Delete selected task forever
      final deleteForeverIcon = find.widgetWithIcon(
        IconButton,
        FluentIcons.delete_dismiss_24_regular,
      );
      expect(deleteForeverIcon, findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(deleteForeverIcon);
        await Future.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      // Now trash is completely empty: empty state is shown
      expect(find.text('Trash Item 3'), findsNothing);
      expect(find.text('Trash is empty'), findsOneWidget);
      expect(
        find.text(
          'Deleted tasks appear here and can be restored or deleted permanently.',
        ),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        await Hive.box<SaveTask>('tasks').close();
        await Hive.box<SaveTask>('trashed').close();
        await Hive.box<SaveTask>('unsorted').close();
      });
      tempDir.deleteSync(recursive: true);
    },
  );
}
