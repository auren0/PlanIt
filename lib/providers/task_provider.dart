import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/services/backup_service.dart';
import 'package:tasks_scheduler/services/notification_service.dart';

class TaskProvider extends ChangeNotifier {
  final List<SaveTask> _tasks = [];
  List<SaveTask> get tasks => _tasks;
  final List<SaveTask> _trashed = [];
  List<SaveTask> get trashed => _trashed;

  // Preserved for backwards compatibility with any existing callers
  List<SaveTask> get unsorted => _tasks;

  late final Box<SaveTask> _taskBox;
  late final Box<SaveTask> _trashedBox;
  late final Box<SaveTask> _unsortedBox;
  bool _initialized = false;
  Locale _notificationLocale = activeNotificationLocale;

  TaskProvider() {
    _init();
  }

  Future<void> _init() async {
    _taskBox = Hive.box<SaveTask>('tasks');
    _trashedBox = Hive.box<SaveTask>('trashed');
    _unsortedBox = Hive.box<SaveTask>('unsorted');

    // Unify any legacy unsorted tasks into the main tasks box to avoid separate storage
    if (_unsortedBox.isNotEmpty) {
      for (final key in _unsortedBox.keys.toList()) {
        final legacyTask = _unsortedBox.get(key);
        if (legacyTask != null) {
          await _taskBox.add(legacyTask);
        }
      }
      await _unsortedBox.clear();
    }

    _tasks.clear();
    _tasks.addAll(_taskBox.values);
    _trashed.clear();
    _trashed.addAll(_trashedBox.values);
    _initialized = true;

    // Reschedule active notifications on app startup / reboot
    await reconcileNotifications(locale: _notificationLocale);

    notifyListeners();
  }

  Future<void> reconcileNotifications({Locale? locale, DateTime? now}) async {
    final effectiveLocale = locale ?? _notificationLocale;
    await reconcileTaskNotifications(
      _tasks.toList(),
      locale: effectiveLocale,
      now: now,
    );
  }

  void handleLocaleChanged(Locale locale) {
    setNotificationLocale(locale);
    if (_notificationLocale.languageCode == locale.languageCode) {
      return;
    }
    _notificationLocale = Locale(locale.languageCode);
    if (_initialized) {
      unawaited(reconcileNotifications(locale: _notificationLocale));
    }
  }

  Future<void> addTask(SaveTask task) async {
    final key = await _taskBox.add(task);
    final added = _taskBox.get(key);
    if (added != null) {
      _tasks.add(added);
      if (added.isDone != true) {
        await scheduleTaskNotification(added);
      }
    }
    notifyListeners();
  }

  Future<void> deleteTask(SaveTask task) async {
    await cancelTaskNotification(task);

    final copiedTask = SaveTask(
      task: task.task,
      dateTime: task.dateTime,
      note: task.note,
      isDone: task.isDone,
      hasDate: task.hasDate,
      hasTime: task.hasTime,
      origin: 'tasks',
      reminderType: task.reminderType,
      reminderDateTime: task.reminderDateTime,
    );

    final trashedKey = await _trashedBox.add(copiedTask);
    final trashedTask = _trashedBox.get(trashedKey);
    if (trashedTask != null) {
      _trashed.add(trashedTask);
    }

    if (task.isInBox) {
      await task.delete();
    } else {
      await _taskBox.delete(task.key);
    }
    _tasks.remove(task);

    notifyListeners();
  }

  Future<void> deleteTasks(Iterable<SaveTask> tasks) async {
    for (final task in tasks.toList()) {
      await cancelTaskNotification(task);

      final copiedTask = SaveTask(
        task: task.task,
        dateTime: task.dateTime,
        note: task.note,
        isDone: task.isDone,
        hasDate: task.hasDate,
        hasTime: task.hasTime,
        origin: 'tasks',
        reminderType: task.reminderType,
        reminderDateTime: task.reminderDateTime,
      );

      final trashedKey = await _trashedBox.add(copiedTask);
      final trashedTask = _trashedBox.get(trashedKey);
      if (trashedTask != null) {
        _trashed.add(trashedTask);
      }

      if (task.isInBox) {
        await task.delete();
      } else {
        await _taskBox.delete(task.key);
      }
      _tasks.remove(task);
    }

    notifyListeners();
  }

