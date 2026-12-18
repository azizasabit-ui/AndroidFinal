import 'package:flutter/material.dart';

import '../storage/local_store.dart';

/// Theme + username. The initial values come from the disk, read in main()
/// BEFORE runApp(), so the very first frame already has the right theme.
class SettingsProvider extends ChangeNotifier {
  final LocalStore _store;
  bool _isDark;
  String _name;

  SettingsProvider(this._store)
      : _isDark = _store.isDarkMode,
        _name = _store.displayName;

  bool get isDark => _isDark;
  String get displayName => _name;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> setDarkMode(bool value) async {
    _isDark = value;
    notifyListeners(); // UI switches immediately...
    await _store.setDarkMode(value); // ...and the choice is saved
  }

  Future<void> setDisplayName(String raw) async {
    await _store.setDisplayName(raw);
    _name = _store.displayName; // trimmed, or 'Guest User' if empty
    notifyListeners();
  }

  /// After "Reset vault": read everything from disk again.
  void reloadFromStore() {
    _isDark = _store.isDarkMode;
    _name = _store.displayName;
    notifyListeners();
  }
}
