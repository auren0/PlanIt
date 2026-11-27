import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tasks_scheduler/hive_models/save_task.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/services/notification_service.dart';

class CreateTaskScreen extends StatefulWidget {
  final SaveTask? task;
  const CreateTaskScreen({super.key, this.task});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  late final TextEditingController _taskController;
  late final TextEditingController _noteController;
  late final TextEditingController _dateController;
  late final TextEditingController _timeController;
  late final TextEditingController _customReminderDateController;
  late final TextEditingController _customReminderTimeController;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _reminderType = 'none';
  DateTime? _customReminderDate;
  TimeOfDay? _customReminderTime;
  bool _initializedFromTask = false;

  @override
  void initState() {
    super.initState();
    _taskController = TextEditingController(text: widget.task?.task ?? '');
    _noteController = TextEditingController(text: widget.task?.note ?? '');
    _dateController = TextEditingController();
    _timeController = TextEditingController();
    _customReminderDateController = TextEditingController();
    _customReminderTimeController = TextEditingController();

    if (widget.task != null) {
      if (widget.task!.hasDate && widget.task!.dateTime != null) {
        _selectedDate = widget.task!.dateTime;
      }
      if (widget.task!.hasTime && widget.task!.dateTime != null) {
        _selectedTime = TimeOfDay.fromDateTime(widget.task!.dateTime!);
      }
      _reminderType = widget.task!.reminderType;
      if (widget.task!.reminderDateTime != null) {
        _customReminderDate = widget.task!.reminderDateTime;
        _customReminderTime = TimeOfDay.fromDateTime(
          widget.task!.reminderDateTime!,
        );
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromTask) {
      final localeCode = Localizations.localeOf(context).languageCode;
      if (_selectedDate != null) {
        _dateController.text = DateFormat.yMd(
          localeCode,
        ).format(_selectedDate!);
      }
      if (_selectedTime != null) {
        _timeController.text = MaterialLocalizations.of(
          context,
        ).formatTimeOfDay(_selectedTime!, alwaysUse24HourFormat: true);
      }
      if (_customReminderDate != null) {
        _customReminderDateController.text = DateFormat.yMd(
          localeCode,
        ).format(_customReminderDate!);
      }
      if (_customReminderTime != null) {
        _customReminderTimeController.text = MaterialLocalizations.of(
          context,
        ).formatTimeOfDay(_customReminderTime!, alwaysUse24HourFormat: true);
      }
      _initializedFromTask = true;
    }
  }

  @override
  void dispose() {
    _taskController.dispose();
    _noteController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _customReminderDateController.dispose();
    _customReminderTimeController.dispose();
    super.dispose();
  }

  String _getReminderLabel(AppLocalizations l10n, String type) {
    switch (type) {
      case 'none':
        return l10n.reminderNone;
      case 'at_time':
        return l10n.reminderAtTime;
      case '5m':
        return l10n.reminder5m;
      case '15m':
        return l10n.reminder15m;
      case '30m':
        return l10n.reminder30m;
      case '1h':
        return l10n.reminder1h;
      case '1d':
        return l10n.reminder1d;
      case '2d':
        return l10n.reminder2d;
      case '7d':
        return l10n.reminder7d;
      case 'custom':
        return l10n.reminderCustom;
      default:
        return l10n.reminderNone;
    }
  }

  Future<void> _showDatePicker() async {
    final currentLocale = Localizations.localeOf(context);
    try {
      final DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: _selectedDate ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
        locale: currentLocale,
      );

      if (pickedDate != null && mounted) {
        setState(() {
          _selectedDate = pickedDate;
          _dateController.text = DateFormat.yMd(
            currentLocale.languageCode,
          ).format(pickedDate);
        });
      }
    } catch (e) {
      debugPrint("Error showing datePicker: $e");
    }
  }

