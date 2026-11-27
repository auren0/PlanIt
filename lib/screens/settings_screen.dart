import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/accent_color_provider.dart';
import 'package:tasks_scheduler/providers/calendar_color_provider.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';
import 'package:tasks_scheduler/providers/locale_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/services/backup_service.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '1.0.0+1';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _version = info.buildNumber.isNotEmpty
              ? '${info.version}+${info.buildNumber}'
              : info.version;
        });
      }
    } catch (_) {
      // Fallback version preserved
    }
  }

  String _getAccentName(String key, AppLocalizations l10n) {
    switch (key) {
      case 'system':
        return l10n.accentSystem;
      case 'red':
        return l10n.accentRed;
      case 'orange':
        return l10n.accentOrange;
      case 'yellow':
        return l10n.accentYellow;
      case 'green':
        return l10n.accentGreen;
      case 'blue':
        return l10n.accentBlue;
      case 'purple':
        return l10n.accentPurple;
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final accentProvider = context.watch<AccentColorProvider>();
    final confirmationProvider = context.watch<ConfirmationProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        children: [
          // Appearance section
          Text(
            l10n.appearanceSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(FluentIcons.paint_brush_24_regular),
                      const SizedBox(width: 12),
                      Text(
                        l10n.themeTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 420;
                      final buttonSegments = [
                        ButtonSegment<AppThemeMode>(
                          value: AppThemeMode.system,
                          label: Text(
                            l10n.themeSystem,
                            maxLines: 1,
                            softWrap: false,
                          ),
                          icon: const Icon(
                            FluentIcons.phone_desktop_20_regular,
                          ),
                        ),
                        ButtonSegment<AppThemeMode>(
                          value: AppThemeMode.light,
                          label: Text(
                            l10n.themeLight,
                            maxLines: 1,
                            softWrap: false,
                          ),
                          icon: const Icon(
                            FluentIcons.weather_sunny_20_regular,
                          ),
                        ),
                        ButtonSegment<AppThemeMode>(
                          value: AppThemeMode.dark,
                          label: Text(
                            l10n.themeDark,
                            maxLines: 1,
                            softWrap: false,
                          ),
                          icon: const Icon(FluentIcons.weather_moon_20_regular),
                        ),
                        ButtonSegment<AppThemeMode>(
                          value: AppThemeMode.oled,
                          label: Text(
                            l10n.themeOled,
                            maxLines: 1,
                            softWrap: false,
                          ),
                          icon: const Icon(
                            FluentIcons.circle_half_fill_20_regular,
                          ),
                        ),
                      ];

                      if (isNarrow) {
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedButton<AppThemeMode>(
                            segments: buttonSegments,
                            selected: {themeProvider.appThemeMode},
                            onSelectionChanged: (newSelection) {
                              themeProvider.setAppThemeMode(newSelection.first);
                            },
                          ),
                        );
                      }

                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppThemeMode>(
                          segments: buttonSegments,
                          selected: {themeProvider.appThemeMode},
                          onSelectionChanged: (newSelection) {
                            themeProvider.setAppThemeMode(newSelection.first);
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(FluentIcons.color_24_regular),
                      const SizedBox(width: 12),
                      Text(
                        l10n.accentColorTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: AccentColorProvider.availableAccents.map((key) {
                      final isSelected = accentProvider.selectedAccent == key;
                      final name = _getAccentName(key, l10n);

                      if (key == 'system') {
                        return Tooltip(
                          message: name,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => accentProvider.setAccent(key),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).dividerColor,
                                  width: isSelected ? 3 : 1.5,
                                ),
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                              ),
                              child: Center(
                                child: isSelected
                                    ? Icon(
                                        FluentIcons.checkmark_20_filled,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      )
                                    : const Icon(
                                        FluentIcons.phone_desktop_20_regular,
                                        size: 20,
                                      ),
                              ),
                            ),
                          ),
                        );
                      }

                      final swatchColor =
                          AccentColorProvider.presetColors[key] ??
                          Colors.purple;
                      final isDarkBackground =
                          ThemeData.estimateBrightnessForColor(swatchColor) ==
                          Brightness.dark;

                      return Tooltip(
                        message: name,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => accentProvider.setAccent(key),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: swatchColor,
                              border: Border.all(
                                color: isSelected
                                    ? (isDarkBackground
                                          ? Colors.white
                                          : Colors.black)
                                    : Colors.transparent,
                                width: isSelected ? 3 : 0,
                              ),
                              boxShadow: [
                                if (isSelected)
                                  BoxShadow(
                                    color: swatchColor.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                              ],
                            ),
                            child: isSelected
                                ? Center(
                                    child: Icon(
                                      FluentIcons.checkmark_20_filled,
                                      color: isDarkBackground
                                          ? Colors.white
                                          : Colors.black,
                                      size: 22,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Confirmations section
          Text(
            l10n.confirmationsSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Column(
            children: [
              GroupedTile(
                index: 0,
                totalCount: 2,
                child: SwitchListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: getGroupedBorderRadius(0, 2),
                  ),
                  secondary: const Icon(FluentIcons.delete_24_regular),
                  title: Text(l10n.confirmMoveToTrashTitle),
                  subtitle: Text(l10n.confirmMoveToTrashSubtitle),
                  value: confirmationProvider.confirmMoveToTrash,
                  onChanged: (bool value) {
                    confirmationProvider.setConfirmMoveToTrash(value);
                  },
                ),
              ),
              GroupedTile(
                index: 1,
                totalCount: 2,
                child: SwitchListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: getGroupedBorderRadius(1, 2),
                  ),
                  secondary: const Icon(FluentIcons.delete_dismiss_24_regular),
                  title: Text(l10n.confirmDeleteForeverTitle),
                  subtitle: Text(l10n.confirmDeleteForeverSubtitle),
                  value: confirmationProvider.confirmDeleteForever,
                  onChanged: (bool value) {
                    confirmationProvider.setConfirmDeleteForever(value);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // General / Language section
          Text(
            l10n.generalSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(FluentIcons.local_language_24_regular),
                          const SizedBox(width: 12),
                          Text(
                            l10n.languageTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 360;
                          final langSegments = const [
                            ButtonSegment<String>(
                              value: 'en',
                              label: Text(
                                'English',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment<String>(
                              value: 'ru',
                              label: Text(
                                'Русский',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment<String>(
                              value: 'de',
                              label: Text(
                                'Deutsch',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ];

                          if (isNarrow) {
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SegmentedButton<String>(
                                segments: langSegments,
                                selected: {localeProvider.locale.languageCode},
                                onSelectionChanged: (newSelection) {
                                  localeProvider.setLocale(
                                    Locale(newSelection.first),
                                  );
                                },
                              ),
                            );
                          }

                          return SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<String>(
                              segments: langSegments,
                              selected: {localeProvider.locale.languageCode},
                              onSelectionChanged: (newSelection) {
                                localeProvider.setLocale(
                                  Locale(newSelection.first),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Data & Backup section
          Text(
            l10n.dataBackupSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          GroupedTile(
            index: 0,
            totalCount: 2,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: getGroupedBorderRadius(0, 2),
              ),
              leading: const Icon(FluentIcons.arrow_upload_24_regular),
              title: Text(l10n.exportDataTitle),
              subtitle: Text(l10n.exportDataSubtitle),
              trailing: const Icon(
                FluentIcons.chevron_right_24_regular,
                size: 16,
              ),
              onTap: () => _handleExportData(context),
            ),
          ),
          GroupedTile(
            index: 1,
            totalCount: 2,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: getGroupedBorderRadius(1, 2),
              ),
              leading: const Icon(FluentIcons.arrow_download_24_regular),
              title: Text(l10n.importDataTitle),
              subtitle: Text(l10n.importDataSubtitle),
              trailing: const Icon(
                FluentIcons.chevron_right_24_regular,
                size: 16,
              ),
              onTap: () => _handleImportData(context),
            ),
          ),

          const SizedBox(height: 24),

          // About PlanIt section
          Text(
            l10n.aboutSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          GroupedTile(
            index: 0,
            totalCount: 1,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: getGroupedBorderRadius(0, 1),
              ),
              leading: const Icon(FluentIcons.info_24_regular),
              title: Text(l10n.appName),
              subtitle: Text('${l10n.versionLabel} $_version'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleExportData(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final accentProvider = Provider.of<AccentColorProvider>(
      context,
      listen: false,
    );
    final confirmationProvider = Provider.of<ConfirmationProvider>(
      context,
      listen: false,
    );
    final calendarColorProvider = Provider.of<CalendarColorProvider>(
      context,
      listen: false,
    );

    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      final suggestedFileName = 'planit_backup_$dateStr.json';

      final settings = BackupSettings(
        themeMode: themeProvider.appThemeMode.name,
        language: localeProvider.locale.languageCode,
        accentColor: accentProvider.selectedAccent,
        confirmMoveToTrash: confirmationProvider.confirmMoveToTrash,
        confirmDeleteForever: confirmationProvider.confirmDeleteForever,
        hasCustomTodayColor: calendarColorProvider.hasCustomTodayColor,
        hasCustomSelectedColor: calendarColorProvider.hasCustomSelectedColor,
        todayColorValue: calendarColorProvider.todayColor.toARGB32(),
        selectedDayColorValue: calendarColorProvider.selectedDayColor
            .toARGB32(),
      );

      final backupService = BackupService();
      final jsonContent = backupService.createBackupJson(
        tasks: taskProvider.tasks,
        trashed: taskProvider.trashed,
        settings: settings,
      );

      final success = await backupService.saveBackupToFile(
        jsonContent: jsonContent,
        suggestedFileName: suggestedFileName,
        dialogTitle: l10n.exportDataTitle,
      );

      if (success) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text(l10n.exportSuccess)),
        );
      }
    } catch (e) {
      debugPrint('Export error: $e');
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.exportFailed)),
      );
    }
  }

  Future<void> _handleImportData(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final backupService = BackupService();

    String? rawJson;
    try {
      rawJson = await backupService.pickBackupFile();
    } catch (e) {
      debugPrint('Pick file error: $e');
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.invalidBackupFile)),
      );
      return;
    }

    if (rawJson == null) {
      return;
    }

    BackupValidationResult validationResult;
    try {
      validationResult = backupService.validateAndParseBackup(rawJson);
    } catch (e) {
      debugPrint('Validation error: $e');
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.invalidBackupFile)),
      );
      return;
    }

    if (!context.mounted) return;

    final options = await showDialog<_ImportOptions>(
      context: context,
      builder: (dialogCtx) =>
          _ImportPreviewDialog(validationResult: validationResult),
    );

    if (options == null || !context.mounted) return;

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final accentProvider = Provider.of<AccentColorProvider>(
      context,
      listen: false,
    );
    final confirmationProvider = Provider.of<ConfirmationProvider>(
      context,
      listen: false,
    );
    final calendarColorProvider = Provider.of<CalendarColorProvider>(
      context,
      listen: false,
    );

    try {
      final importResult = await taskProvider.importBackupTasks(
        validationResult.data.tasks,
        mode: options.mode,
      );

      if (options.restoreSettings && validationResult.data.settings != null) {
        await backupService.restoreSettings(
          settings: validationResult.data.settings!,
          themeProvider: themeProvider,
          localeProvider: localeProvider,
          accentProvider: accentProvider,
          confirmationProvider: confirmationProvider,
          calendarColorProvider: calendarColorProvider,
        );
      }

      final buffer = StringBuffer(l10n.importSuccess);
      if (options.mode == ImportMode.merge && importResult.skippedCount > 0) {
        buffer.write('. ');
        buffer.write(
          l10n.importConflictSummary(
            importResult.importedCount,
            importResult.skippedCount,
          ),
        );
      }
      if (importResult.schedulingFailureCount > 0) {
        buffer.write(' ');
        buffer.write(l10n.schedulingFailureWarning);
      }

      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(buffer.toString())),
      );
    } catch (e) {
      debugPrint('Import execute error: $e');
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(l10n.importFailed)),
      );
    }
  }
}

