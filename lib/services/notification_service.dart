import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/kas_store.dart';

class NotificationService {
  static const String _kPengingatAktifKey = 'pengingat_tagihan_aktif';
  static const String _kIngatkanHariKey = 'pengingat_hari_sebelum';
  static const String _kPengingatJtTerkirimKey = 'pengingat_jt_terkirim';
  static const int maxNotifikasiTersimpan = 200;

  static String kunciNotifikasiDitampilkan(String uid) =>
      'notif_ditampilkan_ids_$uid';

  static String kunciPengingatJatuhTempo({
    required String uid,
    required String tagihanId,
    required DateTime tanggal,
  }) {
    final m = tanggal.month.toString().padLeft(2, '0');
    final d = tanggal.day.toString().padLeft(2, '0');
    return 'jt_${uid}_${tagihanId}_${tanggal.year}-$m-$d';
  }

  /// Fungsi murni: menentukan apakah notifikasi boleh memicu popup lokal.
  static bool harusTampilkanPopupNotifikasi({
    required NotifikasiItem item,
    required String currentUid,
    required Set<String> sudahDitampilkanIds,
    required bool isInitialSnapshot,
  }) {
    if (isInitialSnapshot) return false;
    if (item.isDibaca) return false;
    if (sudahDitampilkanIds.contains(item.id)) return false;
    final bukanPengirimSaya = item.pengirimUid != null &&
        item.pengirimUid!.isNotEmpty &&
        item.pengirimUid != currentUid;
    return bukanPengirimSaya;
  }

