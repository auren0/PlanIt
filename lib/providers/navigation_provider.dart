import 'package:flutter/material.dart';

class NavigationProvider extends ChangeNotifier {
  int _selectedIndex = 0;
  DateTime? _targetCalendarDate;
  int? _targetHighlightTaskId;

  int get selectedIndex => _selectedIndex;
  DateTime? get targetCalendarDate => _targetCalendarDate;
  int? get targetHighlightTaskId => _targetHighlightTaskId;

  void setIndex(int index) {
    if (_selectedIndex != index) {
      _selectedIndex = index;
      notifyListeners();
    }
  }

  void navigateToCalendarDate(DateTime date, {int? taskId}) {
    _targetCalendarDate = date;
    _targetHighlightTaskId = taskId;
    _selectedIndex = 1; // 1 is Calendar
    notifyListeners();
  }

  void clearCalendarTarget() {
    _targetHighlightTaskId = null;
    notifyListeners();
  }
}
