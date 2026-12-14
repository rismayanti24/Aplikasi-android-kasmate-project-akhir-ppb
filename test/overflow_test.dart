import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/data/kas_store.dart';
import 'package:ppb1/data/profil_store.dart';
import 'package:ppb1/models/pengguna.dart';
import 'package:ppb1/screens/bayar_tagihan_screen.dart';
import 'package:ppb1/screens/buat_grup_screen.dart';
import 'package:ppb1/screens/buat_tagihan_screen.dart';
import 'package:ppb1/screens/detail_grup_screen.dart';
import 'package:ppb1/screens/export_laporan_screen.dart';
import 'package:ppb1/screens/gabung_grup_screen.dart';
import 'package:ppb1/screens/notifikasi_screen.dart';
import 'package:ppb1/screens/statistik_screen.dart';
import 'package:ppb1/widgets/dialog_setoran.dart';

void main() {
  late KasRootState stateAwal;
  late Pengguna profilAwal;

  setUp(() {
    stateAwal = kasStore.value;
    profilAwal = profilNotifier.value;

    profilNotifier.value = const Pengguna(
      id: 'u1',
      nama: 'Budi Santoso Panjang',
      noWa: '081234567890',
      bank: 'BCA',
      noRekening: '1234567890',
    );

    final grup = GrupKas(
      id: 'grp_overflow',
      namaGrup: 'Kas Kontrakan Mawar Indah 2B',
      kodeUndangan: 'KM26-TEST',
      saldo: 1250000,
      pemasukan: 2500000,
      pengeluaran: 1250000,
      bendahara: 'Budi Santoso Panjang',
      bendaharaUid: 'u1',
      anggota: const [
        AnggotaKas(
          id: 'u1',
          uid: 'u1',
          nama: 'Budi Santoso Panjang',
          noWa: '081234567890',
          status: StatusBayar.belum,
          tagihan: 150000,
          avatarColor: Colors.green,
        ),
        AnggotaKas(
          id: 'u2',
          uid: 'u2',
          nama: 'Siti Aminah',
          noWa: '089876543210',
          status: StatusBayar.lunas,
          tagihan: 0,
          avatarColor: Colors.blue,
        ),
      ],
      daftarTagihan: [
        TagihanKas(
          id: 't1',
          judul: 'Belanja Bulanan & Token Listrik Utama',
          tanggal: '10 Nov 2026',
          sumberDana: 'Dana pribadi',
          items: const [
            ItemBelanja(id: 'i1', nama: 'Token Listrik', harga: 300000),
          ],
          subtotal: 300000,
          pajak: 0,
          total: 300000,
          porsiPerOrang: 150000,
          porsiAnggota: const {'u1': 150000, 'u2': 150000},
          penerimaId: 'u2',
          namaPenerima: 'Siti Aminah',
          anggotaDitagihIds: const ['u1', 'u2'],
        ),
      ],
      daftarKonfirmasi: const [],
      daftarRiwayatPembayaran: const [],
      daftarNotifikasi: [
        NotifikasiItem(
          id: 'n1',
          judul: 'Tagihan Baru: Belanja Bulanan',
          pesan: 'Tagihan baru sebesar Rp 300.000 telah dibuat.',
          waktu: 'Baru saja',
          kelompokWaktu: 'Hari ini',
          tipe: TipeNotifikasi.tagihanBaru,
          nominal: 300000,
          createdAt: DateTime.now(),
        ),
      ],
    );

    kasStore.value = KasRootState(
      aktifGrupId: grup.id,
      daftarGrup: [grup],
    );
  });

  tearDown(() {
    kasStore.value = stateAwal;
    profilNotifier.value = profilAwal;
  });

  Future<void> pumpSmallScreen(
    WidgetTester tester,
    Widget child, {
    bool withKeyboard = false,
  }) async {
    tester.view.physicalSize = const Size(320, 568);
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
        builder: (context, w) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: w!,
        ),
        home: child,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Overflow check: BuatGrupScreen (320x568, textScale 1.5, keyboard)',
      (tester) async {
    await pumpSmallScreen(tester, const BuatGrupScreen(), withKeyboard: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Overflow check: GabungGrupScreen (320x568, textScale 1.5, keyboard)',
      (tester) async {
    await pumpSmallScreen(tester, const GabungGrupScreen(), withKeyboard: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overflow check: ExportLaporanScreen (320x568, textScale 1.5)',
      (tester) async {
    await pumpSmallScreen(tester, const ExportLaporanScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overflow check: StatistikScreen (320x568, textScale 1.5)',
      (tester) async {
    await pumpSmallScreen(tester, const StatistikScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overflow check: DetailGrupScreen (320x568, textScale 1.5)',
      (tester) async {
    await pumpSmallScreen(tester, const DetailGrupScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Overflow check: BuatTagihanScreen (320x568, textScale 1.5, keyboard)',
      (tester) async {
    await pumpSmallScreen(tester, const BuatTagihanScreen(),
        withKeyboard: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overflow check: BayarTagihanScreen (320x568, textScale 1.5)',
      (tester) async {
    await pumpSmallScreen(tester, const BayarTagihanScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overflow check: NotifikasiScreen (320x568, textScale 1.5)',
      (tester) async {
    await pumpSmallScreen(tester, const NotifikasiScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Overflow check: DialogSetoran (320x568, textScale 1.5, keyboard)',
      (tester) async {
    await pumpSmallScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () =>
                  tampilkanDialogSetoran(context, kasStore.grupAktif),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
      withKeyboard: true,
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
