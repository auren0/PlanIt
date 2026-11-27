import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfirmationProvider extends ChangeNotifier {
  static const String _confirmMoveKey = 'confirm_move_to_trash';
  static const String _confirmDeleteForeverKey = 'confirm_delete_forever';

  bool _confirmMoveToTrash = true;
  bool _confirmDeleteForever = true;

  bool get confirmMoveToTrash => _confirmMoveToTrash;
  bool get confirmDeleteForever => _confirmDeleteForever;

  ConfirmationProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _confirmMoveToTrash = prefs.getBool(_confirmMoveKey) ?? true;
    _confirmDeleteForever = prefs.getBool(_confirmDeleteForeverKey) ?? true;
    notifyListeners();
  }

  Future<void> setConfirmMoveToTrash(bool value) async {
    _confirmMoveToTrash = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_confirmMoveKey, value);
    notifyListeners();
  }

  Future<void> setConfirmDeleteForever(bool value) async {
    _confirmDeleteForever = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_confirmDeleteForeverKey, value);
    notifyListeners();
  }
}
