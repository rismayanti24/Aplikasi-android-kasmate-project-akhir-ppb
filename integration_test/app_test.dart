import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ppb1/main.dart' as app;

/// Integration test KasMate.
/// Jalankan di emulator/HP dengan: flutter test integration_test
/// Syarat: perangkat terhubung, Firebase terkonfigurasi, dan
/// pengguna dalam keadaan logout saat test dimulai.
Future<bool> tungguHingga(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final batas = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(batas)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return true;
  }
  return false;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Alur utama KasMate', () {
    testWidgets('splash -> login -> validasi kosong -> masuk tamu',
        (WidgetTester tester) async {
      app.main();

      // 1. Splash selesai dan layar login tampil.
      final loginMuncul =
          await tungguHingga(tester, find.text('Selamat datang kembali'));
      expect(loginMuncul, isTrue,
          reason: 'Layar login harus tampil (pastikan akun sudah logout)');

      // 2. Submit dengan field kosong menampilkan pesan validasi.
      await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
      await tester.pump();
      expect(find.text('Harap masukkan email dan kata sandi'), findsOneWidget);

      // 3. Masuk sebagai tamu membuka navigasi utama.
      await tester.tap(find.text('Masuk sebagai Tamu (Demo Mode)'));
      final homeMuncul = await tungguHingga(tester, find.byType(BottomNavigationBar));
      expect(homeMuncul, isTrue,
          reason: 'Navigasi utama harus tampil setelah masuk sebagai tamu');
    });
  });
}
