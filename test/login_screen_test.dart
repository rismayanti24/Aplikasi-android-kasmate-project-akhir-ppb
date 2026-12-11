import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/screens/login_screen.dart';

void main() {
  Future<void> pumpLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
  }

  group('LoginScreen', () {
    testWidgets('menampilkan judul, dua field, dan tombol utama',
        (WidgetTester tester) async {
      await pumpLogin(tester);

      expect(find.text('Selamat datang kembali'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.widgetWithText(ElevatedButton, 'Masuk'), findsOneWidget);
      expect(find.text('Lupa kata sandi?'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);
    });

    testWidgets('submit dengan field kosong menampilkan pesan validasi',
        (WidgetTester tester) async {
      await pumpLogin(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
      await tester.pump();

      expect(find.text('Harap masukkan email dan kata sandi'), findsOneWidget);
    });

    testWidgets('ikon mata mengubah visibilitas kata sandi',
        (WidgetTester tester) async {
      await pumpLogin(tester);

      TextField password() =>
          tester.widget<TextField>(find.byType(TextField).at(1));

      expect(password().obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(password().obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('dialog lupa kata sandi bisa dibuka dan dibatalkan',
        (WidgetTester tester) async {
      await pumpLogin(tester);

      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();

      expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
      expect(find.text('Kirim Email'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Lupa Kata Sandi?'), findsNothing);
    });
  });
}
