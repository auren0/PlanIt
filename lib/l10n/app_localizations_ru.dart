// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'PlanIt';

  @override
  String get navTasks => 'Задачи';

  @override
  String get navCalendar => 'Календарь';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navTrash => 'Корзина';

  @override
  String get yourTasks => 'Ваши задачи';

  @override
  String get emptyTaskList => 'Ваш список пуст';

  @override
  String get addTask => 'Добавить задачу';

  @override
  String get editTask => 'Редактировать задачу';

  @override
  String get createTask => 'Создать задачу';

  @override
  String get taskFieldLabel => 'Задача';

  @override
  String get taskFieldHint => 'Введите задачу';

  @override
  String get taskFieldEmptyError => 'Введите свою задачу!';

  @override
  String get noteFieldLabel => 'Пометка';

  @override
  String get noteFieldHint => 'Введите пометку к задаче если нужно';

  @override
  String get dateLabel => 'Дата';

  @override
  String get dateHint => 'Выберите дату';

  @override
  String get timeLabel => 'Время';

  @override
  String get timeHint => 'Выберите время';

  @override
  String get noDateLabel => 'Без даты';

  @override
  String get filterAllTasks => 'Все задачи';

  @override
  String get filterScheduled => 'С датой';

  @override
  String get filterNoDate => 'Без даты';

  @override
  String get viewInCalendar => 'Посмотреть в календаре';

  @override
  String get clearDate => 'Очистить дату';

  @override
  String get clearTime => 'Очистить время';

  @override
  String get saveButton => 'Сохранить';

  @override
  String get cancelButton => 'Отмена';

  @override
  String get selectButton => 'Выбрать';

  @override
  String get deleteAction => 'Удалить';

  @override
  String get restoreAction => 'Восстановить';

  @override
  String get taskRestored => 'Задача восстановлена';

  @override
  String get taskDeletedForever => 'Задача удалена навсегда';

  @override
  String get taskMovedToTrash => 'Задача перенесена в корзину';

  @override
  String get trashTitle => 'Корзина';

  @override
  String get trashEmpty => 'Корзина пуста';

  @override
  String get trashRestoreExplanation =>
      'Удаленные задачи попадают сюда, где их можно восстановить или удалить навсегда.';

  @override
  String get calendarTitle => 'Календарь';

  @override
  String get pickTodayColor => 'Выберите цвет для сегодняшнего дня';

  @override
  String get pickSelectedDayColor => 'Выберите цвет для выбранного дня';

  @override
  String get noTasksForDay => 'Нет задач на этот день';

  @override
  String get testNotificationTitle => 'Тестовое уведомление';

  @override
  String get testNotificationBody => 'Если ты видишь это, всё работает';

  @override
  String get testNotificationMenu => 'Тест уведомления';

  @override
  String get testNotificationChannel => 'Тестовые уведомления';

  @override
  String get testNotificationDescription => 'Для проверки работы уведомлений';

  @override
  String get taskReminderNotificationTitle => 'Напоминание о задаче';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get generalSection => 'Основные';

  @override
  String get appearanceSection => 'Оформление';

  @override
  String get themeTitle => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeOled => 'OLED';

  @override
  String get accentColorTitle => 'Цветовой акцент';

  @override
  String get accentSystem => 'Системный';

  @override
  String get accentRed => 'Красный';

  @override
  String get accentOrange => 'Оранжевый';

  @override
  String get accentYellow => 'Жёлтый';

  @override
  String get accentGreen => 'Зелёный';

  @override
  String get accentBlue => 'Синий';

  @override
  String get accentPurple => 'Фиолетовый';

  @override
  String get confirmationsSection => 'Подтверждения';

  @override
  String get confirmMoveToTrashTitle => 'Подтверждать перемещение в корзину';

  @override
  String get confirmMoveToTrashSubtitle =>
      'Показывать диалог перед перемещением задачи в корзину';

  @override
  String get confirmDeleteForeverTitle => 'Подтверждать удаление навсегда';

  @override
  String get confirmDeleteForeverSubtitle =>
      'Показывать диалог перед окончательным удалением задачи';

  @override
  String get moveToTrashDialogTitle => 'Переместить в корзину?';

  @override
  String get moveToTrashDialogMessage =>
      'Эта задача будет перемещена в корзину. Вы сможете восстановить её позже.';

  @override
  String get moveToTrashAction => 'В корзину';

  @override
  String get deleteForeverDialogTitle => 'Удалить задачу навсегда?';

  @override
  String get deleteForeverDialogMessage =>
      'Это действие нельзя отменить. Задача будет удалена навсегда.';

  @override
  String get deleteForeverAction => 'Удалить навсегда';

  @override
  String get languageTitle => 'Язык';

  @override
  String get resetToDefault => 'По умолчанию';

  @override
  String get newTask => 'Новая задача';

  @override
  String get reminderLabel => 'Напоминание';

  @override
  String get reminderNone => 'Без напоминания';

  @override
  String get reminderAtTime => 'В назначенное время';

  @override
  String get reminder5m => 'За 5 минут';

  @override
  String get reminder15m => 'За 15 минут';

  @override
  String get reminder30m => 'За 30 минут';

  @override
  String get reminder1h => 'За 1 час';

  @override
  String get reminder1d => 'За 1 день';

  @override
  String get reminder2d => 'За 2 дня';

  @override
  String get reminder7d => 'За 7 дней';

  @override
  String get reminderCustom => 'Другое время';

  @override
  String get reminderCustomDateHint => 'Дата напоминания';

  @override
  String get reminderCustomTimeHint => 'Время напоминания';

  @override
  String get reminderScheduledFor => 'Напоминание установлено на';

  @override
  String get notificationInitError =>
      'Не удалось инициализировать службу уведомлений. Напоминания могут не отображаться.';

  @override
  String get dataBackupSection => 'Данные и резервные копии';

  @override
  String get exportDataTitle => 'Экспорт данных';

  @override
  String get exportDataSubtitle => 'Сохранить задачи и настройки в файл JSON';

  @override
  String get importDataTitle => 'Импорт данных';

  @override
  String get importDataSubtitle =>
      'Восстановить задачи и настройки из файла JSON';

  @override
  String get exportSuccess => 'Данные успешно экспортированы';

  @override
  String get exportFailed => 'Не удалось экспортировать данные';

  @override
  String get importSuccess => 'Данные успешно импортированы';

  @override
  String get importFailed => 'Не удалось импортировать данные';

  @override
  String get importPreviewTitle => 'Предпросмотр резервной копии';

  @override
  String get backupDateLabel => 'Дата резервной копии';

  @override
  String get totalTasksLabel => 'Всего задач';

  @override
  String get activeTasksLabel => 'Активные задачи';

  @override
  String get completedTasksLabel => 'Завершенные задачи';

  @override
  String get trashedTasksLabel => 'Задачи в корзине';

  @override
  String get importModeMerge => 'Объединить (сохранить текущие задачи)';

  @override
  String get importModeReplace => 'Заменить (перезаписать все задачи)';

  @override
  String get restoreSettingsCheckbox => 'Восстановить настройки приложения';

  @override
  String get confirmReplaceTitle => 'Заменить все данные?';

  @override
  String get confirmReplaceMessage =>
      'Все текущие задачи будут заменены данными из копии. Будет создан снимок для восстановления.';

  @override
  String get confirmReplaceAction => 'Заменить';

  @override
  String get invalidBackupFile =>
      'Недействительный файл или неподдерживаемый формат';

  @override
  String importConflictSummary(int imported, int skipped) {
    return 'Импортировано: $imported, пропущено дубликатов: $skipped';
  }

  @override
  String get schedulingFailureWarning =>
      'Некоторые напоминания не удалось запланировать.';

  @override
  String get aboutSection => 'О приложении PlanIt';

  @override
  String get versionLabel => 'Версия';

  @override
  String get appName => 'PlanIt';

  @override
  String get switchThemeTooltip => 'Сменить тему';

  @override
  String selectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get selectAll => 'Выбрать все';

  @override
  String get deselectAll => 'Снять выбор';

  @override
  String get deleteSelectedTasks => 'Удалить выбранные';

  @override
  String tasksMovedToTrash(int count) {
    return 'Перемещено задач в корзину: $count';
  }

  @override
  String get bulkMoveToTrashDialogTitle =>
      'Переместить выбранные задачи в корзину?';

  @override
  String get bulkMoveToTrashDialogMessage =>
      'Выбранные задачи будут перемещены в корзину. Вы сможете восстановить их позже.';

  @override
  String get restoreSelectedTasks => 'Восстановить выбранные';

  @override
  String get deleteForeverSelectedTasks => 'Удалить выбранные навсегда';

  @override
  String tasksRestored(int count) {
    return 'Восстановлено задач: $count';
  }

  @override
  String tasksDeletedForever(int count) {
    return 'Удалено навсегда задач: $count';
  }

  @override
  String bulkDeleteForeverDialogTitle(int count) {
    return 'Удалить выбранные задачи навсегда ($count)?';
  }

  @override
  String get bulkDeleteForeverDialogMessage =>
      'Это действие нельзя отменить. Выбранные задачи будут удалены навсегда.';

  @override
  String get operationFailed =>
      'Ошибка выполнения операции. Попробуйте еще раз.';

  @override
  String get sectionOverdue => 'Просрочено';

  @override
  String get sectionToday => 'Сегодня';

  @override
  String get sectionUpcoming => 'Предстоящие';

  @override
  String get sectionCompleted => 'Завершенные';

  @override
  String get reminder10m => 'За 10 минут';

  @override
  String notificationScheduled(String date) {
    return 'Запланировано: $date';
  }

  @override
  String notificationReminder(String reminder) {
    return 'Напоминание: $reminder';
  }
}
