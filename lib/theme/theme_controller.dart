import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kDarkModeKey = 'is_dark_mode';

final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

Future<void> loadThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_kDarkModeKey) ?? false;
    themeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
  } catch (e) {
    themeModeNotifier.value = ThemeMode.light;
    if (kDebugMode) {
      debugPrint('Gagal memuat preferensi tema: $e');
    }
  }
}

Future<void> _saveThemeMode(ThemeMode mode) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkModeKey, mode == ThemeMode.dark);
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Gagal menyimpan preferensi tema: $e');
    }
  }
}

void toggleThemeMode() {
  final nextMode = themeModeNotifier.value == ThemeMode.light
      ? ThemeMode.dark
      : ThemeMode.light;
  themeModeNotifier.value = nextMode;
  _saveThemeMode(nextMode);
}
