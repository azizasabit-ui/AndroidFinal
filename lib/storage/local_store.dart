import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../blocs/cart/cart_state.dart';
import '../models/diary_entry.dart';
import '../models/note_item.dart';

/// LW11: everything that is written to the device lives here.
/// SharedPreferences = small key-value storage on disk (NOT encrypted).
class LocalStore {
  static const keyDarkMode = 'app_theme_dark_mode';
  static const keyUserName = 'user_display_name';
  static const keyNotes = 'saved_notes_json';
  static const keyDiary = 'photo_diary_json';
  static const keyCart = 'cart_json';
  static const keyFavorites = 'favorite_ids';
  static const defaultName = 'Guest User';

  final SharedPreferences _prefs;
  LocalStore(this._prefs);

  // ---------- bool: theme ----------
  bool get isDarkMode => _prefs.getBool(keyDarkMode) ?? false;
  Future<bool> setDarkMode(bool value) => _prefs.setBool(keyDarkMode, value);

  // ---------- String: username ----------
  String? get savedDisplayName => _prefs.getString(keyUserName);
  String get displayName => savedDisplayName ?? defaultName;
  Future<bool> setDisplayName(String value) {
    final name = value.trim();
    return name.isEmpty
        ? _prefs.remove(keyUserName) // empty -> forget it, fallback is used
        : _prefs.setString(keyUserName, name);
  }

  // ---------- List<NoteItem> <-> one JSON string ----------
  String? get rawNotesJson => _prefs.getString(keyNotes);

  List<NoteItem> loadNotes() {
    final raw = rawNotesJson;
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw); // String -> List<dynamic>
      if (decoded is! List) return [];
      return decoded
          .map((e) => NoteItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return []; // corrupted data must never crash the app
    }
  }

  Future<bool> saveNotes(List<NoteItem> notes) {
    final json = jsonEncode(notes.map((n) => n.toJson()).toList());
    return _prefs.setString(keyNotes, json); // List -> one String on disk
  }

  // ---------- cart (List<CartLine> -> JSON) ----------
  List<CartLine> loadCart() {
    final raw = _prefs.getString(keyCart);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final lines = <CartLine>[];
      for (final e in decoded) {
        try {
          lines.add(CartLine.fromJson(e as Map<String, dynamic>));
        } catch (_) {
          // one broken line must not lose the whole cart
        }
      }
      return lines;
    } catch (_) {
      return [];
    }
  }

  Future<bool> saveCart(List<CartLine> lines) => _prefs.setString(
      keyCart, jsonEncode(lines.map((l) => l.toJson()).toList()));

  // ---------- favorites / bookmarks (Set<String> -> List<String>) ----------
  Set<String> loadFavorites() =>
      (_prefs.getStringList(keyFavorites) ?? const <String>[]).toSet();

  Future<bool> saveFavorites(Set<String> ids) =>
      _prefs.setStringList(keyFavorites, ids.toList());

  // ---------- LW13: photo diary (metadata only; the photo is a file) ----------
  List<DiaryEntry> loadDiary() {
    final raw = _prefs.getString(keyDiary);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> saveDiary(List<DiaryEntry> entries) => _prefs.setString(
      keyDiary, jsonEncode(entries.map((e) => e.toJson()).toList()));

  Future<void> clearAll() async {
    await _prefs.remove(keyDarkMode);
    await _prefs.remove(keyUserName);
    await _prefs.remove(keyNotes);
  }
}