class _ImportOptions {
  final ImportMode mode;
  final bool restoreSettings;

  const _ImportOptions({required this.mode, required this.restoreSettings});
}

class _ImportPreviewDialog extends StatefulWidget {
  final BackupValidationResult validationResult;

  const _ImportPreviewDialog({required this.validationResult});

  @override
  State<_ImportPreviewDialog> createState() => _ImportPreviewDialogState();
}

class _ImportPreviewDialogState extends State<_ImportPreviewDialog> {
  ImportMode _mode = ImportMode.merge;
  bool _restoreSettings = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final formattedDate = DateFormat.yMd(
      localeCode,
    ).add_jm().format(widget.validationResult.data.exportedAt.toLocal());

    return AlertDialog(
      title: Row(
        children: [
          const Icon(FluentIcons.arrow_download_24_regular),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.importPreviewTitle)),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.backupDateLabel}: $formattedDate',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _buildCountRow(
                      context,
                      FluentIcons.task_list_square_ltr_24_regular,
                      l10n.totalTasksLabel,
                      widget.validationResult.totalCount,
                    ),
                    const Divider(height: 12),
                    _buildCountRow(
                      context,
                      FluentIcons.clock_24_regular,
                      l10n.activeTasksLabel,
                      widget.validationResult.activeCount,
                    ),
                    const SizedBox(height: 6),
                    _buildCountRow(
                      context,
                      FluentIcons.checkmark_circle_24_regular,
                      l10n.completedTasksLabel,
                      widget.validationResult.completedCount,
                    ),
                    const SizedBox(height: 6),
                    _buildCountRow(
                      context,
                      FluentIcons.delete_24_regular,
                      l10n.trashedTasksLabel,
                      widget.validationResult.trashedCount,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              RadioGroup<ImportMode>(
                groupValue: _mode,
                onChanged: (val) {
                  if (val != null) setState(() => _mode = val);
                },
                child: Column(
                  children: [
                    RadioListTile<ImportMode>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: ImportMode.merge,
                      title: Text(l10n.importModeMerge),
                    ),
                    RadioListTile<ImportMode>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: ImportMode.replace,
                      title: Text(l10n.importModeReplace),
                    ),
                  ],
                ),
              ),
              if (widget.validationResult.data.settings != null) ...[
                const Divider(height: 16),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: _restoreSettings,
                  title: Text(l10n.restoreSettingsCheckbox),
                  onChanged: (val) {
                    setState(() => _restoreSettings = val ?? false);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () async {
            if (_mode == ImportMode.replace) {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (confirmCtx) => AlertDialog(
                  title: Row(
                    children: [
                      Icon(
                        FluentIcons.warning_24_filled,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l10n.confirmReplaceTitle)),
                    ],
                  ),
                  content: Text(l10n.confirmReplaceMessage),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(confirmCtx).pop(false),
                      child: Text(
                        MaterialLocalizations.of(context).cancelButtonLabel,
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        foregroundColor: theme.colorScheme.onError,
                      ),
                      onPressed: () => Navigator.of(confirmCtx).pop(true),
                      child: Text(l10n.confirmReplaceAction),
                    ),
                  ],
                ),
              );

              if (confirmed != true) return;
            }

            if (!context.mounted) return;
            Navigator.of(context).pop(
              _ImportOptions(mode: _mode, restoreSettings: _restoreSettings),
            );
          },
          child: Text(l10n.importDataTitle),
        ),
      ],
    );
  }

  Widget _buildCountRow(
    BuildContext context,
    IconData icon,
    String label,
    int count,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          '$count',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
