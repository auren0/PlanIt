// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PlanIt';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navSettings => 'Settings';

  @override
  String get navTrash => 'Trash';

  @override
  String get yourTasks => 'Your Tasks';

  @override
  String get emptyTaskList => 'Your list is empty';

  @override
  String get addTask => 'Add Task';

  @override
  String get editTask => 'Edit Task';

  @override
  String get createTask => 'Create Task';

  @override
  String get taskFieldLabel => 'Task';

  @override
  String get taskFieldHint => 'Enter task';

  @override
  String get taskFieldEmptyError => 'Please enter your task!';

  @override
  String get noteFieldLabel => 'Note';

  @override
  String get noteFieldHint => 'Enter a note for the task if needed';

  @override
  String get dateLabel => 'Date';

  @override
  String get dateHint => 'Select date';

  @override
  String get timeLabel => 'Time';

  @override
  String get timeHint => 'Select time';

  @override
  String get noDateLabel => 'No date';

  @override
  String get filterAllTasks => 'All tasks';

  @override
  String get filterScheduled => 'Scheduled';

  @override
  String get filterNoDate => 'No date';

  @override
  String get viewInCalendar => 'View in calendar';

  @override
  String get clearDate => 'Clear date';

  @override
  String get clearTime => 'Clear time';

  @override
  String get saveButton => 'Save';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get selectButton => 'Select';

  @override
  String get deleteAction => 'Delete';

  @override
  String get restoreAction => 'Restore';

  @override
  String get taskRestored => 'Task restored';

  @override
  String get taskDeletedForever => 'Task deleted permanently';

  @override
  String get taskMovedToTrash => 'Task moved to trash';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmpty => 'Trash is empty';

  @override
  String get trashRestoreExplanation =>
      'Deleted tasks appear here and can be restored or deleted permanently.';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get pickTodayColor => 'Pick color for today';

  @override
  String get pickSelectedDayColor => 'Pick color for selected day';

  @override
  String get noTasksForDay => 'No tasks for this day';

  @override
  String get testNotificationTitle => 'Test Notification';

  @override
  String get testNotificationBody => 'If you see this, everything works';

  @override
  String get testNotificationMenu => 'Test notification';

  @override
  String get testNotificationChannel => 'Test Notifications';

  @override
  String get testNotificationDescription => 'For testing notifications';

  @override
  String get taskReminderNotificationTitle => 'Task Reminder';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get generalSection => 'General';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeOled => 'OLED';

  @override
  String get accentColorTitle => 'Accent Color';

  @override
  String get accentSystem => 'System';

  @override
  String get accentRed => 'Red';

  @override
  String get accentOrange => 'Orange';

  @override
  String get accentYellow => 'Yellow';

  @override
  String get accentGreen => 'Green';

  @override
  String get accentBlue => 'Blue';

  @override
  String get accentPurple => 'Purple';

  @override
  String get confirmationsSection => 'Confirmations';

  @override
  String get confirmMoveToTrashTitle => 'Confirm moving to Trash';

  @override
  String get confirmMoveToTrashSubtitle =>
      'Show confirmation dialog before moving a task to Trash';

  @override
  String get confirmDeleteForeverTitle => 'Confirm permanent deletion';

  @override
  String get confirmDeleteForeverSubtitle =>
      'Show confirmation dialog before deleting a task permanently';

  @override
  String get moveToTrashDialogTitle => 'Move to Trash?';

  @override
  String get moveToTrashDialogMessage =>
      'This task will be moved to the Trash. You can restore it later.';

  @override
  String get moveToTrashAction => 'Move to Trash';

  @override
  String get deleteForeverDialogTitle => 'Permanently delete task?';

  @override
  String get deleteForeverDialogMessage =>
      'This action cannot be undone. The task will be deleted permanently.';

  @override
  String get deleteForeverAction => 'Delete Permanently';

  @override
  String get languageTitle => 'Language';

  @override
  String get resetToDefault => 'Reset to default';

  @override
  String get newTask => 'New task';

  @override
  String get reminderLabel => 'Reminder';

  @override
  String get reminderNone => 'No reminder';

  @override
  String get reminderAtTime => 'At scheduled time';

  @override
  String get reminder5m => '5 minutes before';

  @override
  String get reminder15m => '15 minutes before';

  @override
  String get reminder30m => '30 minutes before';

  @override
  String get reminder1h => '1 hour before';

  @override
  String get reminder1d => '1 day before';

  @override
  String get reminder2d => '2 days before';

  @override
  String get reminder7d => '7 days before';

  @override
  String get reminderCustom => 'Custom reminder';

  @override
  String get reminderCustomDateHint => 'Reminder date';

  @override
  String get reminderCustomTimeHint => 'Reminder time';

  @override
  String get reminderScheduledFor => 'Reminder set for';

  @override
  String get notificationInitError =>
      'Notification service failed to initialize. Reminders may not be displayed.';

  @override
  String get dataBackupSection => 'Data & Backup';

  @override
  String get exportDataTitle => 'Export data';

  @override
  String get exportDataSubtitle =>
      'Save tasks and settings to a JSON backup file';

  @override
  String get importDataTitle => 'Import data';

  @override
  String get importDataSubtitle =>
      'Restore tasks and settings from a JSON backup file';

  @override
  String get exportSuccess => 'Data exported successfully';

  @override
  String get exportFailed => 'Failed to export data';

  @override
  String get importSuccess => 'Data imported successfully';

  @override
  String get importFailed => 'Failed to import data';

  @override
  String get importPreviewTitle => 'Backup preview';

  @override
  String get backupDateLabel => 'Backup date';

  @override
  String get totalTasksLabel => 'Total tasks';

  @override
  String get activeTasksLabel => 'Active tasks';

  @override
  String get completedTasksLabel => 'Completed tasks';

  @override
  String get trashedTasksLabel => 'Trashed tasks';

  @override
  String get importModeMerge => 'Merge (keep existing tasks)';

  @override
  String get importModeReplace => 'Replace (overwrite all tasks)';

  @override
  String get restoreSettingsCheckbox => 'Restore application settings';

  @override
  String get confirmReplaceTitle => 'Replace all data?';

  @override
  String get confirmReplaceMessage =>
      'This will overwrite all existing tasks with the backup. A recovery snapshot will be preserved.';

  @override
  String get confirmReplaceAction => 'Replace';

  @override
  String get invalidBackupFile => 'Invalid backup file or unsupported format';

  @override
  String importConflictSummary(int imported, int skipped) {
    return 'Imported $imported tasks, skipped $skipped duplicates';
  }

  @override
  String get schedulingFailureWarning =>
      'Some reminder notifications could not be scheduled.';

  @override
  String get aboutSection => 'About PlanIt';

  @override
  String get versionLabel => 'Version';

  @override
  String get appName => 'PlanIt';

  @override
  String get switchThemeTooltip => 'Switch theme';

  @override
  String selectedCount(int count) {
    return 'Selected: $count';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get deleteSelectedTasks => 'Delete selected';

  @override
  String tasksMovedToTrash(int count) {
    return 'Moved $count tasks to Trash';
  }

  @override
  String get bulkMoveToTrashDialogTitle => 'Move selected tasks to Trash?';

  @override
  String get bulkMoveToTrashDialogMessage =>
      'The selected tasks will be moved to the Trash. You can restore them later.';

  @override
  String get restoreSelectedTasks => 'Restore selected';

  @override
  String get deleteForeverSelectedTasks => 'Delete selected permanently';

  @override
  String tasksRestored(int count) {
    return 'Restored $count tasks';
  }

  @override
  String tasksDeletedForever(int count) {
    return 'Permanently deleted $count tasks';
  }

  @override
  String bulkDeleteForeverDialogTitle(int count) {
    return 'Permanently delete $count tasks?';
  }

  @override
  String get bulkDeleteForeverDialogMessage =>
      'This action cannot be undone. The selected tasks will be deleted permanently.';

  @override
  String get operationFailed => 'Operation failed. Please try again.';

  @override
  String get sectionOverdue => 'Overdue';

  @override
  String get sectionToday => 'Today';

  @override
  String get sectionUpcoming => 'Upcoming';

  @override
  String get sectionCompleted => 'Completed';

  @override
  String get reminder10m => '10 minutes before';

  @override
  String notificationScheduled(String date) {
    return 'Scheduled: $date';
  }

  @override
  String notificationReminder(String reminder) {
    return 'Reminder: $reminder';
  }
}
