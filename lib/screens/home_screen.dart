import 'dart:async';
import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/navigation_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/screens/calendar_screen.dart';
import 'package:tasks_scheduler/screens/create_task_screen.dart';
import 'package:tasks_scheduler/screens/settings_screen.dart';
import 'package:tasks_scheduler/screens/trash_screen.dart';
import 'package:tasks_scheduler/services/notification_service.dart';
import 'package:tasks_scheduler/utils/task_grouping.dart';
import 'package:tasks_scheduler/widgets/deletion_dialogs.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';

enum TaskDateFilter { all, scheduled, noDate }

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const List<Widget> _destinations = [
    TasksView(),
    CalendarScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final nav = context.watch<NavigationProvider>();
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: nav.selectedIndex,
              onDestinationSelected: (index) {
                nav.setIndex(index);
              },
              labelType: NavigationRailLabelType.all,
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(FluentIcons.checkbox_checked_24_regular),
                  selectedIcon: const Icon(
                    FluentIcons.checkbox_checked_24_filled,
                  ),
                  label: Text(l10n.navTasks),
                ),
                NavigationRailDestination(
                  icon: const Icon(FluentIcons.calendar_ltr_24_regular),
                  selectedIcon: const Icon(FluentIcons.calendar_ltr_24_filled),
                  label: Text(l10n.navCalendar),
                ),
                NavigationRailDestination(
                  icon: const Icon(FluentIcons.settings_24_regular),
                  selectedIcon: const Icon(FluentIcons.settings_24_filled),
                  label: Text(l10n.navSettings),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: IndexedStack(
                index: nav.selectedIndex,
                children: _destinations,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: nav.selectedIndex, children: _destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.selectedIndex,
        onDestinationSelected: (index) {
          nav.setIndex(index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(FluentIcons.checkbox_checked_24_regular),
            selectedIcon: const Icon(FluentIcons.checkbox_checked_24_filled),
            label: l10n.navTasks,
          ),
          NavigationDestination(
            icon: const Icon(FluentIcons.calendar_ltr_24_regular),
            selectedIcon: const Icon(FluentIcons.calendar_ltr_24_filled),
            label: l10n.navCalendar,
          ),
          NavigationDestination(
            icon: const Icon(FluentIcons.settings_24_regular),
            selectedIcon: const Icon(FluentIcons.settings_24_filled),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}

class TasksView extends StatefulWidget {
  final DateTime Function()? nowProvider;

  const TasksView({super.key, this.nowProvider});

  @override
  State<TasksView> createState() => _TasksViewState();
}

sealed class _TaskListItem {
  const _TaskListItem();
}

class _SectionHeaderItem extends _TaskListItem {
  final TaskSection section;
  final bool isFirstSection;

  const _SectionHeaderItem({
    required this.section,
    required this.isFirstSection,
  });
}

class _TaskRowItem extends _TaskListItem {
  final SaveTask task;
  final TaskSection section;
  final int indexInSection;
  final int sectionCount;

  const _TaskRowItem({
    required this.task,
    required this.section,
    required this.indexInSection,
    required this.sectionCount,
  });
}

class _TasksViewState extends State<TasksView> with WidgetsBindingObserver {
  TaskDateFilter _filter = TaskDateFilter.all;
  final Set<dynamic> _selectedTaskKeys = {};
  Timer? _refreshTimer;
  DateTime? _scheduledRefreshTarget;

  DateTime _currentNow() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _scheduledRefreshTarget = null;
      _refreshTimer?.cancel();
      _refreshTimer = null;
      setState(() {});
    }
  }

  void _syncRefreshTimer(List<SaveTask> allTasks, DateTime now) {
    final nextTarget = computeNextGroupingRefreshTime(allTasks, now: now);
    if (nextTarget == null) {
      _refreshTimer?.cancel();
      _refreshTimer = null;
      _scheduledRefreshTarget = null;
      return;
    }

    if (_scheduledRefreshTarget == nextTarget &&
        _refreshTimer != null &&
        _refreshTimer!.isActive) {
      return;
    }

    _refreshTimer?.cancel();
    _scheduledRefreshTarget = nextTarget;
    final delay = nextTarget.difference(now) + const Duration(milliseconds: 50);
    _refreshTimer = Timer(
      delay.isNegative ? const Duration(milliseconds: 50) : delay,
      () {
        _scheduledRefreshTarget = null;
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  String _sectionTitle(TaskSection section, AppLocalizations l10n) {
    switch (section) {
      case TaskSection.overdue:
        return l10n.sectionOverdue;
      case TaskSection.today:
        return l10n.sectionToday;
      case TaskSection.upcoming:
        return l10n.sectionUpcoming;
      case TaskSection.noDate:
        return l10n.noDateLabel;
      case TaskSection.completed:
        return l10n.sectionCompleted;
    }
  }

  Widget _buildSectionHeader(
    BuildContext context,
    _SectionHeaderItem item,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isOverdue = item.section == TaskSection.overdue;
    final titleColor = isOverdue
        ? colorScheme.error
        : colorScheme.onSurfaceVariant;
    final dividerColor = isOverdue
        ? colorScheme.error.withValues(alpha: 0.35)
        : theme.dividerColor.withValues(alpha: 0.25);

    return Padding(
      padding: EdgeInsets.only(top: item.isFirstSection ? 0 : 16, bottom: 8),
      child: Row(
        children: [
          Text(
            _sectionTitle(item.section, l10n),
            style: theme.textTheme.labelLarge?.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Divider(height: 1, thickness: 1, color: dividerColor),
          ),
        ],
      ),
    );
  }

  bool get _isSelectionMode => _selectedTaskKeys.isNotEmpty;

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

  Future<void> _handleBulkDelete(
    TaskProvider taskProvider,
    List<SaveTask> allTasks,
  ) async {
    final selectedTasks = allTasks
        .where((t) => _selectedTaskKeys.contains(t.key))
        .toList();
    if (selectedTasks.isEmpty) return;

    final confirmed = await confirmBulkMoveToTrash(
      context,
      selectedTasks.length,
    );
    if (confirmed && mounted) {
      final count = selectedTasks.length;
      await taskProvider.deleteTasks(selectedTasks);
      _clearSelection();
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count == 1
                  ? l10n.taskMovedToTrash
                  : l10n.tasksMovedToTrash(count),
            ),
          ),
        );
      }
    }
  }

  Widget _buildTaskDateIndicator(
    BuildContext context,
    SaveTask task,
    AppLocalizations l10n,
    Color activeAccent, {
    bool isOverdue = false,
  }) {
    if (task.hasDate && task.dateTime != null) {
      final localeCode = Localizations.localeOf(context).languageCode;
      final dateText = task.hasTime
          ? DateFormat.yMd(localeCode).add_jm().format(task.dateTime!)
          : DateFormat.yMd(localeCode).format(task.dateTime!);
      final dateColor = isOverdue
          ? Theme.of(context).colorScheme.error
          : activeAccent;

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(FluentIcons.calendar_ltr_16_regular, size: 14, color: dateColor),
          const SizedBox(width: 4),
          Text(
            dateText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: dateColor,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          FluentIcons.calendar_empty_16_regular,
          size: 14,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(width: 4),
        Text(
          l10n.noDateLabel,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final themeProvider = context.watch<ThemeProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final nav = context.read<NavigationProvider>();
    final allTasks = taskProvider.tasks;
    final activeAccent = Theme.of(context).colorScheme.primary;
    final isDesktop =
        !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

    final now = _currentNow();
    _syncRefreshTimer(allTasks, now);

    List<SaveTask> filteredTasks;
    switch (_filter) {
      case TaskDateFilter.scheduled:
        filteredTasks = allTasks
            .where((t) => t.hasDate && t.dateTime != null)
            .toList();
        break;
      case TaskDateFilter.noDate:
        filteredTasks = allTasks
            .where((t) => !t.hasDate || t.dateTime == null)
            .toList();
        break;
      case TaskDateFilter.all:
        filteredTasks = allTasks;
        break;
    }

    final groupedSections = groupTasksByDate(filteredTasks, now: now);
    final visibleTasks = [for (final group in groupedSections) ...group.tasks];
    final listItems = <_TaskListItem>[];
    for (
      var groupIndex = 0;
      groupIndex < groupedSections.length;
      groupIndex++
    ) {
      final group = groupedSections[groupIndex];
      listItems.add(
        _SectionHeaderItem(
          section: group.section,
          isFirstSection: groupIndex == 0,
        ),
      );
      for (var i = 0; i < group.tasks.length; i++) {
        listItems.add(
          _TaskRowItem(
            task: group.tasks[i],
            section: group.section,
            indexInSection: i,
            sectionCount: group.tasks.length,
          ),
        );
      }
    }

    Future<void> handleDeleteTask(SaveTask task) async {
      final confirmed = await confirmMoveToTrash(context);
      if (confirmed && context.mounted) {
        await taskProvider.deleteTask(task);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.taskMovedToTrash)));
        }
      }
    }

    void handleViewInCalendar(SaveTask task) {
      if (task.hasDate && task.dateTime != null) {
        nav.navigateToCalendarDate(
          task.dateTime!,
          taskId: getNotificationId(task),
        );
      }
    }

    return Scaffold(
      appBar: _isSelectionMode
          ? AppBar(
              leading: IconButton(
                tooltip: l10n.cancelButton,
                icon: const Icon(FluentIcons.dismiss_24_regular),
                onPressed: _clearSelection,
              ),
              title: Text(l10n.selectedCount(_selectedTaskKeys.length)),
              actions: [
                IconButton(
                  tooltip:
                      visibleTasks.isNotEmpty &&
                          _selectedTaskKeys.containsAll(
                            visibleTasks.map((t) => t.key),
                          )
                      ? l10n.deselectAll
                      : l10n.selectAll,
                  icon: Icon(
                    visibleTasks.isNotEmpty &&
                            _selectedTaskKeys.containsAll(
                              visibleTasks.map((t) => t.key),
                            )
                        ? FluentIcons.select_all_off_24_regular
                        : FluentIcons.select_all_on_24_regular,
                  ),
                  onPressed: () => _toggleSelectAll(visibleTasks),
                ),
                IconButton(
                  tooltip: l10n.deleteSelectedTasks,
                  icon: const Icon(FluentIcons.delete_24_regular),
                  onPressed: () => _handleBulkDelete(taskProvider, allTasks),
                ),
              ],
            )
          : AppBar(
              title: Text(l10n.yourTasks),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        CupertinoPageRoute(
                          builder: (context) => const TrashScreen(),
                        ),
                      );
                    },
                    icon: const Icon(FluentIcons.delete_20_regular, size: 18),
                    label: Text(l10n.trashTitle, maxLines: 1, softWrap: false),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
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
      body: PopScope(
        canPop: !_isSelectionMode,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            _clearSelection();
          }
        },
        child: Column(
          children: [
            if (notificationInitializationError != null)
              MaterialBanner(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Icon(
                  FluentIcons.warning_24_regular,
                  color: Theme.of(context).colorScheme.error,
                ),
                content: Text(
                  l10n.notificationInitError,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
                actions: [
                  TextButton(
                    onPressed: () async {
                      await initNotifications();
                      setState(() {});
                    },
                    child: const Icon(FluentIcons.arrow_clockwise_20_regular),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 400;
                  final filterSegments = [
                    ButtonSegment<TaskDateFilter>(
                      value: TaskDateFilter.all,
                      label: Text(
                        l10n.filterAllTasks,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      icon: const Icon(FluentIcons.apps_list_detail_20_regular),
                    ),
                    ButtonSegment<TaskDateFilter>(
                      value: TaskDateFilter.scheduled,
                      label: Text(
                        l10n.filterScheduled,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      icon: const Icon(FluentIcons.calendar_ltr_20_regular),
                    ),
                    ButtonSegment<TaskDateFilter>(
                      value: TaskDateFilter.noDate,
                      label: Text(
                        l10n.filterNoDate,
                        maxLines: 1,
                        softWrap: false,
                      ),
                      icon: const Icon(FluentIcons.calendar_empty_20_regular),
                    ),
                  ];

                  if (isNarrow) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SegmentedButton<TaskDateFilter>(
                          segments: filterSegments,
                          selected: {_filter},
                          onSelectionChanged: (newSelection) {
                            setState(() => _filter = newSelection.first);
                          },
                        ),
                      ),
                    );
                  }

                  return SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<TaskDateFilter>(
                      segments: filterSegments,
                      selected: {_filter},
                      onSelectionChanged: (newSelection) {
                        setState(() => _filter = newSelection.first);
                      },
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: visibleTasks.isEmpty
                  ? Center(
                      child: Text(
                        l10n.emptyTaskList,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(
                        left: 16.0,
                        right: 16.0,
                        bottom: 80.0,
                      ),
                      itemCount: listItems.length,
                      itemBuilder: (context, index) {
                        final item = listItems[index];
                        if (item is _SectionHeaderItem) {
                          return _buildSectionHeader(context, item, l10n);
                        }

                        final rowItem = item as _TaskRowItem;
                        final task = rowItem.task;
                        final isScheduled =
                            task.hasDate && task.dateTime != null;
                        final isOverdue =
                            rowItem.section == TaskSection.overdue;
                        final isSelected = _selectedTaskKeys.contains(task.key);
                        final borderRadius = getGroupedBorderRadius(
                          rowItem.indexInSection,
                          rowItem.sectionCount,
                        );

                        final subtitleWidget = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 4),
                            _buildTaskDateIndicator(
                              context,
                              task,
                              l10n,
                              activeAccent,
                              isOverdue: isOverdue,
                            ),
                            if (task.note != null && task.note!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                task.note!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        );

                        final tileColor = isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                                  .withValues(alpha: 0.5)
                            : (task.isDone == true
                                  ? (themeProvider.isDark
                                        ? Colors.white10
                                        : Colors.black12)
                                  : null);

                        if (isDesktop) {
                          return GroupedTile(
                            index: rowItem.indexInSection,
                            totalCount: rowItem.sectionCount,
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: borderRadius,
                              ),
                              tileColor: tileColor,
                              onTap: () {
                                if (_isSelectionMode) {
                                  _toggleTaskSelection(task);
                                } else {
                                  taskProvider.toggleTaskDone(
                                    task,
                                    !(task.isDone ?? false),
                                  );
                                }
                              },
                              onLongPress: () => _toggleTaskSelection(task),
                              leading: _isSelectionMode
                                  ? Checkbox(
                                      value: isSelected,
                                      onChanged: (bool? value) {
                                        _toggleTaskSelection(task);
                                      },
                                    )
                                  : Checkbox(
                                      value: task.isDone ?? false,
                                      onChanged: (bool? value) {
                                        if (value != null) {
                                          taskProvider.toggleTaskDone(
                                            task,
                                            value,
                                          );
                                        }
                                      },
                                    ),
                              title: Text(
                                task.task,
                                style: TextStyle(
                                  decoration: task.isDone == true
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                              subtitle: subtitleWidget,
                              trailing: _isSelectionMode
                                  ? null
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isScheduled)
                                          IconButton(
                                            tooltip: l10n.viewInCalendar,
                                            onPressed: () =>
                                                handleViewInCalendar(task),
                                            icon: const Icon(
                                              FluentIcons
                                                  .calendar_arrow_right_24_regular,
                                            ),
                                          ),
                                        IconButton(
                                          tooltip: l10n.editTask,
                                          onPressed: () async {
                                            final SaveTask? updatedTask =
                                                await Navigator.push<SaveTask?>(
                                                  context,
                                                  CupertinoPageRoute(
                                                    builder: (context) =>
                                                        CreateTaskScreen(
                                                          task: task,
                                                        ),
                                                  ),
                                                );

                                            if (updatedTask != null) {
                                              taskProvider.updateTask(
                                                task,
                                                updatedTask,
                                              );
                                            }
                                          },
                                          icon: const Icon(
                                            FluentIcons.edit_24_regular,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: l10n.deleteAction,
                                          onPressed: () =>
                                              handleDeleteTask(task),
                                          icon: const Icon(
                                            FluentIcons.delete_24_regular,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          );
                        }

                        return GroupedTile(
                          index: rowItem.indexInSection,
                          totalCount: rowItem.sectionCount,
                          child: Slidable(
                            enabled: !_isSelectionMode,
                            endActionPane: ActionPane(
                              motion: const StretchMotion(),
                              children: [
                                if (isScheduled)
                                  CustomSlidableAction(
                                    onPressed: (context) =>
                                        handleViewInCalendar(task),
                                    backgroundColor: Colors.indigo,
                                    foregroundColor: Colors.white,
                                    child: Semantics(
                                      label: l10n.viewInCalendar,
                                      button: true,
                                      child: const Icon(
                                        FluentIcons
                                            .calendar_arrow_right_24_regular,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                CustomSlidableAction(
                                  onPressed: (context) async {
                                    final SaveTask? updatedTask =
                                        await Navigator.push<SaveTask?>(
                                          context,
                                          CupertinoPageRoute(
                                            builder: (context) =>
                                                CreateTaskScreen(task: task),
                                          ),
                                        );

                                    if (updatedTask != null) {
                                      taskProvider.updateTask(
                                        task,
                                        updatedTask,
                                      );
                                    }
                                  },
                                  backgroundColor: Colors.amber,
                                  foregroundColor: Colors.white,
                                  child: Semantics(
                                    label: l10n.editTask,
                                    button: true,
                                    child: const Icon(
                                      FluentIcons.edit_24_regular,
                                      size: 24,
                                    ),
                                  ),
                                ),
                                CustomSlidableAction(
                                  onPressed: (context) =>
                                      handleDeleteTask(task),
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  child: Semantics(
                                    label: l10n.deleteAction,
                                    button: true,
                                    child: const Icon(
                                      FluentIcons.delete_24_regular,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: borderRadius,
                              ),
                              tileColor: tileColor,
                              onTap: () {
                                if (_isSelectionMode) {
                                  _toggleTaskSelection(task);
                                } else {
                                  taskProvider.toggleTaskDone(
                                    task,
                                    !(task.isDone ?? false),
                                  );
                                }
                              },
                              onLongPress: () => _toggleTaskSelection(task),
                              leading: _isSelectionMode
                                  ? Checkbox(
                                      value: isSelected,
                                      onChanged: (bool? value) {
                                        _toggleTaskSelection(task);
                                      },
                                    )
                                  : Checkbox(
                                      value: task.isDone ?? false,
                                      onChanged: (bool? value) {
                                        if (value != null) {
                                          taskProvider.toggleTaskDone(
                                            task,
                                            value,
                                          );
                                        }
                                      },
                                    ),
                              title: Text(
                                task.task,
                                style: TextStyle(
                                  decoration: task.isDone == true
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                              subtitle: subtitleWidget,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              tooltip: l10n.newTask,
              heroTag: 'addTaskFab',
              onPressed: () async {
                final SaveTask? task = await Navigator.push<SaveTask?>(
                  context,
                  CupertinoPageRoute(
                    builder: (context) => const CreateTaskScreen(),
                  ),
                );

                if (task != null) {
                  taskProvider.addTask(task);
                }
              },
              icon: const Icon(FluentIcons.add_24_filled),
              label: Text(l10n.newTask),
            ),
    );
  }
}
