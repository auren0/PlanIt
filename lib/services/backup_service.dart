import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Uint8List, debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/providers/accent_color_provider.dart';
import 'package:tasks_scheduler/providers/calendar_color_provider.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';
import 'package:tasks_scheduler/providers/locale_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';

enum ImportMode { merge, replace }

class BackupValidationException implements Exception {
  final String message;
  const BackupValidationException(this.message);

  @override
  String toString() => message;
}

class BackupTaskItem {
  final dynamic id;
  final String task;
  final String? note;
  final DateTime? dateTime;
  final bool hasDate;
  final bool hasTime;
  final bool isDone;
  final String origin;
  final String reminderType;
  final DateTime? reminderDateTime;
  final bool isTrashed;

  BackupTaskItem({
    required this.id,
    required this.task,
    this.note,
    this.dateTime,
    required this.hasDate,
    required this.hasTime,
    required this.isDone,
    this.origin = 'tasks',
    this.reminderType = 'none',
    this.reminderDateTime,
    required this.isTrashed,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'task': task,
    if (note != null) 'note': note,
    if (dateTime != null) 'dateTime': dateTime!.toIso8601String(),
    'hasDate': hasDate,
    'hasTime': hasTime,
    'isDone': isDone,
    'origin': origin,
    'reminderType': reminderType,
    if (reminderDateTime != null)
      'reminderDateTime': reminderDateTime!.toIso8601String(),
    'isTrashed': isTrashed,
  };

  factory BackupTaskItem.fromJson(Map<String, dynamic> json) {
    DateTime? dt;
    if (json['dateTime'] is String) {
      dt = DateTime.tryParse(json['dateTime'] as String);
    }
    DateTime? rdt;
    if (json['reminderDateTime'] is String) {
      rdt = DateTime.tryParse(json['reminderDateTime'] as String);
    }

    return BackupTaskItem(
      id: json['id'],
      task: json['task'] as String,
      note: json['note'] as String?,
      dateTime: dt,
      hasDate: json['hasDate'] as bool? ?? false,
      hasTime: json['hasTime'] as bool? ?? false,
      isDone: json['isDone'] as bool? ?? false,
      origin: json['origin'] as String? ?? 'tasks',
      reminderType: json['reminderType'] as String? ?? 'none',
      reminderDateTime: rdt,
      isTrashed: json['isTrashed'] as bool? ?? false,
    );
  }

  SaveTask toSaveTask() {
    return SaveTask(
      task: task,
      dateTime: dateTime,
      note: note,
      isDone: isDone,
      hasDate: hasDate,
      hasTime: hasTime,
      origin: origin,
      reminderType: reminderType,
      reminderDateTime: reminderDateTime,
    );
  }
}

class BackupSettings {
  final String? themeMode;
  final String? language;
  final String? accentColor;
  final bool? confirmMoveToTrash;
  final bool? confirmDeleteForever;
  final bool? hasCustomTodayColor;
  final bool? hasCustomSelectedColor;
  final int? todayColorValue;
  final int? selectedDayColorValue;

  BackupSettings({
    this.themeMode,
    this.language,
    this.accentColor,
    this.confirmMoveToTrash,
    this.confirmDeleteForever,
    this.hasCustomTodayColor,
    this.hasCustomSelectedColor,
    this.todayColorValue,
    this.selectedDayColorValue,
  });

  Map<String, dynamic> toJson() => {
    if (themeMode != null) 'themeMode': themeMode,
    if (language != null) 'language': language,
    if (accentColor != null) 'accentColor': accentColor,
    if (confirmMoveToTrash != null) 'confirmMoveToTrash': confirmMoveToTrash,
    if (confirmDeleteForever != null)
      'confirmDeleteForever': confirmDeleteForever,
    if (hasCustomTodayColor != null) 'hasCustomTodayColor': hasCustomTodayColor,
    if (hasCustomSelectedColor != null)
      'hasCustomSelectedColor': hasCustomSelectedColor,
    if (todayColorValue != null) 'todayColorValue': todayColorValue,
    if (selectedDayColorValue != null)
      'selectedDayColorValue': selectedDayColorValue,
  };