  Future<void> restoreTask(SaveTask task) async {
    await restoreTasks([task]);
  }

  Future<void> restoreTasks(Iterable<SaveTask> tasks) async {
    for (final task in tasks.toList()) {
      if (task.isInBox) {
        await task.delete();
      } else {
        await _trashedBox.delete(task.key);
      }
      _trashed.remove(task);

      final copiedTask = SaveTask(
        task: task.task,
        dateTime: task.dateTime,
        note: task.note,
        isDone: task.isDone,
        hasDate: task.hasDate,
        hasTime: task.hasTime,
        origin: 'tasks',
        reminderType: task.reminderType,
        reminderDateTime: task.reminderDateTime,
      );

      final key = await _taskBox.add(copiedTask);
      final restored = _taskBox.get(key);
      if (restored != null) {
        _tasks.add(restored);
        if (restored.isDone != true) {
          await scheduleTaskNotification(restored);
        }
      }
    }

    notifyListeners();
  }

  Future<void> deleteForever(SaveTask task) async {
    await deleteForeverTasks([task]);
  }

  Future<void> deleteForeverTasks(Iterable<SaveTask> tasks) async {
    for (final task in tasks.toList()) {
      await cancelTaskNotification(task);
      if (task.isInBox) {
        await task.delete();
      } else {
        await _trashedBox.delete(task.key);
      }
      _trashed.remove(task);
    }

    notifyListeners();
  }

  Future<void> updateTask(SaveTask oldTask, SaveTask updatedTask) async {
    oldTask.task = updatedTask.task;
    oldTask.dateTime = updatedTask.dateTime;
    oldTask.note = updatedTask.note;
    oldTask.hasDate = updatedTask.hasDate;
    oldTask.hasTime = updatedTask.hasTime;
    oldTask.reminderType = updatedTask.reminderType;
    oldTask.reminderDateTime = updatedTask.reminderDateTime;

    await oldTask.save();

    if (oldTask.isDone == true) {
      await cancelTaskNotification(oldTask);
    } else {
      await scheduleTaskNotification(oldTask);
    }

    notifyListeners();
  }

  DateTime? _lastToggleTime;
  dynamic _lastToggledKey;

  Future<void> toggleTaskDone(SaveTask task, bool isDone) async {
    final now = DateTime.now();
    final taskKey = task.key ?? task.hashCode;
    if (_lastToggledKey == taskKey &&
        _lastToggleTime != null &&
        now.difference(_lastToggleTime!).inMilliseconds < 350) {
      return;
    }
    if (task.isDone == isDone) {
      return;
    }
    _lastToggledKey = taskKey;
    _lastToggleTime = now;

    task.isDone = isDone;
    await task.save();

    if (isDone) {
      await cancelTaskNotification(task);
    } else {
      await scheduleTaskNotification(task);
    }

    notifyListeners();
  }

  List<SaveTask> getTasksForToday(DateTime day) {
    return _tasks.where((task) {
      if (!task.hasDate || task.dateTime == null) return false;
      return task.dateTime!.year == day.year &&
          task.dateTime!.month == day.month &&
          task.dateTime!.day == day.day;
    }).toList();
  }

