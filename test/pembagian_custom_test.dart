import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/data/kas_store.dart';
import 'package:ppb1/data/profil_store.dart';
import 'package:ppb1/models/pengguna.dart';
import 'package:ppb1/screens/buat_tagihan_screen.dart';
import 'package:ppb1/theme/app_theme.dart';

void main() {
  late KasRootState stateAwal;
  late Pengguna profilAwal;

  setUp(() {
    stateAwal = kasStore.value;
    profilAwal = profilNotifier.value;

    profilNotifier.value = const Pengguna(
      id: 'u_a',
      nama: 'Andi',
      noWa: '081111111111',
      bank: 'BCA',
      noRekening: '111111',
    );

    final grup = GrupKas(
      id: 'g_custom',
      namaGrup: 'Kas Kos Custom',
      kodeUndangan: 'KM26-CUST',
      tipeGrup: 'patungan',
      saldo: 0,
      pemasukan: 0,
      pengeluaran: 0,
      bendahara: 'Andi',
      bendaharaUid: 'u_a',
      anggota: const [
        AnggotaKas(
          id: 'u_a',
          uid: 'u_a',
          nama: 'Andi',
          noWa: '081111111111',
          tagihan: 0,
          status: StatusBayar.tidakAdaTagihan,
          avatarColor: Colors.green,
        ),
        AnggotaKas(
          id: 'u_b',
          uid: 'u_b',
          nama: 'Budi',
          noWa: '082222222222',
          tagihan: 0,
          status: StatusBayar.tidakAdaTagihan,
          avatarColor: Colors.blue,
        ),
        AnggotaKas(
          id: 'u_c',
          uid: 'u_c',
          nama: 'Cici',
          noWa: '083333333333',
          tagihan: 0,
          status: StatusBayar.tidakAdaTagihan,
          avatarColor: Colors.orange,
        ),
      ],
      daftarTagihan: const [],
      daftarKonfirmasi: const [],
      daftarRiwayatPembayaran: const [],
    );

    kasStore.value = KasRootState(aktifGrupId: grup.id, daftarGrup: [grup]);
  });

  tearDown(() {
    kasStore.value = stateAwal;
    profilNotifier.value = profilAwal;
  });

  Future<void> pumpBuatTagihan(
    WidgetTester tester, {
    bool darkMode = false,
    Size size = const Size(412, 915),
    double textScale = 1.0,
    bool withKeyboard = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    if (withKeyboard) {
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (withKeyboard) {
      addTearDown(tester.view.resetViewInsets);
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            viewInsets: withKeyboard
                ? const EdgeInsets.only(bottom: 240)
                : EdgeInsets.zero,
          ),
          child: const BuatTagihanScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> isiTotal(WidgetTester tester, String harga) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'Jajan Sore');
    await tester.enterText(fields.at(2), harga);
    await tester.pumpAndSettle();
  }

  group('Poin 7 Pembagian Custom', () {
    test('tambahTagihan menolak customPorsiAnggota yang tidak cocok total', () {
      expect(
        () => kasStore.tambahTagihan(
          judul: 'Jajan',
          sumberDana: 'Dana pribadi',
          items: const [ItemBelanja(id: 'i1', nama: 'Jajan', harga: 25000)],
          idAnggotaDitagih: const ['u_b', 'u_c'],
          penerimaIdOverride: 'u_a',
          customPorsiAnggota: const {'u_b': 10000, 'u_c': 10000},
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    testWidgets(
      'contoh tim Rp25.000 dibagi Rp10.000 (Budi) dan Rp15.000 (Cici), penalang tidak ditagih',
      (tester) async {
        await pumpBuatTagihan(tester);
        await isiTotal(tester, '25000');

        expect(
          find.text('Masukkan total tanpa bagian penalang.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Custom'));
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();

        final customFields = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.prefixText == 'Rp ' &&
              w.decoration?.labelText == null,
        );
        expect(customFields, findsNWidgets(2));

        await tester.enterText(customFields.at(0), '10000');
        await tester.enterText(customFields.at(1), '15000');
        await tester.pumpAndSettle();

        expect(find.text('Pas! Total sudah sesuai.'), findsOneWidget);

        await tester.ensureVisible(find.text('Simpan tagihan'));
        await tester.tap(find.text('Simpan tagihan'));
        await tester.pumpAndSettle();

        final tagihan = kasStore.grupAktif.daftarTagihan.first;
        expect(tagihan.total, 25000);
        expect(tagihan.porsiAnggota, equals({'u_b': 10000, 'u_c': 15000}));
        expect(tagihan.porsiAnggota.containsKey('u_a'), isFalse);
      },
    );

    testWidgets('total tidak cocok menampilkan selisih dan memblokir simpan',
        (tester) async {
      await pumpBuatTagihan(tester);
      await isiTotal(tester, '25000');

      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();

      final customFields = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.prefixText == 'Rp ' &&
            w.decoration?.labelText == null,
      );
      await tester.enterText(customFields.at(0), '10000');
      await tester.enterText(customFields.at(1), '10000');
      await tester.pumpAndSettle();

      expect(find.text('Selisih: kurang Rp 5.000'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan tagihan'));
      await tester.tap(find.text('Simpan tagihan'));
      await tester.pumpAndSettle();

      expect(kasStore.grupAktif.daftarTagihan, isEmpty);
      expect(
        find.text('Total pembagian custom belum cocok (kurang Rp 5.000)'),
        findsOneWidget,
      );
    });

    testWidgets('kolom kosong dianggap 0 dan tidak menghalangi simpan jika pas',
        (tester) async {
      await pumpBuatTagihan(tester);
      await isiTotal(tester, '25000');

      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();

      final customFields = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.prefixText == 'Rp ' &&
            w.decoration?.labelText == null,
      );
      await tester.enterText(customFields.at(0), '25000');
      await tester.pumpAndSettle();

      expect(find.text('Pas! Total sudah sesuai.'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan tagihan'));
      await tester.tap(find.text('Simpan tagihan'));
      await tester.pumpAndSettle();

      final tagihan = kasStore.grupAktif.daftarTagihan.first;
      expect(tagihan.porsiAnggota, equals({'u_b': 25000}));
      expect(tagihan.porsiAnggota.containsKey('u_c'), isFalse);
    });

    testWidgets(
      'ganti penalang setelah mengisi nominal membersihkan nominal penalang baru & menghitung ulang selisih',
      (tester) async {
        await pumpBuatTagihan(tester);
        await isiTotal(tester, '25000');

        await tester.ensureVisible(find.text('Custom'));
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();

        final customFields = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.prefixText == 'Rp ' &&
              w.decoration?.labelText == null,
        );
        await tester.enterText(customFields.at(0), '10000');
        await tester.enterText(customFields.at(1), '15000');
        await tester.pumpAndSettle();
        expect(find.text('Pas! Total sudah sesuai.'), findsOneWidget);

        // Ganti penalang ke Budi
        await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Budi'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'Budi'));
        await tester.pumpAndSettle();

        // Budi hilang dari Custom, tersisa Andi (0) dan Cici (15.000) -> selisih kurang Rp 10.000
        expect(find.text('Selisih: kurang Rp 10.000'), findsOneWidget);
      },
    );

    testWidgets(
      'pindah dari Custom ke Rata tidak crash dan tidak menyimpan nominal custom',
      (tester) async {
        await pumpBuatTagihan(tester);
        await isiTotal(tester, '25000');

        await tester.ensureVisible(find.text('Custom'));
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();

        final customFields = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.prefixText == 'Rp ' &&
              w.decoration?.labelText == null,
        );
        await tester.enterText(customFields.at(0), '10000');
        await tester.enterText(customFields.at(1), '15000');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Rata (2 orang)'));
        await tester.tap(find.text('Rata (2 orang)'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan tagihan'));
        await tester.tap(find.text('Simpan tagihan'));
        await tester.pumpAndSettle();

        final tagihan = kasStore.grupAktif.daftarTagihan.first;
        expect(tagihan.porsiAnggota, equals({'u_b': 12500, 'u_c': 12500}));
      },
    );

    testWidgets(
      'mode Custom tidak overflow (320x568, textScale 1.5, keyboard, Dark Mode)',
      (tester) async {
        await pumpBuatTagihan(
          tester,
          darkMode: true,
          size: const Size(320, 568),
          textScale: 1.5,
          withKeyboard: true,
        );
        await tester.ensureVisible(find.text('Custom'));
        await tester.tap(find.text('Custom'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
