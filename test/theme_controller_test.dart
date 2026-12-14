import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    themeModeNotifier.value = ThemeMode.light;
  });

  group('ThemeController persistence', () {
    test('loadThemeMode memakai ThemeMode.light jika belum ada preferensi',
        () async {
      SharedPreferences.setMockInitialValues({});

      await loadThemeMode();

      expect(themeModeNotifier.value, ThemeMode.light);
    });

    test('loadThemeMode memuat ThemeMode.dark jika tersimpan true', () async {
      SharedPreferences.setMockInitialValues({'is_dark_mode': true});

      await loadThemeMode();

      expect(themeModeNotifier.value, ThemeMode.dark);
    });

    test('toggleThemeMode mengubah dan menyimpan preferensi tema', () async {
      SharedPreferences.setMockInitialValues({});

      toggleThemeMode();
      expect(themeModeNotifier.value, ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);
      final prefsAfterDark = await SharedPreferences.getInstance();
      expect(prefsAfterDark.getBool('is_dark_mode'), isTrue);

      toggleThemeMode();
      expect(themeModeNotifier.value, ThemeMode.light);
      await Future<void>.delayed(Duration.zero);
      final prefsAfterLight = await SharedPreferences.getInstance();
      expect(prefsAfterLight.getBool('is_dark_mode'), isFalse);
    });
  });
}
