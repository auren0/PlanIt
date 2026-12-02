import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';
import 'package:tasks_scheduler/providers/navigation_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/screens/home_screen.dart';
import 'package:tasks_scheduler/services/notification_service.dart';
import 'package:tasks_scheduler/utils/task_grouping.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCall {
  final int id;
  final String? title;
  final String? body;
  final tz.TZDateTime scheduledDate;
  final NotificationDetails notificationDetails;
  final AndroidScheduleMode androidScheduleMode;
  final String? payload;

  const _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.notificationDetails,
    required this.androidScheduleMode,
    required this.payload,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('en', null);
    await initializeDateFormatting('ru', null);
    await initializeDateFormatting('de', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notificationInitializationError = null;
    setNotificationLocale(const Locale('en'));
    setNotificationTestHandlers(
      onCancel: (_) async {},
      onZonedSchedule:
          ({
            required int id,
            required String? title,
            required String? body,
            required tz.TZDateTime scheduledDate,
            required NotificationDetails notificationDetails,
            required AndroidScheduleMode androidScheduleMode,
            required String? payload,
          }) async {},
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (MethodCall methodCall) async => null,
        );
  });

  tearDown(() {
    resetNotificationTestHandlers();
  });

  group('Task date classification and grouping', () {
    test(
      'classifies overdue, today, upcoming, noDate, and completed tasks accurately',
      () {
        final now = DateTime(2026, 12, 1, 14, 0);

        final overdueTimed = SaveTask(
          task: 'Overdue timed',
          dateTime: DateTime(2026, 12, 1, 13, 30),
          hasDate: true,
          hasTime: true,
        );
        final todayTimed = SaveTask(
          task: 'Today timed',
          dateTime: DateTime(2026, 12, 1, 16, 0),
          hasDate: true,
          hasTime: true,
          // Past reminder timestamp must NOT cause task to be classified overdue
          reminderType: '2d',
          reminderDateTime: DateTime(2026, 11, 29, 16, 0),
        );
        final upcomingTimed = SaveTask(
          task: 'Upcoming timed',
          dateTime: DateTime(2026, 12, 3, 10, 0),
          hasDate: true,
          hasTime: true,
        );
        final undatedWithPastCustomReminder = SaveTask(
          task: 'Undated task',
          hasDate: false,
          hasTime: false,
          reminderType: 'custom',
          reminderDateTime: DateTime(2026, 11, 1, 9, 0),
        );
        final completedPast = SaveTask(
          task: 'Completed past',
          dateTime: DateTime(2026, 11, 20, 9, 0),
          hasDate: true,
          hasTime: true,
          isDone: true,
        );

        expect(classifyTask(overdueTimed, now: now), TaskSection.overdue);
        expect(classifyTask(todayTimed, now: now), TaskSection.today);
        expect(classifyTask(upcomingTimed, now: now), TaskSection.upcoming);
        expect(
          classifyTask(undatedWithPastCustomReminder, now: now),
          TaskSection.noDate,
        );
        expect(classifyTask(completedPast, now: now), TaskSection.completed);
      },
    );

    test(
      'date-only tasks stay in Today until local midnight, ignoring default 09:00',
      () {
        final dateOnlyTask = SaveTask(
          task: 'Date-only task',
          dateTime: DateTime(2026, 12, 1, 9, 0),
          hasDate: true,
          hasTime: false,
        );

        expect(
          classifyTask(dateOnlyTask, now: DateTime(2026, 12, 1, 15, 0)),
          TaskSection.today,
        );
        expect(
          classifyTask(dateOnlyTask, now: DateTime(2026, 12, 1, 23, 59, 59)),
          TaskSection.today,
        );
        expect(
          classifyTask(dateOnlyTask, now: DateTime(2026, 12, 2, 0, 0, 0)),
          TaskSection.overdue,
        );
        expect(
          classifyTask(dateOnlyTask, now: DateTime(2026, 11, 30, 23, 59, 59)),
          TaskSection.upcoming,
        );
      },
    );

    test(
      'groups tasks in section order, sorts dated chronologically, preserves undated order, hides empty sections',
      () {
        final now = DateTime(2026, 12, 1, 12, 0);

        final upcomingLater = SaveTask(
          task: 'Upcoming Later',
          dateTime: DateTime(2026, 12, 5, 9, 0),
          hasDate: true,
          hasTime: true,
        );
        final upcomingEarlier = SaveTask(
          task: 'Upcoming Earlier',
          dateTime: DateTime(2026, 12, 2, 8, 0),
          hasDate: true,
          hasTime: true,
        );
        final undatedFirst = SaveTask(
          task: 'Undated 1',
          hasDate: false,
          hasTime: false,
        );
        final undatedSecond = SaveTask(
          task: 'Undated 2',
          hasDate: false,
          hasTime: false,
        );
        final todayLater = SaveTask(
          task: 'Today 18:00',
          dateTime: DateTime(2026, 12, 1, 18, 0),
          hasDate: true,
          hasTime: true,
        );
        final todayEarlier = SaveTask(
          task: 'Today 14:00',
          dateTime: DateTime(2026, 12, 1, 14, 0),
          hasDate: true,
          hasTime: true,
        );
        final todayDateOnly = SaveTask(
          task: 'Today Date-Only',
          dateTime: DateTime(2026, 12, 1, 9, 0),
          hasDate: true,
          hasTime: false,
        );
        final completedTask = SaveTask(
          task: 'Completed',
          hasDate: false,
          hasTime: false,
          isDone: true,
        );

        final groups = groupTasksByDate([
          completedTask,
          upcomingLater,
          undatedFirst,
          todayLater,
          undatedSecond,
          upcomingEarlier,
          todayEarlier,
          todayDateOnly,
        ], now: now);

        // Overdue is empty and must be hidden
        expect(groups.map((g) => g.section).toList(), [
          TaskSection.today,
          TaskSection.upcoming,
          TaskSection.noDate,
          TaskSection.completed,
        ]);

        expect(groups[0].tasks.map((t) => t.task).toList(), [
          'Today Date-Only',
          'Today 14:00',
          'Today 18:00',
        ]);
        expect(groups[1].tasks.map((t) => t.task).toList(), [
          'Upcoming Earlier',
          'Upcoming Later',
        ]);
        expect(groups[2].tasks.map((t) => t.task).toList(), [
          'Undated 1',
          'Undated 2',
        ]);
        expect(groups[3].tasks.map((t) => t.task).toList(), ['Completed']);
      },
    );

    test(
      'computeNextGroupingRefreshTime picks earliest deadline today or midnight',
      () {
        final now = DateTime(2026, 12, 1, 10, 0);

        // No incomplete dated tasks -> null
        expect(
          computeNextGroupingRefreshTime([
            SaveTask(task: 'Undated', hasDate: false, hasTime: false),
            SaveTask(
              task: 'Done',
              dateTime: DateTime(2026, 12, 1, 11, 0),
              hasDate: true,
              hasTime: true,
              isDone: true,
            ),
          ], now: now),
          isNull,
        );

        // Date-only task today -> next local midnight
        expect(
          computeNextGroupingRefreshTime([
            SaveTask(
              task: 'Date-only',
              dateTime: DateTime(2026, 12, 1, 9, 0),
              hasDate: true,
              hasTime: false,
            ),
          ], now: now),
          DateTime(2026, 12, 2, 0, 0),
        );

        // Timed task today at 11:30 -> 11:30 (earlier than midnight)
        expect(
          computeNextGroupingRefreshTime([
            SaveTask(
              task: 'Later',
              dateTime: DateTime(2026, 12, 1, 15, 0),
              hasDate: true,
              hasTime: true,
            ),
            SaveTask(
              task: 'Sooner',
              dateTime: DateTime(2026, 12, 1, 11, 30),
              hasDate: true,
              hasTime: true,
            ),
          ], now: now),
          DateTime(2026, 12, 1, 11, 30),
        );
      },
    );
  });

  group('TasksView grouping, auto-refresh, filtering, and multi-selection', () {
    testWidgets(
      'renders localized section headings, error styling for overdue, independent grouped corners, and respects filters + select all',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync(
          'tasks_grouping_ui_',
        );
        Hive.init(tempDir.path);
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(SaveTaskAdapter());
        }
        await tester.runAsync(() async {
          await Hive.openBox<SaveTask>('tasks');
          await Hive.openBox<SaveTask>('trashed');
          await Hive.openBox<SaveTask>('unsorted');
        });

        final fixedNow = DateTime(2026, 12, 1, 14, 0);
        final taskProvider = TaskProvider();
        await tester.runAsync(() async {
          await taskProvider.addTask(
            SaveTask(
              task: 'Overdue Task',
              dateTime: DateTime(2026, 12, 1, 10, 0),
              hasDate: true,
              hasTime: true,
            ),
          );
          await taskProvider.addTask(
            SaveTask(
              task: 'Today Task',
              dateTime: DateTime(2026, 12, 1, 18, 0),
              hasDate: true,
              hasTime: true,
            ),
          );
          await taskProvider.addTask(
            SaveTask(
              task: 'Upcoming Task',
              dateTime: DateTime(2026, 12, 4, 9, 0),
              hasDate: true,
              hasTime: true,
            ),
          );
          await taskProvider.addTask(
            SaveTask(task: 'Undated Task', hasDate: false, hasTime: false),
          );
          await taskProvider.addTask(
            SaveTask(
              task: 'Completed Task',
              hasDate: false,
              hasTime: false,
              isDone: true,
            ),
          );
        });

        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
              ChangeNotifierProvider<ThemeProvider>.value(
                value: ThemeProvider(),
              ),
              ChangeNotifierProvider<ConfirmationProvider>.value(
                value: ConfirmationProvider(),
              ),
              ChangeNotifierProvider<NavigationProvider>.value(
                value: NavigationProvider(),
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
              home: TasksView(nowProvider: () => fixedNow),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All 5 section headings are visible
        expect(find.text('Overdue'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Upcoming'), findsOneWidget);
        expect(find.text('Completed'), findsOneWidget);

        // Overdue heading uses theme error color
        final overdueHeading = tester.widget<Text>(find.text('Overdue'));
        final theme = Theme.of(tester.element(find.text('Overdue')));
        expect(overdueHeading.style?.color, theme.colorScheme.error);

        // Today heading uses neutral onSurfaceVariant color
        final todayHeading = tester.widget<Text>(find.text('Today'));
        expect(todayHeading.style?.color, theme.colorScheme.onSurfaceVariant);

        // Each single-item section has independent GroupedTile(index: 0, totalCount: 1)
        final groupedTiles = tester
            .widgetList<GroupedTile>(find.byType(GroupedTile))
            .toList();
        expect(groupedTiles.length, 5);
        for (final tile in groupedTiles) {
          expect(tile.index, 0);
          expect(tile.totalCount, 1);
        }

        // Filter to Scheduled: hides No date and Completed (undated)
        await tester.tap(find.text('Scheduled'));
        await tester.pumpAndSettle();
        expect(find.text('Overdue Task'), findsOneWidget);
        expect(find.text('Today Task'), findsOneWidget);
        expect(find.text('Upcoming Task'), findsOneWidget);
        expect(find.text('Undated Task'), findsNothing);
        expect(find.text('Completed Task'), findsNothing);
        expect(find.text('Completed'), findsNothing);

        // Multi-select + Select All respects active filter (3 scheduled tasks)
        await tester.longPress(find.text('Overdue Task'));
        await tester.pumpAndSettle();
        expect(find.text('Selected: 1'), findsOneWidget);

        await tester.tap(find.byIcon(FluentIcons.select_all_on_24_regular));
        await tester.pumpAndSettle();
        expect(find.text('Selected: 3'), findsOneWidget);

        await tester.runAsync(() async {
          await Hive.box<SaveTask>('tasks').close();
          await Hive.box<SaveTask>('trashed').close();
          await Hive.box<SaveTask>('unsorted').close();
        });
        tempDir.deleteSync(recursive: true);
      },
    );

    testWidgets(
      'auto-refreshes grouping when deadline passes and on app resume',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync(
          'tasks_autorefresh_',
        );
        Hive.init(tempDir.path);
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(SaveTaskAdapter());
        }
        await tester.runAsync(() async {
          await Hive.openBox<SaveTask>('tasks');
          await Hive.openBox<SaveTask>('trashed');
          await Hive.openBox<SaveTask>('unsorted');
        });

        var currentTime = DateTime(2026, 12, 1, 10, 0, 0);
        final taskProvider = TaskProvider();
        await tester.runAsync(() async {
          await taskProvider.addTask(
            SaveTask(
              task: 'Soon Due',
              dateTime: DateTime(2026, 12, 1, 10, 0, 5),
              hasDate: true,
              hasTime: true,
            ),
          );
          await taskProvider.addTask(
            SaveTask(
              task: 'Date-Only Today',
              dateTime: DateTime(2026, 12, 1, 9, 0),
              hasDate: true,
              hasTime: false,
            ),
          );
        });

        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
              ChangeNotifierProvider<ThemeProvider>.value(
                value: ThemeProvider(),
              ),
              ChangeNotifierProvider<ConfirmationProvider>.value(
                value: ConfirmationProvider(),
              ),
              ChangeNotifierProvider<NavigationProvider>.value(
                value: NavigationProvider(),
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
              home: TasksView(nowProvider: () => currentTime),
            ),
          ),
        );
        await tester.pump();

        // Initially both are in Today, no Overdue section
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Overdue'), findsNothing);

        // Advance clock past the 10:00:05 deadline and let timer fire
        currentTime = DateTime(2026, 12, 1, 10, 0, 6);
        await tester.pump(const Duration(seconds: 6));

        expect(find.text('Overdue'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);

        // Advance clock across midnight and simulate app resume
        currentTime = DateTime(2026, 12, 2, 0, 1, 0);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        // Now Date-Only Today is also overdue; Today section disappears
        expect(find.text('Overdue'), findsOneWidget);
        expect(find.text('Today'), findsNothing);

        await tester.runAsync(() async {
          await Hive.box<SaveTask>('tasks').close();
          await Hive.box<SaveTask>('trashed').close();
          await Hive.box<SaveTask>('unsorted').close();
        });
        tempDir.deleteSync(recursive: true);
      },
    );
  });

  group('Notification content and reconciliation', () {
    test(
      'builds localized content for all reminder types, date-only, custom, and undated tasks',
      () {
        final eventDate = DateTime(2026, 12, 3, 10, 0);

        // Relative reminders in EN, RU, DE
        final reminderTypes = [
          'at_time',
          '5m',
          '15m',
          '30m',
          '1h',
          '1d',
          '2d',
          '7d',
          'custom',
        ];

        for (final locale in const [Locale('en'), Locale('ru'), Locale('de')]) {
          final l10n = lookupAppLocalizations(locale);
          expect(l10n.sectionOverdue.contains('—'), isFalse);
          expect(l10n.sectionToday.contains('—'), isFalse);
          expect(l10n.sectionUpcoming.contains('—'), isFalse);
          expect(l10n.sectionCompleted.contains('—'), isFalse);
          expect(l10n.reminder10m.contains('—'), isFalse);
          expect(l10n.notificationScheduled('test').contains('—'), isFalse);
          expect(l10n.notificationReminder('test').contains('—'), isFalse);

          for (final type in reminderTypes) {
            final task = SaveTask(
              task: 'School presentation',
              dateTime: eventDate,
              hasDate: true,
              hasTime: true,
              note: 'Prepare slides for school.',
              reminderType: type,
              reminderDateTime: type == 'custom'
                  ? DateTime(2026, 12, 1, 18, 30)
                  : null,
            );
            final content = buildTaskNotificationContent(task, locale: locale);
            expect(content.title, 'School presentation');
            expect(content.body, isNotNull);

            final lines = content.body!.split('\n');
            expect(lines.length, 3);
            // Line 1: scheduled event date/time (NOT custom reminder delivery time 18:30)
            expect(lines[0], contains('2026'));
            expect(lines[0], isNot(contains('18:30')));
            expect(lines[0], isNot(contains('6:30')));
            // Line 2: reminder label
            expect(lines[1], contains(l10n.reminderLabel));
            // Line 3: task notes after scheduled date and reminder
            expect(lines[2], 'Prepare slides for school.');
          }
        }

        // Date-only task: must NOT show artificial 09:00 event time
        final dateOnlyTask = SaveTask(
          task: 'Submit report',
          dateTime: DateTime(2026, 12, 3, 9, 0),
          hasDate: true,
          hasTime: false,
          reminderType: '1d',
          note: 'Final PDF',
        );
        final dateOnlyContent = buildTaskNotificationContent(
          dateOnlyTask,
          locale: const Locale('en'),
        );
        final dateOnlyLines = dateOnlyContent.body!.split('\n');
        expect(dateOnlyLines.length, 3);
        expect(dateOnlyLines[0], startsWith('Scheduled: '));
        expect(dateOnlyLines[0], isNot(contains('9:00')));
        expect(dateOnlyLines[0], isNot(contains('09:00')));
        expect(dateOnlyLines[1], 'Reminder: 1 day before');
        expect(dateOnlyLines[2], 'Final PDF');

        // Undated task with custom reminder: must NOT invent a scheduled date
        final undatedCustomTask = SaveTask(
          task: 'Call dentist',
          dateTime: null,
          hasDate: false,
          hasTime: false,
          reminderType: 'custom',
          reminderDateTime: DateTime(2026, 12, 2, 14, 0),
          note: 'Confirm slot',
        );
        final undatedContent = buildTaskNotificationContent(
          undatedCustomTask,
          locale: const Locale('en'),
        );
        final undatedLines = undatedContent.body!.split('\n');
        expect(undatedLines.length, 2);
        expect(undatedLines[0], 'Reminder: Custom reminder');
        expect(undatedLines[1], 'Confirm slot');
        expect(undatedContent.body, isNot(contains('Scheduled:')));

        // Legacy timed task with reminderType == 'none' (10m before)
        final legacyTask = SaveTask(
          task: 'Legacy meeting',
          dateTime: eventDate,
          hasDate: true,
          hasTime: true,
          reminderType: 'none',
        );
        final legacyContent = buildTaskNotificationContent(
          legacyTask,
          locale: const Locale('en'),
        );
        expect(legacyContent.body, contains('Reminder: 10 minutes before'));
      },
    );

    test(
      'reconciles notifications without duplicates, skips expired reminders, and updates on locale/task changes',
      () async {
        final cancelledIds = <int>[];
        final scheduledCalls = <_ScheduledCall>[];

        setNotificationTestHandlers(
          onCancel: (id) async {
            cancelledIds.add(id);
          },
          onZonedSchedule:
              ({
                required int id,
                required String? title,
                required String? body,
                required tz.TZDateTime scheduledDate,
                required NotificationDetails notificationDetails,
                required AndroidScheduleMode androidScheduleMode,
                required String? payload,
              }) async {
                scheduledCalls.add(
                  _ScheduledCall(
                    id: id,
                    title: title,
                    body: body,
                    scheduledDate: scheduledDate,
                    notificationDetails: notificationDetails,
                    androidScheduleMode: androidScheduleMode,
                    payload: payload,
                  ),
                );
              },
        );

        final now = DateTime(2026, 12, 1, 10, 0);
        final futureTask = SaveTask(
          task: 'Project Demo',
          dateTime: DateTime(2026, 12, 5, 10, 0),
          hasDate: true,
          hasTime: true,
          note: 'Bring laptop',
          reminderType: '2d',
        );
        final expiredTask = SaveTask(
          task: 'Expired Reminder Task',
          dateTime: DateTime(2026, 12, 1, 11, 0),
          hasDate: true,
          hasTime: true,
          reminderType: '1d', // Reminder was Nov 30 11:00 -> expired
        );
        final completedTask = SaveTask(
          task: 'Done Task',
          dateTime: DateTime(2026, 12, 6, 10, 0),
          hasDate: true,
          hasTime: true,
          reminderType: '1h',
          isDone: true,
        );

        await reconcileTaskNotifications(
          [futureTask, expiredTask, completedTask],
          locale: const Locale('en'),
          now: now,
        );

        // All 3 tasks had existing IDs cancelled first
        expect(cancelledIds.length, 3);
        // Only the future incomplete task was scheduled (expired & completed skipped)
        expect(scheduledCalls.length, 1);
        final firstCall = scheduledCalls.single;
        expect(firstCall.id, getNotificationId(futureTask));
        expect(firstCall.title, 'Project Demo');
        expect(firstCall.body, contains('Scheduled:'));
        expect(firstCall.body, contains('Reminder: 2 days before'));
        expect(firstCall.body, contains('Bring laptop'));
        expect(
          firstCall.notificationDetails.android?.styleInformation,
          isA<BigTextStyleInformation>(),
        );
        expect(firstCall.notificationDetails.windows, isNotNull);

        // Reconciling again in German cancels the same ID and reschedules localized content
        cancelledIds.clear();
        scheduledCalls.clear();
        await reconcileTaskNotifications(
          [futureTask],
          locale: const Locale('de'),
          now: now,
        );

        expect(cancelledIds, [getNotificationId(futureTask)]);
        expect(scheduledCalls.length, 1);
        expect(scheduledCalls.single.id, getNotificationId(futureTask));
        expect(scheduledCalls.single.body, contains('Geplant:'));
        expect(
          scheduledCalls.single.body,
          contains('Erinnerung: 2 Tage vorher'),
        );
      },
    );

    test(
      'TaskProvider reconciles notification content on task edit and locale change',
      () async {
        final scheduledCalls = <_ScheduledCall>[];
        final cancelledIds = <int>[];

        setNotificationTestHandlers(
          onCancel: (id) async => cancelledIds.add(id),
          onZonedSchedule:
              ({
                required int id,
                required String? title,
                required String? body,
                required tz.TZDateTime scheduledDate,
                required NotificationDetails notificationDetails,
                required AndroidScheduleMode androidScheduleMode,
                required String? payload,
              }) async {
                scheduledCalls.add(
                  _ScheduledCall(
                    id: id,
                    title: title,
                    body: body,
                    scheduledDate: scheduledDate,
                    notificationDetails: notificationDetails,
                    androidScheduleMode: androidScheduleMode,
                    payload: payload,
                  ),
                );
              },
        );

        final tempDir = Directory.systemTemp.createTempSync(
          'task_locale_reconcile_',
        );
        Hive.init(tempDir.path);
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(SaveTaskAdapter());
        }
        await Hive.openBox<SaveTask>('tasks');
        await Hive.openBox<SaveTask>('trashed');
        await Hive.openBox<SaveTask>('unsorted');

        final taskProvider = TaskProvider();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        final futureDate = DateTime.now().add(const Duration(days: 5));
        final task = SaveTask(
          task: 'Presentation',
          dateTime: futureDate,
          hasDate: true,
          hasTime: true,
          note: 'Initial note',
          reminderType: '1d',
        );
        await taskProvider.addTask(task);
        expect(scheduledCalls.length, 1);
        expect(scheduledCalls.last.body, contains('Scheduled:'));
        expect(scheduledCalls.last.body, contains('Initial note'));

        // Update notes and reminder configuration -> refreshes notification with same ID
        final storedTask = taskProvider.tasks.single;
        final originalId = getNotificationId(storedTask);
        await taskProvider.updateTask(
          storedTask,
          SaveTask(
            task: 'Presentation',
            dateTime: futureDate,
            hasDate: true,
            hasTime: true,
            note: 'Updated note',
            reminderType: '2d',
          ),
        );
        expect(scheduledCalls.length, 2);
        expect(scheduledCalls.last.id, originalId);
        expect(scheduledCalls.last.body, contains('Reminder: 2 days before'));
        expect(scheduledCalls.last.body, contains('Updated note'));

        // Switch locale to Russian -> reconciles pending notifications in Russian
        taskProvider.handleLocaleChanged(const Locale('ru'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(scheduledCalls.length, 3);
        expect(scheduledCalls.last.id, originalId);
        expect(scheduledCalls.last.body, contains('Запланировано:'));
        expect(scheduledCalls.last.body, contains('Напоминание: За 2 дня'));
        expect(cancelledIds.contains(originalId), isTrue);

        await Hive.box<SaveTask>('tasks').close();
        await Hive.box<SaveTask>('trashed').close();
        await Hive.box<SaveTask>('unsorted').close();
        tempDir.deleteSync(recursive: true);
      },
    );
  });
}