  factory BackupSettings.fromJson(Map<String, dynamic> json) {
    return BackupSettings(
      themeMode: json['themeMode'] as String?,
      language: json['language'] as String?,
      accentColor: json['accentColor'] as String?,
      confirmMoveToTrash: json['confirmMoveToTrash'] as bool?,
      confirmDeleteForever: json['confirmDeleteForever'] as bool?,
      hasCustomTodayColor: json['hasCustomTodayColor'] as bool?,
      hasCustomSelectedColor: json['hasCustomSelectedColor'] as bool?,
      todayColorValue: json['todayColorValue'] as int?,
      selectedDayColorValue: json['selectedDayColorValue'] as int?,
    );
  }
}

class BackupData {
  static const int currentVersion = 1;

  final int version;
  final DateTime exportedAt;
  final String app;
  final List<BackupTaskItem> tasks;
  final BackupSettings? settings;

  BackupData({
    this.version = currentVersion,
    required this.exportedAt,
    this.app = 'PlanIt',
    required this.tasks,
    this.settings,
  });

  Map<String, dynamic> toJson() => {
    r'$schema': 'https://planit.app/schemas/backup-v1.json',
    'version': version,
    'exportedAt': exportedAt.toIso8601String(),
    'app': app,
    'tasks': tasks.map((t) => t.toJson()).toList(),
    if (settings != null) 'settings': settings!.toJson(),
  };
}

class BackupValidationResult {
  final BackupData data;
  final int totalCount;
  final int activeCount;
  final int completedCount;
  final int trashedCount;

  BackupValidationResult({
    required this.data,
    required this.totalCount,
    required this.activeCount,
    required this.completedCount,
    required this.trashedCount,
  });
}

class ImportResult {
  final int importedCount;
  final int skippedCount;
  final int schedulingFailureCount;
  final bool settingsRestored;

  ImportResult({
    required this.importedCount,
    required this.skippedCount,
    required this.schedulingFailureCount,
    required this.settingsRestored,
  });
}

class BackupService {
  static const int maxFileSizeBytes = 15 * 1024 * 1024; // 15 MB

  String createBackupJson({
    required List<SaveTask> tasks,
    required List<SaveTask> trashed,
    required BackupSettings settings,
  }) {
    final taskItems = <BackupTaskItem>[];

    for (final t in tasks) {
      taskItems.add(
        BackupTaskItem(
          id: t.key,
          task: t.task,
          note: t.note,
          dateTime: t.dateTime,
          hasDate: t.hasDate,
          hasTime: t.hasTime,
          isDone: t.isDone ?? false,
          origin: t.origin,
          reminderType: t.reminderType,
          reminderDateTime: t.reminderDateTime,
          isTrashed: false,
        ),
      );
    }

    for (final t in trashed) {
      taskItems.add(
        BackupTaskItem(
          id: t.key,
          task: t.task,
          note: t.note,
          dateTime: t.dateTime,
          hasDate: t.hasDate,
          hasTime: t.hasTime,
          isDone: t.isDone ?? false,
          origin: t.origin,
          reminderType: t.reminderType,
          reminderDateTime: t.reminderDateTime,
          isTrashed: true,
        ),
      );
    }

    final backup = BackupData(
      exportedAt: DateTime.now().toUtc(),
      tasks: taskItems,
      settings: settings,
    );

    return const JsonEncoder.withIndent('  ').convert(backup.toJson());
  }

