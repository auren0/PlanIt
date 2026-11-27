import 'dart:io';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/calendar_color_provider.dart';
import 'package:tasks_scheduler/providers/navigation_provider.dart';
import 'package:tasks_scheduler/providers/task_provider.dart';
import 'package:tasks_scheduler/providers/theme_provider.dart';
import 'package:tasks_scheduler/services/notification_service.dart';
import 'package:tasks_scheduler/widgets/deletion_dialogs.dart';
import 'package:tasks_scheduler/widgets/grouped_tile.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime today = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  DateTime? _lastTargetDate;
  int? _highlightTaskId;
  final Set<dynamic> _selectedTaskKeys = {};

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nav = context.watch<NavigationProvider>();
    if (nav.targetCalendarDate != null &&
        (nav.targetCalendarDate != _lastTargetDate ||
            nav.targetHighlightTaskId != _highlightTaskId)) {
      _lastTargetDate = nav.targetCalendarDate;
      today = nav.targetCalendarDate!;
      _focusedDay = nav.targetCalendarDate!;
      _highlightTaskId = nav.targetHighlightTaskId;

      if (_highlightTaskId != null) {
        Future.delayed(const Duration(milliseconds: 2500), () {
          if (mounted) {
            setState(() {
              _highlightTaskId = null;
            });
            context.read<NavigationProvider>().clearCalendarTarget();
          }
        });
      }
    }
  }

  void _onDaySelected(DateTime day, DateTime focusedDay) {
    setState(() {
      today = day;
      _focusedDay = focusedDay;
      _selectedTaskKeys.clear();
    });
  }

  Widget _buildCalendarDay(
    BuildContext context,
    DateTime day,
    TaskProvider taskProvider,
    CalendarColorProvider colorProvider,
    Color activeAccent, {
    required bool isSelected,
    required bool isToday,
    required bool isOutside,
  }) {
    final hasIncompleteTasks = taskProvider
        .getTasksForToday(day)
        .any((t) => t.isDone != true);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    BoxDecoration? decoration;
    TextStyle textStyle;

    if (isSelected) {
      final selectedColor = colorProvider.getSelectedDayColor(activeAccent);
      final isColorDark =
          ThemeData.estimateBrightnessForColor(selectedColor) ==
          Brightness.dark;
      decoration = BoxDecoration(
        color: selectedColor,
        borderRadius: BorderRadius.circular(8),
        border: isToday
            ? Border.all(
                color: isColorDark ? Colors.white : Colors.black,
                width: 1.5,
              )
            : null,
      );
      textStyle = TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: isColorDark ? Colors.white : Colors.black,
      );
    } else if (isToday) {
      final todayColor = colorProvider.getTodayColor(activeAccent);
      decoration = BoxDecoration(
        color: todayColor.withValues(alpha: isDark ? 0.35 : 0.22),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: todayColor, width: 1.5),
      );
      textStyle = TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      );
    } else if (hasIncompleteTasks) {
      decoration = BoxDecoration(
        color: activeAccent.withValues(
          alpha: isOutside ? (isDark ? 0.12 : 0.08) : (isDark ? 0.28 : 0.18),
        ),
        borderRadius: BorderRadius.circular(8),
      );
      textStyle = TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: isOutside
            ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)
            : Theme.of(context).colorScheme.onSurface,
      );
    } else {
      decoration = null;
      textStyle = TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: isOutside
            ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38)
            : Theme.of(context).colorScheme.onSurface,
      );
    }

    return Center(
      child: Container(
        width: 36,
        height: 36,
        decoration: decoration,
        alignment: Alignment.center,
        child: Text('${day.day}', style: textStyle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final taskProvider = context.watch<TaskProvider>();
    final todayTasks = taskProvider.getTasksForToday(today);
    final colorProvider = context.watch<CalendarColorProvider>();
    final localeStr = Localizations.localeOf(context).toString();
    final localeCode = Localizations.localeOf(context).languageCode;
    final isDesktop =
        !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
    final themeProvider = context.watch<ThemeProvider>();
    final activeAccent = Theme.of(context).colorScheme.primary;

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
                      _selectedTaskKeys.containsAll(
                        todayTasks.map((t) => t.key),
                      )
                      ? l10n.deselectAll
                      : l10n.selectAll,
                  icon: Icon(
                    _selectedTaskKeys.containsAll(todayTasks.map((t) => t.key))
                        ? FluentIcons.select_all_off_24_regular
                        : FluentIcons.select_all_on_24_regular,
                  ),
                  onPressed: () => _toggleSelectAll(todayTasks),
                ),
                IconButton(
                  tooltip: l10n.deleteSelectedTasks,
                  icon: const Icon(FluentIcons.delete_24_regular),
                  onPressed: () => _handleBulkDelete(taskProvider, todayTasks),
                ),
              ],
            )
          : AppBar(
              title: Text(l10n.calendarTitle),
              actions: [
                IconButton(
                  tooltip: l10n.pickTodayColor,
                  onPressed: () {
                    Color newTodayColor = colorProvider.getTodayColor(
                      activeAccent,
                    );

                    showDialog(
                      context: context,
                      barrierDismissible: true,
                      builder: (context) => AlertDialog(
                        title: Row(
                          children: [
                            const Icon(FluentIcons.color_24_regular),
                            const SizedBox(width: 10),
                            Expanded(child: Text(l10n.pickTodayColor)),
                          ],
                        ),
                        content: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 400,
                            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                          ),
                          child: SingleChildScrollView(
                            child: ColorPicker(
                              pickerColor: newTodayColor,
                              onColorChanged: (Color color) {
                                newTodayColor = color;
                              },
                              enableAlpha: false,
                              labelTypes: const [],
                              pickerAreaHeightPercent: 0.6,
                            ),
                          ),
                        ),
                        actionsOverflowButtonSpacing: 8,
                        actions: [
                          TextButton.icon(
                            onPressed: () async {
                              await colorProvider.resetTodayColor();
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                            icon: const Icon(
                              FluentIcons.arrow_reset_24_regular,
                            ),
                            label: Text(l10n.resetToDefault),
                          ),
                          TextButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(FluentIcons.dismiss_24_regular),
                            label: Text(l10n.cancelButton),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              colorProvider.setTodayColor(newTodayColor);
                              Navigator.pop(context);
                            },
                            icon: const Icon(FluentIcons.checkmark_24_regular),
                            label: Text(l10n.selectButton),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(FluentIcons.calendar_today_24_regular),
                ),
                IconButton(
                  tooltip: l10n.pickSelectedDayColor,
                  onPressed: () {
                    Color newSelectedColor = colorProvider.getSelectedDayColor(
                      activeAccent,
                    );

                    showDialog(
                      context: context,
                      barrierDismissible: true,
                      builder: (context) => AlertDialog(
                        title: Row(
                          children: [
                            const Icon(FluentIcons.color_24_regular),
                            const SizedBox(width: 10),
                            Expanded(child: Text(l10n.pickSelectedDayColor)),
                          ],
                        ),
                        content: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 400,
                            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                          ),
                          child: SingleChildScrollView(
                            child: ColorPicker(
                              pickerColor: newSelectedColor,
                              onColorChanged: (Color color) {
                                newSelectedColor = color;
                              },
                              enableAlpha: false,
                              labelTypes: const [],
                              pickerAreaHeightPercent: 0.6,
                            ),
                          ),
                        ),
                        actionsOverflowButtonSpacing: 8,
                        actions: [
                          TextButton.icon(
                            onPressed: () async {
                              await colorProvider.resetSelectedDayColor();
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                            icon: const Icon(
                              FluentIcons.arrow_reset_24_regular,
                            ),
                            label: Text(l10n.resetToDefault),
                          ),
                          TextButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(FluentIcons.dismiss_24_regular),
                            label: Text(l10n.cancelButton),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              colorProvider.setSelectedDayColor(
                                newSelectedColor,
                              );
                              Navigator.pop(context);
                            },
                            icon: const Icon(FluentIcons.checkmark_24_regular),
                            label: Text(l10n.selectButton),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(FluentIcons.color_24_regular),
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
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TableCalendar<SaveTask>(
                calendarBuilders: CalendarBuilders<SaveTask>(
                  markerBuilder: (context, day, events) =>
                      const SizedBox.shrink(),
                  defaultBuilder: (context, day, focusedDay) {
                    return _buildCalendarDay(
                      context,
                      day,
                      taskProvider,
                      colorProvider,
                      activeAccent,
                      isSelected: false,
                      isToday: false,
                      isOutside: false,
                    );
                  },
                  todayBuilder: (context, day, focusedDay) {
                    final isSelected = isSameDay(day, today);
                    return _buildCalendarDay(
                      context,
                      day,
                      taskProvider,
                      colorProvider,
                      activeAccent,
                      isSelected: isSelected,
                      isToday: true,
                      isOutside: false,
                    );
                  },
                  selectedBuilder: (context, day, focusedDay) {
                    final isToday = isSameDay(day, DateTime.now());
                    return _buildCalendarDay(
                      context,
                      day,
                      taskProvider,
                      colorProvider,
                      activeAccent,
                      isSelected: true,
                      isToday: isToday,
                      isOutside: false,
                    );
                  },
                  outsideBuilder: (context, day, focusedDay) {
                    return _buildCalendarDay(
                      context,
                      day,
                      taskProvider,
                      colorProvider,
                      activeAccent,
                      isSelected: false,
                      isToday: false,
                      isOutside: true,
                    );
                  },
                ),
                eventLoader: (day) {
                  return taskProvider.getTasksForToday(day);
                },
                locale: localeStr,
                rowHeight: 43,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                availableGestures: AvailableGestures.all,
                selectedDayPredicate: (day) => isSameDay(day, today),
                focusedDay: _focusedDay,
                firstDay: DateTime.utc(2000, 1, 1),
                lastDay: DateTime.utc(2050, 12, 31),
                pageAnimationDuration: const Duration(milliseconds: 400),
                onDaySelected: _onDaySelected,
                onPageChanged: (focusedDay) {
                  setState(() {
                    _focusedDay = focusedDay;
                  });
                },
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  DateFormat.yMMMMd(localeCode).format(today),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: todayTasks.isEmpty
                    ? Center(
                        child: Text(
                          l10n.noTasksForDay,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      )
                    : ListView.builder(
                        itemCount: todayTasks.length,
                        itemBuilder: (context, index) {
                          final task = todayTasks[index];
                          final taskId = getNotificationId(task);
                          final isHighlighted = _highlightTaskId == taskId;
                          final borderRadius = getGroupedBorderRadius(
                            index,
                            todayTasks.length,
                          );

                          final timeFormatted = task.dateTime != null
                              ? DateFormat.jm(localeCode).format(task.dateTime!)
                              : '';

                          final subtitleWidget =
                              (timeFormatted.isNotEmpty ||
                                  (task.note != null && task.note!.isNotEmpty))
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (timeFormatted.isNotEmpty)
                                      Text(timeFormatted),
                                    if (task.note != null &&
                                        task.note!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        task.note!,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ],
                                )
                              : null;

                          final isSelected = _selectedTaskKeys.contains(
                            task.key,
                          );
                          final tileColor = isSelected
                              ? Theme.of(context).colorScheme.primaryContainer
                                    .withValues(alpha: 0.5)
                              : (isHighlighted
                                    ? Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                          .withValues(alpha: 0.6)
                                    : (task.isDone == true
                                          ? (themeProvider.isDark
                                                ? Colors.white10
                                                : Colors.black12)
                                          : null));

                          if (isDesktop) {
                            return GroupedTile(
                              index: index,
                              totalCount: todayTasks.length,
                              color: tileColor,
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: borderRadius,
                                ),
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
                                    : IconButton(
                                        tooltip: l10n.deleteAction,
                                        onPressed: () => handleDeleteTask(task),
                                        icon: const Icon(
                                          FluentIcons.delete_24_regular,
                                        ),
                                      ),
                              ),
                            );
                          }

                          return GroupedTile(
                            index: index,
                            totalCount: todayTasks.length,
                            color: tileColor,
                            child: Slidable(
                              enabled: !_isSelectionMode,
                              endActionPane: ActionPane(
                                motion: const StretchMotion(),
                                children: [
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
      ),
    );
  }
}