  /// Muat daftar ID notifikasi yang sudah ditampilkan untuk satu akun (maks 200).
  Future<Set<String>> muatNotifikasiDitampilkan(String uid) async {
    if (uid.isEmpty) return <String>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(kunciNotifikasiDitampilkan(uid)) ?? [];
      return list.toSet();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal memuat ID notifikasi ditampilkan: $e');
      }
      return <String>{};
    }
  }

  /// Simpan daftar ID notifikasi yang sudah ditampilkan (dibatasi 200 ID terakhir).
  Future<void> simpanNotifikasiDitampilkan(
    String uid,
    Iterable<String> ids,
  ) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = ids.toList();
      final trimmed = list.length > maxNotifikasiTersimpan
          ? list.sublist(list.length - maxNotifikasiTersimpan)
          : list;
      await prefs.setStringList(kunciNotifikasiDitampilkan(uid), trimmed);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal menyimpan ID notifikasi ditampilkan: $e');
      }
    }
  }

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  bool _isInitialized = false;
  final ValueNotifier<bool> aktifNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<int> ingatkanHariSebelumNotifier = ValueNotifier<int>(1);

  /// Muat preferensi pengingat tagihan dari penyimpanan lokal
  Future<void> muatPreferensi() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      aktifNotifier.value = prefs.getBool(_kPengingatAktifKey) ?? true;
      ingatkanHariSebelumNotifier.value = prefs.getInt(_kIngatkanHariKey) ?? 1;
    } catch (e) {
      aktifNotifier.value = true;
      ingatkanHariSebelumNotifier.value = 1;
      if (kDebugMode) {
        debugPrint('Gagal memuat preferensi pengingat tagihan: $e');
      }
    }
  }

  /// Simpan status aktif pengingat tagihan
  Future<void> setAktif(bool aktif) async {
    aktifNotifier.value = aktif;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPengingatAktifKey, aktif);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal menyimpan status pengingat tagihan: $e');
      }
    }
  }

  /// Simpan waktu pengingat (H-) sebelum jatuh tempo
  Future<void> setIngatkanHariSebelum(int hari) async {
    ingatkanHariSebelumNotifier.value = hari;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kIngatkanHariKey, hari);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal menyimpan waktu pengingat tagihan: $e');
      }
    }
  }

  /// Inisialisasi plugin notifikasi lokal untuk Android & iOS
  Future<void> inisialisasi() async {
    if (_isInitialized) return;
    await muatPreferensi();

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          if (kDebugMode) {
            debugPrint(
                'Notification clicked with payload: ${response.payload}');
          }
        },
      );

      // Minta izin Android 13+ (POST_NOTIFICATIONS)
      final androidPlatform =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlatform != null) {
        await androidPlatform.requestNotificationsPermission();
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('NotificationService inisialisasi notice: $e');
    }
  }

  /// Menampilkan notifikasi instan umum
  Future<void> tampilkanNotifikasi({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!aktifNotifier.value) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        'kasmate_channel_id',
        'KasMate Pengingat & Tagihan',
        channelDescription:
            'Notifikasi pengingat jatuh tempo tagihan dan konfirmasi bukti bayar',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
      );

      const iosDetails = DarwinNotificationDetails();

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error tampilkanNotifikasi: $e');
    }
  }

  /// Notifikasi Pengingat Tagihan Belum Lunas
  Future<void> tampilkanPengingatTagihan({
    required String judul,
    required int nominal,
    required String namaPenerima,
  }) async {
    final nominalStr = formatRupiah(nominal);
    await tampilkanNotifikasi(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Pengingat Tagihan: $judul',
      body:
          'Kamu memiliki tagihan $nominalStr kepada $namaPenerima yang belum diselesaikan. Yuk bayar sekarang!',
      payload: 'tagihan',
    );
  }

  /// Notifikasi Bukti Transfer Masuk untuk Bendahara / Penerima
  Future<void> tampilkanNotifikasiBuktiMasuk({
    required String namaPengirim,
    required String judulTagihan,
    required int nominal,
  }) async {
    final nominalStr = formatRupiah(nominal);
    await tampilkanNotifikasi(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Bukti Transfer Masuk',
      body:
          '$namaPengirim baru saja mengunggah bukti bayar $judulTagihan ($nominalStr). Buka untuk konfirmasi.',
      payload: 'konfirmasi',
    );
  }

  /// Notifikasi Hasil Verifikasi Pembayaran (Lunas / Ditolak)
  Future<void> tampilkanNotifikasiVerifikasi({
    required String namaAnggota,
    required String judulTagihan,
    required int nominal,
    required bool diterima,
  }) async {
    final nominalStr = formatRupiah(nominal);
    await tampilkanNotifikasi(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: diterima ? 'Pembayaran Diterima' : 'Pembayaran Ditolak',
      body: diterima
          ? 'Pembayaran $nominalStr dari $namaAnggota untuk "$judulTagihan" telah dikonfirmasi lunas.'
          : 'Bukti pembayaran dari $namaAnggota untuk "$judulTagihan" ditolak.',
      payload: 'verifikasi',
    );
  }

  /// Cek tagihan jatuh tempo dan tampilkan pengingat jika masuk rentang H- (Poin 24 & 37).
  /// Dibatasi sekali per hari per kombinasi (uid, tagihanId, tanggal) dan melewati tagihan lunas.
  Future<void> periksaJatuhTempoTagihan({
    required List<TagihanKas> daftarTagihan,
    required String myNama,
    required String? myId,
    required String? myUid,
    Set<String>? sudahLunasTagihanIds,
  }) async {
    if (!aktifNotifier.value) return;
    final hHari = ingatkanHariSebelumNotifier.value;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final uidKey =
        (myUid != null && myUid.isNotEmpty) ? myUid : (myId ?? myNama);

    List<String> terkirimHariIni = [];
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      terkirimHariIni = List<String>.from(
          prefs.getStringList(_kPengingatJtTerkirimKey) ?? []);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal membaca riwayat pengingat jatuh tempo: $e');
      }
    }
    bool adaPerubahan = false;

    for (final t in daftarTagihan) {
      if (t.jatuhTempo == null) continue;
      if (sudahLunasTagihanIds != null && sudahLunasTagihanIds.contains(t.id)) {
        continue;
      }
      final jatuhTempoDate =
          DateTime(t.jatuhTempo!.year, t.jatuhTempo!.month, t.jatuhTempo!.day);
      final selisihHari = jatuhTempoDate.difference(today).inDays;

      final isTertagih = (myId != null && t.anggotaDitagihIds.contains(myId)) ||
          (myUid != null && t.anggotaDitagihIds.contains(myUid)) ||
          t.porsiAnggota.containsKey(myId) ||
          t.porsiAnggota.containsKey(myNama);

      if (isTertagih && selisihHari >= 0 && selisihHari <= hHari) {
        final kunci = kunciPengingatJatuhTempo(
          uid: uidKey,
          tagihanId: t.id,
          tanggal: today,
        );
        if (terkirimHariIni.contains(kunci)) continue;

        final porsi = (myId != null ? t.porsiAnggota[myId] : null) ??
            t.porsiAnggota[myNama] ??
            t.porsiPerOrang;
        if (porsi > 0) {
          terkirimHariIni.add(kunci);
          adaPerubahan = true;
          final idNotif = 'jt_${t.id}'.hashCode;
          await tampilkanNotifikasi(
            id: idNotif,
            title: 'Pengingat Jatuh Tempo (H-$selisihHari)',
            body:
                'Tagihan "${t.judul}" sebesar ${formatRupiah(porsi)} jatuh tempo ${selisihHari == 0 ? "hari ini" : "$selisihHari hari lagi"}. Segera bayar ya!',
            payload: 'jatuh_tempo',
          );
        }
      }
    }

    if (adaPerubahan && prefs != null) {
      try {
        final trimmed = terkirimHariIni.length > maxNotifikasiTersimpan
            ? terkirimHariIni
                .sublist(terkirimHariIni.length - maxNotifikasiTersimpan)
            : terkirimHariIni;
        await prefs.setStringList(_kPengingatJtTerkirimKey, trimmed);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Gagal menyimpan riwayat pengingat jatuh tempo: $e');
        }
      }
    }
  }

  /// Batalkan semua notifikasi aktif
  Future<void> batalkanSemua() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('Error batalkanSemua notifikasi: $e');
    }
  }
}

final NotificationService notificationService = NotificationService();
