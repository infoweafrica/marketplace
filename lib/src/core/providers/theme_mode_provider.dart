import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persisted dark/light mode preference.
///
/// Stored in Hive box 'app_preferences' under key 'theme_mode' so it
/// survives app restarts instead of silently resetting to light mode.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const _boxName = 'app_preferences';
  static const _key = 'theme_mode';

  ThemeModeNotifier() : super(ThemeMode.light) {
    _loadFromDisk();
  }

  Box<dynamic>? _box;

  Future<void> _loadFromDisk() async {
    try {
      _box = await Hive.openBox<dynamic>(_boxName);
      final stored = _box?.get(_key);
      if (stored == 'dark') state = ThemeMode.dark;
      if (stored == 'light') state = ThemeMode.light;
    } catch (_) {
      state = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      await _box?.put(_key, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {
      // non-critical — silently fail
    }
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});
