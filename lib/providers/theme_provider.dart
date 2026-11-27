import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode { system, light, dark, oled }

class ThemeProvider extends ChangeNotifier {
  static const _themeKey = 'isDark';
  static const _themeModeKey = 'themeMode';

  AppThemeMode _appThemeMode = AppThemeMode.system;

  AppThemeMode get appThemeMode => _appThemeMode;
  ThemeMode get currentTheme {
    switch (_appThemeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
      case AppThemeMode.oled:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  bool get isOled => _appThemeMode == AppThemeMode.oled;
  bool get isDark =>
      _appThemeMode == AppThemeMode.dark || _appThemeMode == AppThemeMode.oled;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final modeString = prefs.getString(_themeModeKey);
    if (modeString != null) {
      switch (modeString) {
        case 'light':
          _appThemeMode = AppThemeMode.light;
          break;
        case 'dark':
          _appThemeMode = AppThemeMode.dark;
          break;
        case 'oled':
          _appThemeMode = AppThemeMode.oled;
          break;
        default:
          _appThemeMode = AppThemeMode.system;
          break;
      }
    } else if (prefs.containsKey(_themeKey)) {
      final isDarkLegacy = prefs.getBool(_themeKey) ?? false;
      _appThemeMode = isDarkLegacy ? AppThemeMode.dark : AppThemeMode.light;
    } else {
      _appThemeMode = AppThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> setAppThemeMode(AppThemeMode mode) async {
    _appThemeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    String modeString = 'system';
    switch (mode) {
      case AppThemeMode.light:
        modeString = 'light';
        break;
      case AppThemeMode.dark:
        modeString = 'dark';
        break;
      case AppThemeMode.oled:
        modeString = 'oled';
        break;
      case AppThemeMode.system:
        modeString = 'system';
        break;
    }
    await prefs.setString(_themeModeKey, modeString);
    await prefs.setBool(_themeKey, isDark);
    notifyListeners();
  }

  // Backwards compatibility for code/tests expecting ThemeMode
  Future<void> setThemeMode(ThemeMode mode) async {
    switch (mode) {
      case ThemeMode.light:
        await setAppThemeMode(AppThemeMode.light);
        break;
      case ThemeMode.dark:
        await setAppThemeMode(AppThemeMode.dark);
        break;
      case ThemeMode.system:
        await setAppThemeMode(AppThemeMode.system);
        break;
    }
  }

  Future<void> toggleTheme() async {
    if (isDark) {
      await setAppThemeMode(AppThemeMode.light);
    } else {
      await setAppThemeMode(AppThemeMode.dark);
    }
  }
}
