import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccentColorProvider extends ChangeNotifier {
  static const String _accentKey = 'selected_accent_color';

  static const Color fallbackPurple = Color(0xFF6750A4);

  static const Map<String, Color> presetColors = {
    'red': Color(0xFFD32F2F),
    'orange': Color(0xFFF57C00),
    'yellow': Color(0xFFFBC02D),
    'green': Color(0xFF2E7D32),
    'blue': Color(0xFF1976D2),
    'purple': Color(0xFF6750A4),
  };

  static const List<String> availableAccents = [
    'system',
    'red',
    'orange',
    'yellow',
    'green',
    'blue',
    'purple',
  ];

  String _selectedAccent = 'system';

  String get selectedAccent => _selectedAccent;

  AccentColorProvider() {
    _loadAccent();
  }

  Future<void> _loadAccent() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_accentKey);
    if (saved != null && availableAccents.contains(saved)) {
      _selectedAccent = saved;
    } else {
      _selectedAccent = 'system';
    }
    notifyListeners();
  }

  Future<void> setAccent(String accent) async {
    if (!availableAccents.contains(accent)) return;
    _selectedAccent = accent;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accentKey, accent);
    notifyListeners();
  }

  Color? getCustomSeedColor() {
    if (_selectedAccent == 'system') return null;
    return presetColors[_selectedAccent] ?? fallbackPurple;
  }
}
