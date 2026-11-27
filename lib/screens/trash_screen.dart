import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/widgets/deletion_dialogs.dart';
import 'package:tasks_scheduler/widgets/returnable_list.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final Set<dynamic> _selectedTaskKeys = {};
  bool _isSelectionModeExplicit = false;

  bool get _isSelectionMode =>
      _isSelectionModeExplicit || _selectedTaskKeys.isNotEmpty;

  void _toggleTaskSelection(SaveTask task) {
    setState(() {
      if (_selectedTaskKeys.contains(task.key)) {
        _selectedTaskKeys.remove(task.key);
      } else {
        _selectedTaskKeys.add(task.key);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedTaskKeys.clear();
      _isSelectionModeExplicit = false;
    });
  }

  void _toggleSelectAll(List<SaveTask> visibleTasks) {
    setState(() {
      final allVisibleKeys = visibleTasks.map((t) => t.key).toSet();
      if (_selectedTaskKeys.containsAll(allVisibleKeys)) {
        _selectedTaskKeys.removeAll(allVisibleKeys);
      } else {
        _selectedTaskKeys.addAll(allVisibleKeys);
      }
    });
  }

  Future<void> _handleBulkRestore(
    TaskProvider taskProvider,
    List<SaveTask> allTrashed,
  ) async {
    final selectedTasks = allTrashed
        .where((t) => _selectedTaskKeys.contains(t.key))
        .toList();
    if (selectedTasks.isEmpty) return;

    final count = selectedTasks.length;
    try {
      await taskProvider.restoreTasks(selectedTasks);
      _clearSelection();
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count == 1 ? l10n.taskRestored : l10n.tasksRestored(count),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error restoring tasks: $e');
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.operationFailed)));
      }
    }
  }

  Future<void> _handleBulkDeleteForever(
    TaskProvider taskProvider,
    List<SaveTask> allTrashed,
  ) async {
    final selectedTasks = allTrashed
        .where((t) => _selectedTaskKeys.contains(t.key))
        .toList();
    if (selectedTasks.isEmpty) return;

    final confirmed = await confirmBulkDeleteForever(
      context,
      selectedTasks.length,
    );
    if (confirmed && mounted) {
      final count = selectedTasks.length;
      try {
        await taskProvider.deleteForeverTasks(selectedTasks);
        _clearSelection();
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                count == 1
                    ? l10n.taskDeletedForever
                    : l10n.tasksDeletedForever(count),
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error permanently deleting tasks: $e');
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.operationFailed)));
        }
      }
    }
  }

  @override
  void dispose() {
    _selectedTaskKeys.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final taskProvider = context.watch<TaskProvider>();
    final trashed = taskProvider.trashed;
    final theme = Theme.of(context);

    // If trash becomes empty while in selection mode, reset selection
    if (trashed.isEmpty && _isSelectionMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isSelectionMode) {
          _clearSelection();
        }
      });
    }

    final hasSelection = _selectedTaskKeys.isNotEmpty;
    final isAllSelected =
        trashed.isNotEmpty &&
        _selectedTaskKeys.containsAll(trashed.map((t) => t.key));

    return PopScope(
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _clearSelection();
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (_isSelectionMode) {
              _clearSelection();
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: _isSelectionMode && trashed.isNotEmpty
                ? AppBar(
                    leading: IconButton(
                      tooltip: l10n.cancelButton,
                      icon: const Icon(FluentIcons.dismiss_24_regular),
                      onPressed: _clearSelection,
                    ),
                    title: Text(l10n.selectedCount(_selectedTaskKeys.length)),
                    actions: [
                      IconButton(
                        tooltip: isAllSelected
                            ? l10n.deselectAll
                            : l10n.selectAll,
                        icon: Icon(
                          isAllSelected
                              ? FluentIcons.select_all_off_24_regular
                              : FluentIcons.select_all_on_24_regular,
                        ),
                        onPressed: () => _toggleSelectAll(trashed),
                      ),
                      IconButton(
                        tooltip: l10n.restoreSelectedTasks,
                        icon: const Icon(FluentIcons.arrow_reset_24_regular),
                        onPressed: hasSelection
                            ? () => _handleBulkRestore(taskProvider, trashed)
                            : null,
                      ),
                      IconButton(
                        tooltip: l10n.deleteForeverSelectedTasks,
                        icon: Icon(
                          FluentIcons.delete_dismiss_24_regular,
                          color: hasSelection ? theme.colorScheme.error : null,
                        ),
                        onPressed: hasSelection
                            ? () => _handleBulkDeleteForever(
                                taskProvider,
                                trashed,
                              )
                            : null,
                      ),
                    ],
                  )
                : AppBar(
                    title: Text(l10n.trashTitle),
                    actions: [
                      if (trashed.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _isSelectionModeExplicit = true;
                              });
                            },
                            icon: const Icon(
                              FluentIcons.select_all_on_20_regular,
                              size: 18,
                            ),
                            label: Text(
                              l10n.selectButton,
                              maxLines: 1,
                              softWrap: false,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.primary,
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
            body: trashed.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32.0,
                        vertical: 24.0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            FluentIcons.delete_dismiss_28_regular,
                            size: 64,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.trashEmpty,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: Text(
                              l10n.trashRestoreExplanation,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    itemCount: trashed.length,
                    itemBuilder: (context, index) {
                      final task = trashed[index];
                      final isSelected = _selectedTaskKeys.contains(task.key);
                      return returnableTile(
                        context,
                        taskProvider,
                        index,
                        totalCount: trashed.length,
                        isSelectionMode: _isSelectionMode,
                        isSelected: isSelected,
                        onToggleSelect: () => _toggleTaskSelection(task),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
