import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/input_validation.dart';
import '../data/kas_store.dart';
import '../data/profil_store.dart';
import '../models/pengguna.dart';
import '../models/tagihan.dart';
import '../utils/skor_kedisiplinan.dart';
import '../widgets/skor_badge.dart';
import 'gabung_grup_screen.dart';
import 'riwayat_screen.dart';
import 'export_laporan_screen.dart';
import 'login_screen.dart';
import 'pengaturan_screen.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  static const Map<String, int> _bulanIndonesia = {
    'jan': 1,
    'januari': 1,
    'feb': 2,
    'februari': 2,
    'mar': 3,
    'maret': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'jul': 7,
    'juli': 7,
    'agu': 8,
    'agt': 8,
    'ags': 8,
    'agustus': 8,
    'aug': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'okt': 10,
    'oktober': 10,
    'oct': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'desember': 12,
    'dec': 12,
  };

  DateTime? _parseTanggalIndonesia(String raw) {
    final teks = raw.trim();
    if (teks.isEmpty) return null;

    final iso = DateTime.tryParse(teks);
    if (iso != null) return iso;

    final tanggalBagian = teks.split(',').first.trim();
    final parts = tanggalBagian.split(RegExp(r'\s+'));
    if (parts.length < 3) return null;

    final hari = int.tryParse(parts[0]);
    final bulan = _bulanIndonesia[parts[1].toLowerCase()];
    final tahun = int.tryParse(parts[2]);

    if (hari == null || bulan == null || tahun == null) return null;
    if (hari < 1 || hari > 31 || tahun < 1900) return null;

    final hasil = DateTime(tahun, bulan, hari);
    if (hasil.year != tahun || hasil.month != bulan || hasil.day != hari) {
      return null;
    }
    return hasil;
  }

  String _normalisasiWa(String raw) {
    final bersih = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (bersih.startsWith('0')) return '62${bersih.substring(1)}';
    if (!bersih.startsWith('62') && bersih.isNotEmpty) return '62$bersih';
    return bersih;
  }

  AnggotaKas? _cariUserDiGrup(GrupKas grup, Pengguna profil) {
    final myUid = kasStore.currentUserUid;
    if (myUid.isNotEmpty) {
      for (final a in grup.anggota) {
        if ((a.uid != null && a.uid == myUid) || a.id == myUid) {
          return a;
        }
      }
      return null;
    }

    final myWa = _normalisasiWa(profil.noWa);
    if (myWa.isNotEmpty) {
      final cocokWa = grup.anggota
          .where((a) => a.noWa.isNotEmpty && _normalisasiWa(a.noWa) == myWa)
          .toList();
      if (cocokWa.length == 1) {
        return cocokWa.first;
      }
    }

    final myNama = profil.nama.trim().toLowerCase();
    if (myNama.isNotEmpty && myNama != 'pengguna') {
      final cocokNama = grup.anggota
          .where((a) => a.nama.trim().toLowerCase() == myNama)
          .toList();
      if (cocokNama.length == 1) {
        return cocokNama.first;
      }
    }
    return null;
  }

  List<Tagihan> _kumpulkanTagihanDinilai(
    KasRootState rootState,
    Pengguna profil,
  ) {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final hasil = <Tagihan>[];

    for (final grup in rootState.daftarGrup) {
      final me = _cariUserDiGrup(grup, profil);
      if (me == null) continue;

      final namaMeLower = me.nama.trim().toLowerCase();
      final namaUnikDiGrup = grup.anggota
              .where((a) => a.nama.trim().toLowerCase() == namaMeLower)
              .length ==
          1;

      for (final t in grup.daftarTagihan) {
        if (t.jatuhTempo == null) continue;
        if (t.sumberDana == 'Kas grup') continue;
        if (t.sumberDana == 'Dana pribadi' &&
            (t.penerimaId == me.id ||
                (me.uid != null &&
                    me.uid!.isNotEmpty &&
                    t.penerimaId == me.uid))) {
          continue;
        }

        final porsi = t.porsiUntuk(me.id);
        if (porsi <= 0) continue;

        final judulLower = t.judul.trim().toLowerCase();
        final judulUnikDiGrup = grup.daftarTagihan
                .where((x) => x.judul.trim().toLowerCase() == judulLower)
                .length ==
            1;

        final riwayatCocok = grup.daftarRiwayatPembayaran.where((r) {
          if (r.status.trim().toLowerCase() != 'lunas') return false;
          if (r.judulTagihan.trim().toLowerCase() != judulLower) return false;

          final cocokIdDiBukti =
              (me.id.isNotEmpty && r.buktiPath.contains(me.id)) ||
                  (me.uid != null &&
                      me.uid!.isNotEmpty &&
                      r.buktiPath.contains(me.uid!));
          if (cocokIdDiBukti) return true;

          return namaUnikDiGrup &&
              r.namaAnggota.trim().toLowerCase() == namaMeLower;
        }).toList();

        final ditandaiLunasDiTagihan = t.anggotaLunasIds.contains(me.id) ||
            (me.uid != null &&
                me.uid!.isNotEmpty &&
                t.anggotaLunasIds.contains(me.uid!));

        if (ditandaiLunasDiTagihan || riwayatCocok.isNotEmpty) {
          if (!judulUnikDiGrup || riwayatCocok.length != 1) {
            continue;
          }
          final tanggalBayar = _parseTanggalIndonesia(riwayatCocok.first.waktu);
          if (tanggalBayar == null) {
            continue;
          }
          hasil.add(
            Tagihan(
              id: '${t.id}_${me.id}',
              pengeluaranId: t.id,
              memberId: me.id,
              penerimaId: t.penerimaId,
              jumlah: porsi,
              status: 'lunas',
              jatuhTempo: t.jatuhTempo!,
              tanggalBayar: tanggalBayar,
            ),
          );
          continue;
        }

        // Status 'belum' hanya dinilai jika hari ini sudah melewati jatuh tempo.
        final tglJatuhTempo = DateTime(
          t.jatuhTempo!.year,
          t.jatuhTempo!.month,
          t.jatuhTempo!.day,
        );
        if (!hariIni.isAfter(tglJatuhTempo)) {
          continue;
        }

        hasil.add(
          Tagihan(
            id: '${t.id}_${me.id}',
            pengeluaranId: t.id,
            memberId: me.id,
            penerimaId: t.penerimaId,
            jumlah: porsi,
            status: 'belum',
            jatuhTempo: t.jatuhTempo!,
          ),
        );
      }
    }

    return hasil;
  }

  void _bukaFormEditProfil(BuildContext context) {
    final profil = profilNotifier.value;
    final emailUser = authService.currentUser?.email ?? 'Tidak terhubung';
    final namaCtrl = TextEditingController(text: profil.nama);
    final waCtrl = TextEditingController(text: profil.noWa);
    final bankCtrl = TextEditingController(text: profil.bank);
    final rekCtrl = TextEditingController(text: profil.noRekening);
    final formKey = GlobalKey<FormState>();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final readOnlyFill =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final readOnlyBorder =
        isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Profil & Rekening',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                readOnly: true,
                controller: TextEditingController(text: emailUser),
                decoration: InputDecoration(
                  labelText: 'Email Akun (Tertaut)',
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                  filled: true,
                  fillColor: readOnlyFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: readOnlyBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: namaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama lengkap',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                validator: validasiNomorWhatsApp,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'No WhatsApp (opsional)',
                  hintText: '081234567890 atau +6281234567890',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bankCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bank',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: rekCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: validasiNomorRekening,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(
                  labelText: 'No Rekening',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final uid = profil.id.isNotEmpty
                      ? profil.id
                      : (authService.currentUser?.uid ?? '');
                  final penggunaBaru = Pengguna(
                    id: uid,
                    nama: namaCtrl.text.trim(),
                    noWa: waCtrl.text.trim(),
                    bank: bankCtrl.text.trim(),
                    noRekening: rekCtrl.text.trim(),
                  );

                  // 1. Simpan ke local state
                  simpanProfil(penggunaBaru);

                  // 2. Simpan ke Firestore users collection
                  await firestoreService.simpanProfilUser(penggunaBaru);

                  // 3. Update nama, no WA, bank & no rekening di semua grup kas yang diikuti
                  await kasStore.perbaruiProfilAnggotaDiSemuaGrup(
                    uid: penggunaBaru.id,
                    namaBaru: penggunaBaru.nama,
                    noWaBaru: penggunaBaru.noWa,
                    bankBaru: penggunaBaru.bank,
                    noRekeningBaru: penggunaBaru.noRekening,
                  );

                  if (context.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Profil dan nama grup berhasil diperbarui!',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF074E3B),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Pengguna>(
      valueListenable: profilNotifier,
      builder: (context, profil, _) {
        return ValueListenableBuilder<KasRootState>(
          valueListenable: kasStore,
          builder: (context, rootState, _) {
            final state = rootState.grupAktif;
            final namaTampil =
                profil.nama.isEmpty ? 'Pengguna KasMate' : profil.nama;
            final tagihanDinilai = _kumpulkanTagihanDinilai(rootState, profil);
            final adaDataSkor = tagihanDinilai.isNotEmpty;
            final skorKedisiplinan =
                adaDataSkor ? hitungSkorKedisiplinan(tagihanDinilai) : 0;

            final isDark = Theme.of(context).brightness == Brightness.dark;
            final bgColor =
                isDark ? const Color(0xFF0F172A) : const Color(0xFFFAFAFA);
            final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
            final borderColor =
                isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
            final titleColor =
                isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
            final mutedColor =
                isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
            final badgeBg =
                isDark ? const Color(0xFF064E3B) : const Color(0xFFDCFCE7);
            final badgeText =
                isDark ? const Color(0xFF6EE7B7) : const Color(0xFF15803D);

            return Scaffold(
              backgroundColor: bgColor,
              appBar: AppBar(
                backgroundColor: bgColor,
                elevation: 0,
                scrolledUnderElevation: 0,
                title: Text(
                  'Profil Saya',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Pengaturan',
                    icon: Icon(
                      Icons.settings_outlined,
                      color: titleColor,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PengaturanScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: const Color(0xFFDBEAFE),
                              child: Text(
                                namaTampil[0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D4ED8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              namaTampil,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  state.namaGrup,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: mutedColor,
                                  ),
                                ),
                                if (kasStore.isBendahara(state)) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Bendahara',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: badgeText,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Skor Kedisiplinan',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: titleColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    adaDataSkor
                                        ? '${tagihanDinilai.length} tagihan dinilai'
                                        : 'Ketepatan pembayaran tagihan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (adaDataSkor)
                              SkorBadge(skor: skorKedisiplinan)
                            else
                              Text(
                                'Belum ada data',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: mutedColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Riwayat & Laporan',
                        style: TextStyle(
                          fontSize: 13,
                          color: mutedColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          children: [
                            _buildMenuTile(
                              context,
                              title:
                                  'Riwayat pembayaran (${state.daftarRiwayatPembayaran.length})',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const RiwayatScreen(initialTab: 0),
                                  ),
                                );
                              },
                            ),
                            Divider(color: borderColor, height: 1),
                            _buildMenuTile(
                              context,
                              title:
                                  'Riwayat pengeluaran (${state.daftarTagihan.length})',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const RiwayatScreen(initialTab: 1),
                                  ),
                                );
                              },
                            ),
                            Divider(color: borderColor, height: 1),
                            _buildMenuTile(
                              context,
                              title: 'Export laporan (.CSV)',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ExportLaporanScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Akun & Grup',
                        style: TextStyle(
                          fontSize: 13,
                          color: mutedColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          children: [
                            _buildMenuTile(
                              context,
                              title: 'Edit profil & rekening',
                              onTap: () => _bukaFormEditProfil(context),
                            ),
                            Divider(color: borderColor, height: 1),
                            _buildMenuTile(
                              context,
                              title: 'Gabung grup lain',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const GabungGrupScreen(),
                                  ),
                                );
                              },
                            ),
                            Divider(color: borderColor, height: 1),
                            _buildMenuTile(
                              context,
                              title: 'Pengaturan aplikasi',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PengaturanScreen(),
                                  ),
                                );
                              },
                            ),
                            Divider(color: borderColor, height: 1),
                            _buildMenuTile(
                              context,
                              title: 'Logout',
                              isDestructive: true,
                              onTap: () async {
                                await authService.logout();
                                kasStore.resetState();
                                resetProfil();
                                if (context.mounted) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                    (route) => false,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalColor =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
    final destructiveColor =
        isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isDestructive ? destructiveColor : normalColor,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF9CA3AF),
        size: 20,
      ),
    );
  }
}