  BackupValidationResult validateAndParseBackup(String rawJson) {
    if (rawJson.length > maxFileSizeBytes) {
      throw const BackupValidationException(
        'Backup file exceeds size limit (15 MB)',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (e) {
      throw const BackupValidationException('Malformed JSON file');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupValidationException('Root JSON must be an object');
    }

    final version = decoded['version'];
    if (version is! int || version < 1 || version > BackupData.currentVersion) {
      throw BackupValidationException(
        'Unsupported backup version: $version (expected 1)',
      );
    }

    final exportedAtStr = decoded['exportedAt'];
    if (exportedAtStr is! String) {
      throw const BackupValidationException('Missing exportedAt timestamp');
    }
    final exportedAt = DateTime.tryParse(exportedAtStr);
    if (exportedAt == null) {
      throw const BackupValidationException(
        'Invalid exportedAt timestamp format',
      );
    }

    final tasksRaw = decoded['tasks'];
    if (tasksRaw is! List) {
      throw const BackupValidationException('Tasks field must be a valid list');
    }

    final parsedTasks = <BackupTaskItem>[];
    int activeCount = 0;
    int completedCount = 0;
    int trashedCount = 0;

    for (int i = 0; i < tasksRaw.length; i++) {
      final item = tasksRaw[i];
      if (item is! Map<String, dynamic>) {
        throw BackupValidationException(
          'Task at index $i is not a valid JSON object',
        );
      }
      final title = item['task'];
      if (title is! String || title.trim().isEmpty) {
        throw BackupValidationException(
          'Task at index $i is missing required non-empty task title',
        );
      }

      final taskItem = BackupTaskItem.fromJson(item);
      parsedTasks.add(taskItem);

      if (taskItem.isTrashed) {
        trashedCount++;
      } else if (taskItem.isDone) {
        completedCount++;
      } else {
        activeCount++;
      }
    }

    BackupSettings? settings;
    if (decoded['settings'] is Map<String, dynamic>) {
      settings = BackupSettings.fromJson(
        decoded['settings'] as Map<String, dynamic>,
      );
    }

    final backupData = BackupData(
      version: version,
      exportedAt: exportedAt,
      app: decoded['app'] as String? ?? 'PlanIt',
      tasks: parsedTasks,
      settings: settings,
    );

    return BackupValidationResult(
      data: backupData,
      totalCount: parsedTasks.length,
      activeCount: activeCount,
      completedCount: completedCount,
      trashedCount: trashedCount,
    );
  }

  Future<bool> saveBackupToFile({
    required String jsonContent,
    required String suggestedFileName,
    required String dialogTitle,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));

    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: suggestedFileName,
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );

    if (savePath == null) {
      return false;
    }

    // On desktop platforms, write the file explicitly if a path is returned
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      try {
        final file = File(savePath);
        await file.writeAsBytes(bytes, flush: true);
      } catch (e) {
        debugPrint('Desktop save file write: $e');
      }
    }

    return true;
  }

  Future<String?> pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final picked = result.files.first;
    if (picked.size > maxFileSizeBytes) {
      throw const BackupValidationException(
        'Backup file exceeds size limit (15 MB)',
      );
    }

    if (picked.bytes != null) {
      return utf8.decode(picked.bytes!);
    }

    if (picked.path != null) {
      final file = File(picked.path!);
      final len = await file.length();
      if (len > maxFileSizeBytes) {
        throw const BackupValidationException(
          'Backup file exceeds size limit (15 MB)',
        );
      }
      return await file.readAsString();
    }

    throw const BackupValidationException('Unable to read selected file');
  }

  Future<void> restoreSettings({
    required BackupSettings settings,
    required ThemeProvider themeProvider,
    required LocaleProvider localeProvider,
    required AccentColorProvider accentProvider,
    required ConfirmationProvider confirmationProvider,
    required CalendarColorProvider calendarColorProvider,
  }) async {
    if (settings.themeMode != null) {
      for (final mode in AppThemeMode.values) {
        if (mode.name == settings.themeMode) {
          await themeProvider.setAppThemeMode(mode);
          break;
        }
      }
    }

    if (settings.language != null) {
      await localeProvider.setLocale(Locale(settings.language!));
    }

    if (settings.accentColor != null) {
      await accentProvider.setAccent(settings.accentColor!);
    }

    if (settings.confirmMoveToTrash != null) {
      await confirmationProvider.setConfirmMoveToTrash(
        settings.confirmMoveToTrash!,
      );
    }

    if (settings.confirmDeleteForever != null) {
      await confirmationProvider.setConfirmDeleteForever(
        settings.confirmDeleteForever!,
      );
    }

    if (settings.hasCustomTodayColor == true &&
        settings.todayColorValue != null) {
      await calendarColorProvider.setTodayColor(
        Color(settings.todayColorValue!),
      );
    } else if (settings.hasCustomTodayColor == false) {
      await calendarColorProvider.resetTodayColor();
    }

    if (settings.hasCustomSelectedColor == true &&
        settings.selectedDayColorValue != null) {
      await calendarColorProvider.setSelectedDayColor(
        Color(settings.selectedDayColorValue!),
      );
    } else if (settings.hasCustomSelectedColor == false) {
      await calendarColorProvider.resetSelectedDayColor();
    }
  }
}