  Future<void> _showTimePicker(BuildContext context) async {
    final materialLoc = MaterialLocalizations.of(context);
    try {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedTime ?? TimeOfDay.now(),
        initialEntryMode: TimePickerEntryMode.dial,
      );

      if (!mounted) return;

      if (pickedTime != null) {
        final formattedTime = materialLoc.formatTimeOfDay(
          pickedTime,
          alwaysUse24HourFormat: true,
        );
        setState(() {
          _selectedTime = pickedTime;
          _timeController.text = formattedTime;
        });
      } else {
        setState(() {
          _selectedTime = null;
          _timeController.clear();
        });
      }
    } catch (e) {
      debugPrint('Error showing timePicker: $e');
    }
  }

  Future<void> _showCustomReminderDatePicker() async {
    final currentLocale = Localizations.localeOf(context);
    try {
      final DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: _customReminderDate ?? _selectedDate ?? DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime(2030),
        locale: currentLocale,
      );

      if (pickedDate != null && mounted) {
        setState(() {
          _customReminderDate = pickedDate;
          _customReminderDateController.text = DateFormat.yMd(
            currentLocale.languageCode,
          ).format(pickedDate);
        });
      }
    } catch (e) {
      debugPrint("Error showing custom reminder datePicker: $e");
    }
  }

  Future<void> _showCustomReminderTimePicker(BuildContext context) async {
    final materialLoc = MaterialLocalizations.of(context);
    try {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: _customReminderTime ?? _selectedTime ?? TimeOfDay.now(),
        initialEntryMode: TimePickerEntryMode.dial,
      );

      if (!mounted) return;

      if (pickedTime != null) {
        final formattedTime = materialLoc.formatTimeOfDay(
          pickedTime,
          alwaysUse24HourFormat: true,
        );
        setState(() {
          _customReminderTime = pickedTime;
          _customReminderTimeController.text = formattedTime;
        });
      }
    } catch (e) {
      debugPrint('Error showing custom reminder timePicker: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeCode = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();

    final combinedDateTime = DateTime(
      _selectedDate?.year ?? now.year,
      _selectedDate?.month ?? now.month,
      _selectedDate?.day ?? now.day,
      _selectedTime?.hour ?? 9,
      _selectedTime?.minute ?? 0,
    );

    DateTime? calculatedReminder;
    if (_reminderType == 'custom') {
      if (_customReminderDate != null) {
        final t = _customReminderTime ?? const TimeOfDay(hour: 9, minute: 0);
        calculatedReminder = DateTime(
          _customReminderDate!.year,
          _customReminderDate!.month,
          _customReminderDate!.day,
          t.hour,
          t.minute,
        );
      }
    } else if (_reminderType != 'none') {
      calculatedReminder = calculateReminderDateTime(
        taskDate: _selectedDate != null ? combinedDateTime : null,
        hasDate: _selectedDate != null,
        hasTime: _selectedTime != null,
        reminderType: _reminderType,
      );
    }

    final isReminderInPast =
        calculatedReminder != null && !calculatedReminder.isAfter(now);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? l10n.createTask : l10n.editTask),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          TextField(
            controller: _taskController,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: l10n.taskFieldHint,
              labelText: l10n.taskFieldLabel,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: l10n.noteFieldHint,
              labelText: l10n.noteFieldLabel,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  readOnly: true,
                  controller: _dateController,
                  onTap: _showDatePicker,
                  decoration: InputDecoration(
                    labelText: l10n.dateLabel,
                    hintText: l10n.dateHint,
                    border: const OutlineInputBorder(),
                    suffixIcon: _selectedDate != null
                        ? IconButton(
                            icon: const Icon(FluentIcons.dismiss_20_regular),
                            tooltip: l10n.clearDate,
                            onPressed: () {
                              setState(() {
                                _selectedDate = null;
                                _selectedTime = null;
                                _dateController.clear();
                                _timeController.clear();
                              });
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: _showDatePicker,
                icon: const Icon(FluentIcons.calendar_ltr_24_regular),
                tooltip: l10n.dateHint,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  readOnly: true,
                  controller: _timeController,
                  onTap: () => _showTimePicker(context),
                  decoration: InputDecoration(
                    labelText: l10n.timeLabel,
                    hintText: l10n.timeHint,
                    border: const OutlineInputBorder(),
                    suffixIcon: _selectedTime != null
                        ? IconButton(
                            icon: const Icon(FluentIcons.dismiss_20_regular),
                            tooltip: l10n.clearTime,
                            onPressed: () {
                              setState(() {
                                _selectedTime = null;
                                _timeController.clear();
                              });
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => _showTimePicker(context),
                icon: const Icon(FluentIcons.clock_24_regular),
                tooltip: l10n.timeHint,
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Reminder selector
          DropdownButtonFormField<String>(
            initialValue: _reminderType,
            decoration: InputDecoration(
              labelText: l10n.reminderLabel,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(FluentIcons.alert_24_regular),
            ),
            items:
                const [
                  'none',
                  'at_time',
                  '5m',
                  '15m',
                  '30m',
                  '1h',
                  '1d',
                  '2d',
                  '7d',
                  'custom',
                ].map((type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(_getReminderLabel(l10n, type)),
                  );
                }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _reminderType = val;
                  if (val == 'custom') {
                    _customReminderDate ??= _selectedDate ?? DateTime.now();
                    _customReminderTime ??= _selectedTime ?? TimeOfDay.now();
                    _customReminderDateController.text = DateFormat.yMd(
                      localeCode,
                    ).format(_customReminderDate!);
                    _customReminderTimeController.text =
                        MaterialLocalizations.of(context).formatTimeOfDay(
                          _customReminderTime!,
                          alwaysUse24HourFormat: true,
                        );
                  }
                });
              }
            },
          ),
          if (_reminderType == 'custom') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    readOnly: true,
                    controller: _customReminderDateController,
                    onTap: _showCustomReminderDatePicker,
                    decoration: InputDecoration(
                      labelText: l10n.reminderCustomDateHint,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(
                        FluentIcons.calendar_clock_24_regular,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: _showCustomReminderDatePicker,
                  icon: const Icon(FluentIcons.calendar_ltr_24_regular),
                  tooltip: l10n.reminderCustomDateHint,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    readOnly: true,
                    controller: _customReminderTimeController,
                    onTap: () => _showCustomReminderTimePicker(context),
                    decoration: InputDecoration(
                      labelText: l10n.reminderCustomTimeHint,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(FluentIcons.clock_24_regular),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: () => _showCustomReminderTimePicker(context),
                  icon: const Icon(FluentIcons.clock_24_regular),
                  tooltip: l10n.reminderCustomTimeHint,
                ),
              ],
            ),
          ],
          if (_reminderType != 'none') ...[
            const SizedBox(height: 10),
            if (calculatedReminder != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isReminderInPast
                      ? Theme.of(
                          context,
                        ).colorScheme.errorContainer.withValues(alpha: 0.25)
                      : Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isReminderInPast
                        ? Theme.of(
                            context,
                          ).colorScheme.error.withValues(alpha: 0.3)
                        : Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isReminderInPast
                          ? FluentIcons.warning_20_regular
                          : FluentIcons.alert_badge_20_regular,
                      size: 18,
                      color: isReminderInPast
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.reminderScheduledFor} ${DateFormat.yMd(localeCode).add_jm().format(calculatedReminder)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isReminderInPast
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 30),
          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              final text = _taskController.text.trim();
              final note = _noteController.text.trim();

              if (text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.taskFieldEmptyError)),
                );
                return;
              }

              DateTime? finalReminderTime;
              if (_reminderType == 'custom') {
                if (_customReminderDate != null) {
                  final t =
                      _customReminderTime ??
                      const TimeOfDay(hour: 9, minute: 0);
                  finalReminderTime = DateTime(
                    _customReminderDate!.year,
                    _customReminderDate!.month,
                    _customReminderDate!.day,
                    t.hour,
                    t.minute,
                  );
                }
              } else if (_reminderType != 'none') {
                finalReminderTime = calculateReminderDateTime(
                  taskDate: _selectedDate != null ? combinedDateTime : null,
                  hasDate: _selectedDate != null,
                  hasTime: _selectedTime != null,
                  reminderType: _reminderType,
                );
              }

              final task = SaveTask(
                task: text,
                dateTime: combinedDateTime,
                note: note.isEmpty ? null : note,
                isDone: widget.task?.isDone ?? false,
                hasDate: _selectedDate != null,
                hasTime: _selectedTime != null,
                origin: widget.task?.origin ?? 'tasks',
                reminderType: _reminderType,
                reminderDateTime: finalReminderTime,
              );

              Navigator.pop(context, task);
            },
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
  }
}
