import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks_scheduler/hive_models/save_calendar_color.dart';

class CalendarColorProvider extends ChangeNotifier {
  static const String _customTodayKey = 'calendar_custom_today_color';
  static const String _customSelectedKey = 'calendar_custom_selected_color';

  late SaveCalendarColor _colorModel;
  final Box<SaveCalendarColor> _box;

  bool _hasCustomTodayColor = false;
  bool _hasCustomSelectedColor = false;

  bool get hasCustomTodayColor => _hasCustomTodayColor;
  bool get hasCustomSelectedColor => _hasCustomSelectedColor;

  CalendarColorProvider(this._box) {
    _colorModel = _box.get('colors')!;
    _loadCustomPrefs();
  }

  Future<void> _loadCustomPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _hasCustomTodayColor = prefs.getBool(_customTodayKey) ?? false;
    _hasCustomSelectedColor = prefs.getBool(_customSelectedKey) ?? false;
    notifyListeners();
  }

  Color getTodayColor(Color defaultAccent) {
    if (_hasCustomTodayColor) {
      return _colorModel.todayColor;
    }
    return defaultAccent.withValues(alpha: 0.35);
  }

  Color getSelectedDayColor(Color defaultAccent) {
    if (_hasCustomSelectedColor) {
      return _colorModel.selectedDayColor;
    }
    return defaultAccent;
  }

  Color get todayColor => _colorModel.todayColor;
  Color get selectedDayColor => _colorModel.selectedDayColor;

  Future<void> setTodayColor(Color color) async {
    _colorModel.todayColor = color;
    await _colorModel.save();
    _hasCustomTodayColor = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customTodayKey, true);
    notifyListeners();
  }

  Future<void> setSelectedDayColor(Color color) async {
    _colorModel.selectedDayColor = color;
    await _colorModel.save();
    _hasCustomSelectedColor = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customSelectedKey, true);
    notifyListeners();
  }

  Future<void> resetTodayColor() async {
    _hasCustomTodayColor = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customTodayKey, false);
    notifyListeners();
  }

  Future<void> resetSelectedDayColor() async {
    _hasCustomSelectedColor = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customSelectedKey, false);
    notifyListeners();
  }
}
