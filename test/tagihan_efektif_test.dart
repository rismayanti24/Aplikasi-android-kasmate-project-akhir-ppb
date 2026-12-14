import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppb1/data/kas_store.dart';
import 'package:ppb1/data/profil_store.dart';
import 'package:ppb1/models/pengguna.dart';

void main() {
  late KasRootState stateAwal;
  late Pengguna profilAwal;

  setUp(() {
    stateAwal = kasStore.value;
    profilAwal = profilNotifier.value;
  });

  tearDown(() {
    kasStore.value = stateAwal;
    profilNotifier.value = profilAwal;
  });

  GrupKas buatGrupKosong() {
    return GrupKas(
      id: 'g_repro_p2',
      namaGrup: 'Kas Kos',
      kodeUndangan: 'KM26-P2',
      tipeGrup: 'kasResmi',
      saldo: 1000000,
      pemasukan: 1000000,
      pengeluaran: 0,
      bendahara: 'Fauziah',
      bendaharaUid: 'u_fauziah',
      anggota: const [
        AnggotaKas(
          id: 'u_fauziah',
          uid: 'u_fauziah',
          nama: 'Fauziah',
          noWa: '081234567890',
          tagihan: 0,
          status: StatusBayar.tidakAdaTagihan,
          avatarColor: Colors.green,
        ),
        AnggotaKas(
          id: 'u_fufu',
          uid: 'u_fufu',
          nama: 'Fufu',
          noWa: '089876543210',
          tagihan: 0,
          status: StatusBayar.tidakAdaTagihan,
          avatarColor: Colors.blue,
        ),
      ],
      daftarTagihan: const [],
      daftarKonfirmasi: const [],
      daftarRiwayatPembayaran: const [],
    );
  }

  test(
    'Reproduksi Poin 2: talangan Rp300.000 (Fauziah menalangi Fufu) + Kas grup porsi Rp300.000',
    () {
      final grup = buatGrupKosong();
      kasStore.value = KasRootState(aktifGrupId: grup.id, daftarGrup: [grup]);
      profilNotifier.value = const Pengguna(
        id: 'u_fauziah',
        nama: 'Fauziah',
        noWa: '081234567890',
        bank: 'BCA',
        noRekening: '111111',
      );

      kasStore.tambahTagihan(
        judul: 'Token Listrik',
        sumberDana: 'Dana pribadi',
        items: const [
          ItemBelanja(id: 'i1', nama: 'Token Listrik', harga: 300000)
        ],
        pakaiPajak: false,
        idAnggotaDitagih: const ['u_fufu'],
        penerimaIdOverride: 'u_fauziah',
      );

      // Tambah tagihan Kas grup dengan porsi Fufu Rp300.000 (tidak menambah a.tagihan)
      kasStore.tambahTagihan(
        judul: 'Iuran Kebersihan',
        sumberDana: 'Kas grup',
        items: const [ItemBelanja(id: 'i2', nama: 'Iuran', harga: 600000)],
        pakaiPajak: false,
        idAnggotaDitagih: const ['u_fauziah', 'u_fufu'],
      );

      // Cek dari sisi Fufu
      profilNotifier.value = const Pengguna(
        id: 'u_fufu',
        nama: 'Fufu',
        noWa: '089876543210',
        bank: 'BRI',
        noRekening: '222222',
      );

      final fufu =
          kasStore.grupAktif.anggota.firstWhere((a) => a.id == 'u_fufu');
      final porsiKasGrup = kasStore.grupAktif.daftarTagihan
          .where((t) => t.sumberDana == 'Kas grup')
          .fold<int>(0, (sum, t) => sum + t.porsiUntuk(fufu.id));
      final tagihanEfektifFufu = kasStore.tagihanEfektif(fufu);
      final totalTagihanSayaFufu = kasStore
          .tagihanSaya('u_fufu')
          .fold<int>(0, (sum, item) => sum + item.nominal);

      // ignore: avoid_print
      print(
        'A -> a.tagihan=${fufu.tagihan}, porsiKasGrup=$porsiKasGrup, '
        'tagihanEfektif=$tagihanEfektifFufu, tagihanSaya=$totalTagihanSayaFufu',
      );

      expect(totalTagihanSayaFufu, equals(300000));
      expect(tagihanEfektifFufu, equals(300000));
    },
  );

  test(
    'Reproduksi Poin 2: talangan Rp300.000 dengan a.tagihan cache basi Rp240.000',
    () {
      final grup = buatGrupKosong().copyWith(
        anggota: const [
          AnggotaKas(
            id: 'u_fauziah',
            uid: 'u_fauziah',
            nama: 'Fauziah',
            noWa: '081234567890',
            tagihan: 0,
            status: StatusBayar.tidakAdaTagihan,
            avatarColor: Colors.green,
          ),
          AnggotaKas(
            id: 'u_fufu',
            uid: 'u_fufu',
            nama: 'Fufu',
            noWa: '089876543210',
            tagihan: 240000,
            status: StatusBayar.belum,
            avatarColor: Colors.blue,
          ),
        ],
        daftarTagihan: const [
          TagihanKas(
            id: 't_token',
            judul: 'Token Listrik',
            tanggal: '13 Des 2026',
            sumberDana: 'Dana pribadi',
            items: [
              ItemBelanja(id: 'i1', nama: 'Token Listrik', harga: 300000)
            ],
            subtotal: 300000,
            pajak: 0,
            total: 300000,
            porsiPerOrang: 300000,
            porsiAnggota: {'u_fufu': 300000},
            penerimaId: 'u_fauziah',
            namaPenerima: 'Fauziah',
            anggotaDitagihIds: ['u_fufu'],
          ),
        ],
      );
      kasStore.value = KasRootState(aktifGrupId: grup.id, daftarGrup: [grup]);
      profilNotifier.value = const Pengguna(
        id: 'u_fufu',
        nama: 'Fufu',
        noWa: '089876543210',
        bank: 'BRI',
        noRekening: '222222',
      );

      final fufu =
          kasStore.grupAktif.anggota.firstWhere((a) => a.id == 'u_fufu');
      final porsiKasGrup = kasStore.grupAktif.daftarTagihan
          .where((t) => t.sumberDana == 'Kas grup')
          .fold<int>(0, (sum, t) => sum + t.porsiUntuk(fufu.id));
      final tagihanEfektifFufu = kasStore.tagihanEfektif(fufu);
      final totalTagihanSayaFufu = kasStore
          .tagihanSaya('u_fufu')
          .fold<int>(0, (sum, item) => sum + item.nominal);

      // ignore: avoid_print
      print(
        'B -> a.tagihan=${fufu.tagihan}, porsiKasGrup=$porsiKasGrup, '
        'tagihanEfektif=$tagihanEfektifFufu, tagihanSaya=$totalTagihanSayaFufu',
      );

      expect(totalTagihanSayaFufu, equals(300000));
      expect(tagihanEfektifFufu, equals(300000));
    },
  );
}
