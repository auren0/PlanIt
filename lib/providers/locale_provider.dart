import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks_scheduler/services/notification_service.dart';

class LocaleProvider extends ChangeNotifier {
  static const String _localeKey = 'selected_locale';

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ru'),
    Locale('de'),
  ];

  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(_localeKey);
    if (savedCode != null &&
        supportedLocales.any((l) => l.languageCode == savedCode)) {
      _locale = Locale(savedCode);
    } else {
      // English must be the default and fallback language regardless of system locale
      _locale = const Locale('en');
    }
    setNotificationLocale(_locale);
    notifyListeners();
  }

  Future<void> setLocale(Locale newLocale) async {
    if (!supportedLocales.any(
      (l) => l.languageCode == newLocale.languageCode,
    )) {
      return;
    }
    _locale = Locale(newLocale.languageCode);
    setNotificationLocale(_locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, newLocale.languageCode);
    notifyListeners();
  }
}
