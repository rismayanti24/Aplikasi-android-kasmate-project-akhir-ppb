import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/data/kas_store.dart';
import 'package:ppb1/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notificationService.aktifNotifier.value = true;
    notificationService.ingatkanHariSebelumNotifier.value = 1;
  });

  NotifikasiItem buatNotif({
    required String id,
    bool isDibaca = false,
    String pengirimUid = 'u_lain',
  }) {
    return NotifikasiItem(
      id: id,
      judul: 'Tagihan Baru',
      pesan: 'Pesan $id',
      waktu: 'Baru saja',
      kelompokWaktu: 'Hari ini',
      tipe: TipeNotifikasi.tagihanBaru,
      isDibaca: isDibaca,
      pengirimUid: pengirimUid,
      createdAt: DateTime(2026, 12, 13, 10, 0),
    );
  }

  group('Poin 6 Notifikasi & Pengingat', () {
    test(
        'muatan awal tidak memicu popup walau belum dibaca dan bukan pengirim saya',
        () {
      final item =
          buatNotif(id: 'n1', isDibaca: false, pengirimUid: 'u_fauziah');
      final boleh = NotificationService.harusTampilkanPopupNotifikasi(
        item: item,
        currentUid: 'u_fufu',
        sudahDitampilkanIds: <String>{},
        isInitialSnapshot: true,
      );
      expect(boleh, isFalse);
    });

    test('notifikasi yang sudah dibaca tidak memicu popup', () {
      final item =
          buatNotif(id: 'n2', isDibaca: true, pengirimUid: 'u_fauziah');
      final boleh = NotificationService.harusTampilkanPopupNotifikasi(
        item: item,
        currentUid: 'u_fufu',
        sudahDitampilkanIds: <String>{},
        isInitialSnapshot: false,
      );
      expect(boleh, isFalse);
    });

    test(
        'login ulang tidak memunculkan popup untuk notifikasi lama (tersimpan per uid, maks 200)',
        () async {
      final ids = List<String>.generate(210, (i) => 'n_$i');
      await notificationService.simpanNotifikasiDitampilkan('u_fufu', ids);

      final loaded =
          await notificationService.muatNotifikasiDitampilkan('u_fufu');
      expect(loaded.length, NotificationService.maxNotifikasiTersimpan);
      expect(loaded.contains('n_209'), isTrue);
      expect(loaded.contains('n_0'), isFalse);

      final itemLama =
          buatNotif(id: 'n_209', isDibaca: false, pengirimUid: 'u_fauziah');
      final bolehPopupLama = NotificationService.harusTampilkanPopupNotifikasi(
        item: itemLama,
        currentUid: 'u_fufu',
        sudahDitampilkanIds: loaded,
        isInitialSnapshot: false,
      );
      expect(bolehPopupLama, isFalse);
    });

    test('akun berbeda tidak saling memengaruhi', () async {
      await notificationService
          .simpanNotifikasiDitampilkan('u_fufu', ['n_shared']);

      final loadedFufu =
          await notificationService.muatNotifikasiDitampilkan('u_fufu');
      final loadedFauziah =
          await notificationService.muatNotifikasiDitampilkan('u_fauziah');

      expect(loadedFufu.contains('n_shared'), isTrue);
      expect(loadedFauziah.contains('n_shared'), isFalse);

      final itemBaru =
          buatNotif(id: 'n_shared', isDibaca: false, pengirimUid: 'u_ketiga');
      expect(
        NotificationService.harusTampilkanPopupNotifikasi(
          item: itemBaru,
          currentUid: 'u_fufu',
          sudahDitampilkanIds: loadedFufu,
          isInitialSnapshot: false,
        ),
        isFalse,
      );
      expect(
        NotificationService.harusTampilkanPopupNotifikasi(
          item: itemBaru,
          currentUid: 'u_fauziah',
          sudahDitampilkanIds: loadedFauziah,
          isInitialSnapshot: false,
        ),
        isTrue,
      );
    });

    test(
        'pengingat jatuh tempo dicatat sekali per hari per (uid, tagihanId, tanggal) dan melewati tagihan lunas',
        () async {
      final besok = DateTime.now().add(const Duration(days: 1));
      final tagihanBelum = TagihanKas(
        id: 't_belum',
        judul: 'Token Listrik',
        tanggal: '13 Des 2026',
        jatuhTempo: besok,
        sumberDana: 'Dana pribadi',
        items: const [ItemBelanja(id: 'i1', nama: 'Token', harga: 100000)],
        subtotal: 100000,
        pajak: 0,
        total: 100000,
        porsiPerOrang: 100000,
        porsiAnggota: const {'u_fufu': 100000},
        penerimaId: 'u_fauziah',
        namaPenerima: 'Fauziah',
        anggotaDitagihIds: const ['u_fufu'],
      );
      final tagihanLunas = tagihanBelum.copyWith(id: 't_lunas', judul: 'Air');

      await notificationService.periksaJatuhTempoTagihan(
        daftarTagihan: [tagihanBelum, tagihanLunas],
        myNama: 'Fufu',
        myId: 'u_fufu',
        myUid: 'u_fufu',
        sudahLunasTagihanIds: const {'t_lunas'},
      );

      final prefs = await SharedPreferences.getInstance();
      final terkirim = prefs.getStringList('pengingat_jt_terkirim') ?? [];
      final today = DateTime.now();
      final keyBelum = NotificationService.kunciPengingatJatuhTempo(
        uid: 'u_fufu',
        tagihanId: 't_belum',
        tanggal: today,
      );
      final keyLunas = NotificationService.kunciPengingatJatuhTempo(
        uid: 'u_fufu',
        tagihanId: 't_lunas',
        tanggal: today,
      );

      expect(terkirim.contains(keyBelum), isTrue);
      expect(terkirim.contains(keyLunas), isFalse);

      // Panggil kedua kali pada hari yang sama -> tidak menambah duplikat kunci
      await notificationService.periksaJatuhTempoTagihan(
        daftarTagihan: [tagihanBelum],
        myNama: 'Fufu',
        myId: 'u_fufu',
        myUid: 'u_fufu',
      );
      final terkirimKedua = prefs.getStringList('pengingat_jt_terkirim') ?? [];
      expect(terkirimKedua.where((k) => k == keyBelum).length, 1);
    });

    test('tandaiNotifikasiDibaca tidak menambah notifikasi baru', () {
      final stateAwal = kasStore.value;
      try {
        final notif =
            buatNotif(id: 'n_baca', isDibaca: false, pengirimUid: 'u_fauziah');
        final grup = GrupKas(
          id: 'g_p6',
          namaGrup: 'Grup Test',
          kodeUndangan: 'KM26-P6',
          saldo: 0,
          pengeluaran: 0,
          pemasukan: 0,
          bendahara: 'Fauziah',
          anggota: const [
            AnggotaKas(
              id: 'u_fufu',
              uid: 'u_fufu',
              nama: 'Fufu',
              noWa: '08123',
              tagihan: 0,
              status: StatusBayar.tidakAdaTagihan,
              avatarColor: Colors.blue,
            ),
          ],
          daftarTagihan: const [],
          daftarKonfirmasi: const [],
          daftarRiwayatPembayaran: const [],
          daftarNotifikasi: [notif],
        );
        kasStore.value = KasRootState(aktifGrupId: grup.id, daftarGrup: [grup]);
        kasStore.tandaiNotifikasiDibaca('n_baca');

        expect(kasStore.grupAktif.daftarNotifikasi.length, 1);
        expect(kasStore.grupAktif.daftarNotifikasi.first.isDibaca, isTrue);
      } finally {
        kasStore.value = stateAwal;
      }
    });
  });
}
