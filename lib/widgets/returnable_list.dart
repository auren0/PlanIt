import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/widgets/deletion_dialogs.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';

Widget returnableTile(
  BuildContext context,
  TaskProvider taskProvider,
  int index, {
  int? totalCount,
  bool isSelectionMode = false,
  bool isSelected = false,
  VoidCallback? onToggleSelect,
}) {
  final count = totalCount ?? taskProvider.trashed.length;
  final l10n = AppLocalizations.of(context)!;
  final trash = taskProvider.trashed[index];
  final localeCode = Localizations.localeOf(context).languageCode;
  final dateFormatted = trash.dateTime != null
      ? DateFormat.yMd(localeCode).format(trash.dateTime!)
      : '';
  final isDesktop =
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
  final borderRadius = getGroupedBorderRadius(index, count);

  Future<void> handleDeleteForever() async {
    final confirmed = await confirmDeleteForever(context);
    if (confirmed && context.mounted) {
      await taskProvider.deleteForever(trash);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.taskDeletedForever)));
      }
    }
  }

  final subtitleWidget =
      (dateFormatted.isNotEmpty ||
          (trash.note != null && trash.note!.isNotEmpty))
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dateFormatted.isNotEmpty) Text(dateFormatted),
            if (trash.note != null && trash.note!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(trash.note!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        )
      : null;

  final tileColor = isSelected
      ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5)
      : null;

  if (isDesktop) {
    return GroupedTile(
      index: index,
      totalCount: count,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
        tileColor: tileColor,
        onTap: isSelectionMode ? onToggleSelect : null,
        onLongPress: onToggleSelect,
        leading: isSelectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (_) => onToggleSelect?.call(),
              )
            : const Icon(FluentIcons.task_list_square_ltr_24_regular),
        title: Text(trash.task),
        subtitle: subtitleWidget,
        trailing: isSelectionMode
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.restoreAction,
                    onPressed: () {
                      taskProvider.restoreTask(trash);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.taskRestored)),
                      );
                    },
                    icon: const Icon(FluentIcons.arrow_reset_24_regular),
                  ),
                  IconButton(
                    tooltip: l10n.deleteAction,
                    onPressed: handleDeleteForever,
                    icon: const Icon(FluentIcons.delete_dismiss_24_regular),
                  ),
                ],
              ),
      ),
    );
  }

  return GroupedTile(
    index: index,
    totalCount: count,
    child: Slidable(
      enabled: !isSelectionMode,
      endActionPane: ActionPane(
        motion: const StretchMotion(),
        children: [
          CustomSlidableAction(
            onPressed: (context) {
              taskProvider.restoreTask(trash);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.taskRestored)));
            },
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            child: Semantics(
              label: l10n.restoreAction,
              button: true,
              child: const Icon(FluentIcons.arrow_reset_24_regular, size: 24),
            ),
          ),
          CustomSlidableAction(
            onPressed: (context) => handleDeleteForever(),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            child: Semantics(
              label: l10n.deleteAction,
              button: true,
              child: const Icon(
                FluentIcons.delete_dismiss_24_regular,
                size: 24,
              ),
            ),
          ),
        ],
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
        tileColor: tileColor,
        onTap: isSelectionMode ? onToggleSelect : null,
        onLongPress: onToggleSelect,
        leading: isSelectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (_) => onToggleSelect?.call(),
              )
            : const Icon(FluentIcons.task_list_square_ltr_24_regular),
        title: Text(trash.task),
        subtitle: subtitleWidget,
      ),
    ),
  );
}
