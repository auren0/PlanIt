import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'PlanIt'**
  String get appTitle;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get navTrash;

  /// No description provided for @yourTasks.
  ///
  /// In en, this message translates to:
  /// **'Your Tasks'**
  String get yourTasks;

  /// No description provided for @emptyTaskList.
  ///
  /// In en, this message translates to:
  /// **'Your list is empty'**
  String get emptyTaskList;

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get addTask;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit Task'**
  String get editTask;

  /// No description provided for @createTask.
  ///
  /// In en, this message translates to:
  /// **'Create Task'**
  String get createTask;

  /// No description provided for @taskFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskFieldLabel;

  /// No description provided for @taskFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter task'**
  String get taskFieldHint;

  /// No description provided for @taskFieldEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Please enter your task!'**
  String get taskFieldEmptyError;

  /// No description provided for @noteFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteFieldLabel;

  /// No description provided for @noteFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a note for the task if needed'**
  String get noteFieldHint;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @dateHint.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get dateHint;

  /// No description provided for @timeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeLabel;

  /// No description provided for @timeHint.
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get timeHint;

  /// No description provided for @noDateLabel.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDateLabel;

  /// No description provided for @filterAllTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get filterAllTasks;

  /// No description provided for @filterScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get filterScheduled;

  /// No description provided for @filterNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get filterNoDate;

  /// No description provided for @viewInCalendar.
  ///
  /// In en, this message translates to:
  /// **'View in calendar'**
  String get viewInCalendar;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @clearTime.
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get clearTime;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @selectButton.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectButton;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreAction;

  /// No description provided for @taskRestored.
  ///
  /// In en, this message translates to:
  /// **'Task restored'**
  String get taskRestored;

  /// No description provided for @taskDeletedForever.
  ///
  /// In en, this message translates to:
  /// **'Task deleted permanently'**
  String get taskDeletedForever;

  /// No description provided for @taskMovedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Task moved to trash'**
  String get taskMovedToTrash;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmpty;

  /// No description provided for @trashRestoreExplanation.
  ///
  /// In en, this message translates to:
  /// **'Deleted tasks appear here and can be restored or deleted permanently.'**
  String get trashRestoreExplanation;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @pickTodayColor.
  ///
  /// In en, this message translates to:
  /// **'Pick color for today'**
  String get pickTodayColor;

  /// No description provided for @pickSelectedDayColor.
  ///
  /// In en, this message translates to:
  /// **'Pick color for selected day'**
  String get pickSelectedDayColor;

  /// No description provided for @noTasksForDay.
  ///
  /// In en, this message translates to:
  /// **'No tasks for this day'**
  String get noTasksForDay;

  /// No description provided for @testNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Test Notification'**
  String get testNotificationTitle;

  /// No description provided for @testNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'If you see this, everything works'**
  String get testNotificationBody;

  /// No description provided for @testNotificationMenu.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get testNotificationMenu;

  /// No description provided for @testNotificationChannel.
  ///
  /// In en, this message translates to:
  /// **'Test Notifications'**
  String get testNotificationChannel;

  /// No description provided for @testNotificationDescription.
  ///
  /// In en, this message translates to:
  /// **'For testing notifications'**
  String get testNotificationDescription;

  /// No description provided for @taskReminderNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Task Reminder'**
  String get taskReminderNotificationTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @generalSection.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get generalSection;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeOled.
  ///
  /// In en, this message translates to:
  /// **'OLED'**
  String get themeOled;

  /// No description provided for @accentColorTitle.
  ///
  /// In en, this message translates to:
  /// **'Accent Color'**
  String get accentColorTitle;

  /// No description provided for @accentSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get accentSystem;

  /// No description provided for @accentRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get accentRed;

  /// No description provided for @accentOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get accentOrange;

  /// No description provided for @accentYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get accentYellow;

  /// No description provided for @accentGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get accentGreen;

  /// No description provided for @accentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get accentBlue;

  /// No description provided for @accentPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get accentPurple;

  /// No description provided for @confirmationsSection.
  ///
  /// In en, this message translates to:
  /// **'Confirmations'**
  String get confirmationsSection;

  /// No description provided for @confirmMoveToTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm moving to Trash'**
  String get confirmMoveToTrashTitle;

  /// No description provided for @confirmMoveToTrashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show confirmation dialog before moving a task to Trash'**
  String get confirmMoveToTrashSubtitle;

  /// No description provided for @confirmDeleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm permanent deletion'**
  String get confirmDeleteForeverTitle;

  /// No description provided for @confirmDeleteForeverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show confirmation dialog before deleting a task permanently'**
  String get confirmDeleteForeverSubtitle;

  /// No description provided for @moveToTrashDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash?'**
  String get moveToTrashDialogTitle;

  /// No description provided for @moveToTrashDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This task will be moved to the Trash. You can restore it later.'**
  String get moveToTrashDialogMessage;

  /// No description provided for @moveToTrashAction.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get moveToTrashAction;

  /// No description provided for @deleteForeverDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete task?'**
  String get deleteForeverDialogTitle;

  /// No description provided for @deleteForeverDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. The task will be deleted permanently.'**
  String get deleteForeverDialogMessage;

  /// No description provided for @deleteForeverAction.
  ///
  /// In en, this message translates to:
  /// **'Delete Permanently'**
  String get deleteForeverAction;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @resetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get resetToDefault;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @reminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderLabel;

  /// No description provided for @reminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get reminderNone;

  /// No description provided for @reminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'At scheduled time'**
  String get reminderAtTime;

  /// No description provided for @reminder5m.
  ///
  /// In en, this message translates to:
  /// **'5 minutes before'**
  String get reminder5m;

  /// No description provided for @reminder15m.
  ///
  /// In en, this message translates to:
  /// **'15 minutes before'**
  String get reminder15m;

  /// No description provided for @reminder30m.
  ///
  /// In en, this message translates to:
  /// **'30 minutes before'**
  String get reminder30m;

  /// No description provided for @reminder1h.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get reminder1h;

  /// No description provided for @reminder1d.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get reminder1d;

  /// No description provided for @reminder2d.
  ///
  /// In en, this message translates to:
  /// **'2 days before'**
  String get reminder2d;

  /// No description provided for @reminder7d.
  ///
  /// In en, this message translates to:
  /// **'7 days before'**
  String get reminder7d;

  /// No description provided for @reminderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom reminder'**
  String get reminderCustom;

  /// No description provided for @reminderCustomDateHint.
  ///
  /// In en, this message translates to:
  /// **'Reminder date'**
  String get reminderCustomDateHint;

  /// No description provided for @reminderCustomTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderCustomTimeHint;

  /// No description provided for @reminderScheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for'**
  String get reminderScheduledFor;

  /// No description provided for @notificationInitError.
  ///
  /// In en, this message translates to:
  /// **'Notification service failed to initialize. Reminders may not be displayed.'**
  String get notificationInitError;

  /// No description provided for @dataBackupSection.
  ///
  /// In en, this message translates to:
  /// **'Data & Backup'**
  String get dataBackupSection;

  /// No description provided for @exportDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportDataTitle;

  /// No description provided for @exportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save tasks and settings to a JSON backup file'**
  String get exportDataSubtitle;

  /// No description provided for @importDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get importDataTitle;

  /// No description provided for @importDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore tasks and settings from a JSON backup file'**
  String get importDataSubtitle;

  /// No description provided for @exportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data exported successfully'**
  String get exportSuccess;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to export data'**
  String get exportFailed;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data imported successfully'**
  String get importSuccess;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import data'**
  String get importFailed;

  /// No description provided for @importPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup preview'**
  String get importPreviewTitle;

  /// No description provided for @backupDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup date'**
  String get backupDateLabel;

  /// No description provided for @totalTasksLabel.
  ///
  /// In en, this message translates to:
  /// **'Total tasks'**
  String get totalTasksLabel;

  /// No description provided for @activeTasksLabel.
  ///
  /// In en, this message translates to:
  /// **'Active tasks'**
  String get activeTasksLabel;

  /// No description provided for @completedTasksLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks'**
  String get completedTasksLabel;

  /// No description provided for @trashedTasksLabel.
  ///
  /// In en, this message translates to:
  /// **'Trashed tasks'**
  String get trashedTasksLabel;

  /// No description provided for @importModeMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge (keep existing tasks)'**
  String get importModeMerge;

  /// No description provided for @importModeReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace (overwrite all tasks)'**
  String get importModeReplace;

  /// No description provided for @restoreSettingsCheckbox.
  ///
  /// In en, this message translates to:
  /// **'Restore application settings'**
  String get restoreSettingsCheckbox;

  /// No description provided for @confirmReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get confirmReplaceTitle;

  /// No description provided for @confirmReplaceMessage.
  ///
  /// In en, this message translates to:
  /// **'This will overwrite all existing tasks with the backup. A recovery snapshot will be preserved.'**
  String get confirmReplaceMessage;

  /// No description provided for @confirmReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get confirmReplaceAction;

  /// No description provided for @invalidBackupFile.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup file or unsupported format'**
  String get invalidBackupFile;

  /// No description provided for @importConflictSummary.
  ///
  /// In en, this message translates to:
  /// **'Imported {imported} tasks, skipped {skipped} duplicates'**
  String importConflictSummary(int imported, int skipped);

  /// No description provided for @schedulingFailureWarning.
  ///
  /// In en, this message translates to:
  /// **'Some reminder notifications could not be scheduled.'**
  String get schedulingFailureWarning;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About PlanIt'**
  String get aboutSection;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'PlanIt'**
  String get appName;

  /// No description provided for @switchThemeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch theme'**
  String get switchThemeTooltip;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String selectedCount(int count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// No description provided for @deleteSelectedTasks.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get deleteSelectedTasks;

  /// No description provided for @tasksMovedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} tasks to Trash'**
  String tasksMovedToTrash(int count);

  /// No description provided for @bulkMoveToTrashDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Move selected tasks to Trash?'**
  String get bulkMoveToTrashDialogTitle;

  /// No description provided for @bulkMoveToTrashDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'The selected tasks will be moved to the Trash. You can restore them later.'**
  String get bulkMoveToTrashDialogMessage;

  /// No description provided for @restoreSelectedTasks.
  ///
  /// In en, this message translates to:
  /// **'Restore selected'**
  String get restoreSelectedTasks;

  /// No description provided for @deleteForeverSelectedTasks.
  ///
  /// In en, this message translates to:
  /// **'Delete selected permanently'**
  String get deleteForeverSelectedTasks;

  /// No description provided for @tasksRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} tasks'**
  String tasksRestored(int count);

  /// No description provided for @tasksDeletedForever.
  ///
  /// In en, this message translates to:
  /// **'Permanently deleted {count} tasks'**
  String tasksDeletedForever(int count);

  /// No description provided for @bulkDeleteForeverDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} tasks?'**
  String bulkDeleteForeverDialogTitle(int count);

  /// No description provided for @bulkDeleteForeverDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. The selected tasks will be deleted permanently.'**
  String get bulkDeleteForeverDialogMessage;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed. Please try again.'**
  String get operationFailed;

  /// No description provided for @sectionOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get sectionOverdue;

  /// No description provided for @sectionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get sectionToday;

  /// No description provided for @sectionUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get sectionUpcoming;

  /// No description provided for @sectionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sectionCompleted;

  /// No description provided for @reminder10m.
  ///
  /// In en, this message translates to:
  /// **'10 minutes before'**
  String get reminder10m;

  /// No description provided for @notificationScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled: {date}'**
  String notificationScheduled(String date);

  /// No description provided for @notificationReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {reminder}'**
  String notificationReminder(String reminder);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
