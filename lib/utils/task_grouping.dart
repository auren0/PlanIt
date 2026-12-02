import 'package:tasks_scheduler/hive_models/save_task.dart';

enum TaskSection { overdue, today, upcoming, noDate, completed }

class TaskGroup {
  final TaskSection section;
  final List<SaveTask> tasks;

  const TaskGroup({required this.section, required this.tasks});
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

TaskSection classifyTask(SaveTask task, {DateTime? now}) {
  if (task.isDone == true) {
    return TaskSection.completed;
  }

  if (!task.hasDate || task.dateTime == null) {
    return TaskSection.noDate;
  }

  final current = now ?? DateTime.now();
  final today = _dateOnly(current);
  final scheduled = task.dateTime!;
  final scheduledDay = _dateOnly(scheduled);

  if (task.hasTime) {
    if (scheduled.isBefore(current)) {
      return TaskSection.overdue;
    }
    if (scheduledDay == today) {
      return TaskSection.today;
    }
    return TaskSection.upcoming;
  }

  // Date-only tasks become overdue only after their local calendar day ends.
  if (scheduledDay.isBefore(today)) {
    return TaskSection.overdue;
  }
  if (scheduledDay == today) {
    return TaskSection.today;
  }
  return TaskSection.upcoming;
}

bool isTaskOverdue(SaveTask task, {DateTime? now}) {
  return classifyTask(task, now: now) == TaskSection.overdue;
}

int _compareDatedTasks(
  SaveTask a,
  SaveTask b,
  Map<SaveTask, int> originalIndex,
) {
  final aHasDate = a.hasDate && a.dateTime != null;
  final bHasDate = b.hasDate && b.dateTime != null;

  if (aHasDate && !bHasDate) return -1;
  if (!aHasDate && bHasDate) return 1;
  if (!aHasDate && !bHasDate) {
    return (originalIndex[a] ?? 0).compareTo(originalIndex[b] ?? 0);
  }

  final aDt = a.dateTime!;
  final bDt = b.dateTime!;
  final dayCmp = _dateOnly(aDt).compareTo(_dateOnly(bDt));
  if (dayCmp != 0) return dayCmp;

  // On the same calendar day, place date-only tasks before timed tasks.
  if (!a.hasTime && b.hasTime) return -1;
  if (a.hasTime && !b.hasTime) return 1;

  if (a.hasTime && b.hasTime) {
    final timeCmp = aDt.compareTo(bDt);
    if (timeCmp != 0) return timeCmp;
  }

  return (originalIndex[a] ?? 0).compareTo(originalIndex[b] ?? 0);
}

List<TaskGroup> groupTasksByDate(List<SaveTask> tasks, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final buckets = <TaskSection, List<SaveTask>>{
    for (final section in TaskSection.values) section: <SaveTask>[],
  };
  final originalIndex = <SaveTask, int>{};

  for (var i = 0; i < tasks.length; i++) {
    final task = tasks[i];
    originalIndex[task] = i;
    buckets[classifyTask(task, now: current)]!.add(task);
  }

  for (final section in const [
    TaskSection.overdue,
    TaskSection.today,
    TaskSection.upcoming,
    TaskSection.completed,
  ]) {
    buckets[section]!.sort((a, b) => _compareDatedTasks(a, b, originalIndex));
  }

  // TaskSection.noDate preserves existing ordering from input list.
  return [
    for (final section in TaskSection.values)
      if (buckets[section]!.isNotEmpty)
        TaskGroup(section: section, tasks: buckets[section]!),
  ];
}

/// Computes the next local timestamp when task date-based grouping can change:
/// either the earliest upcoming timed deadline today or the next local midnight.
/// Returns null if no incomplete dated tasks exist.
DateTime? computeNextGroupingRefreshTime(
  Iterable<SaveTask> tasks, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final nextMidnight = DateTime(current.year, current.month, current.day + 1);
  DateTime? earliest;
  var hasIncompleteDatedTask = false;

  for (final task in tasks) {
    if (task.isDone == true) continue;
    if (!task.hasDate || task.dateTime == null) continue;

    hasIncompleteDatedTask = true;
    final scheduled = task.dateTime!;
    if (task.hasTime &&
        !scheduled.isBefore(current) &&
        scheduled.isBefore(nextMidnight)) {
      if (earliest == null || scheduled.isBefore(earliest)) {
        earliest = scheduled;
      }
    }
  }

  if (!hasIncompleteDatedTask) {
    return null;
  }

  return earliest ?? nextMidnight;
}