  Future<ImportResult> importBackupTasks(
    List<BackupTaskItem> backupTasks, {
    required ImportMode mode,
  }) async {
    int importedCount = 0;
    int skippedCount = 0;
    int schedulingFailureCount = 0;

    if (mode == ImportMode.replace) {
      // 1. Create a recoverable snapshot of existing data before replacement
      final snapshotTasks = <dynamic, SaveTask>{};
      for (final key in _taskBox.keys) {
        final t = _taskBox.get(key);
        if (t != null) {
          snapshotTasks[key] = SaveTask(
            task: t.task,
            dateTime: t.dateTime,
            note: t.note,
            isDone: t.isDone,
            hasDate: t.hasDate,
            hasTime: t.hasTime,
            origin: t.origin,
            reminderType: t.reminderType,
            reminderDateTime: t.reminderDateTime,
          );
        }
      }
      final snapshotTrashed = <dynamic, SaveTask>{};
      for (final key in _trashedBox.keys) {
        final t = _trashedBox.get(key);
        if (t != null) {
          snapshotTrashed[key] = SaveTask(
            task: t.task,
            dateTime: t.dateTime,
            note: t.note,
            isDone: t.isDone,
            hasDate: t.hasDate,
            hasTime: t.hasTime,
            origin: t.origin,
            reminderType: t.reminderType,
            reminderDateTime: t.reminderDateTime,
          );
        }
      }

      // 2. Cancel obsolete reminders for existing active tasks
      for (final task in _tasks) {
        await cancelTaskNotification(task);
      }

      try {
        await _taskBox.clear();
        await _trashedBox.clear();

        for (final item in backupTasks) {
          final saveTask = item.toSaveTask();
          if (item.isTrashed) {
            if (item.id != null) {
              await _trashedBox.put(item.id, saveTask);
            } else {
              await _trashedBox.add(saveTask);
            }
          } else {
            if (item.id != null) {
              await _taskBox.put(item.id, saveTask);
            } else {
              await _taskBox.add(saveTask);
            }
          }
          importedCount++;
        }

        _tasks.clear();
        _tasks.addAll(_taskBox.values);
        _trashed.clear();
        _trashed.addAll(_trashedBox.values);
      } catch (e) {
        // Recovery: restore from snapshot if replacement failed
        debugPrint('Import replacement failed, restoring local snapshot: $e');
        await _taskBox.clear();
        await _trashedBox.clear();
        for (final entry in snapshotTasks.entries) {
          await _taskBox.put(entry.key, entry.value);
        }
        for (final entry in snapshotTrashed.entries) {
          await _trashedBox.put(entry.key, entry.value);
        }
        _tasks.clear();
        _tasks.addAll(_taskBox.values);
        _trashed.clear();
        _trashed.addAll(_trashedBox.values);
        for (final task in _tasks) {
          if (task.isDone != true) {
            try {
              await scheduleTaskNotification(task);
            } catch (_) {}
          }
        }
        notifyListeners();
        rethrow;
      }

      // 3. Reconcile notifications for newly imported tasks
      for (final task in _tasks) {
        if (task.isDone != true) {
          try {
            await scheduleTaskNotification(task);
          } catch (e) {
            schedulingFailureCount++;
            debugPrint('Failed to schedule reminder after import: $e');
          }
        }
      }

      notifyListeners();
      return ImportResult(
        importedCount: importedCount,
        skippedCount: skippedCount,
        schedulingFailureCount: schedulingFailureCount,
        settingsRestored: false,
      );
    } else {
      // Merge mode: preserve existing data, deduplicate by stable task ID
      final existingTaskKeys = _taskBox.keys.toSet();
      final existingTrashedKeys = _trashedBox.keys.toSet();

      for (final item in backupTasks) {
        if (item.id != null) {
          if (item.isTrashed) {
            if (existingTrashedKeys.contains(item.id)) {
              skippedCount++;
              continue;
            }
            await _trashedBox.put(item.id, item.toSaveTask());
            existingTrashedKeys.add(item.id);
            importedCount++;
          } else {
            if (existingTaskKeys.contains(item.id)) {
              skippedCount++;
              continue;
            }
            final saveTask = item.toSaveTask();
            await _taskBox.put(item.id, saveTask);
            existingTaskKeys.add(item.id);
            importedCount++;

            if (saveTask.isDone != true) {
              try {
                await scheduleTaskNotification(saveTask);
              } catch (e) {
                schedulingFailureCount++;
                debugPrint('Failed to schedule reminder after merge: $e');
              }
            }
          }
        } else {
          final saveTask = item.toSaveTask();
          if (item.isTrashed) {
            await _trashedBox.add(saveTask);
          } else {
            final key = await _taskBox.add(saveTask);
            if (saveTask.isDone != true) {
              final added = _taskBox.get(key);
              if (added != null) {
                try {
                  await scheduleTaskNotification(added);
                } catch (e) {
                  schedulingFailureCount++;
                }
              }
            }
          }
          importedCount++;
        }
      }

      _tasks.clear();
      _tasks.addAll(_taskBox.values);
      _trashed.clear();
      _trashed.addAll(_trashedBox.values);
      notifyListeners();

      return ImportResult(
        importedCount: importedCount,
        skippedCount: skippedCount,
        schedulingFailureCount: schedulingFailureCount,
        settingsRestored: false,
      );
    }
  }
}
