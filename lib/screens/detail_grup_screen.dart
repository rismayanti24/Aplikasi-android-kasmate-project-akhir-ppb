import 'package:flutter/material.dart';
import '../utils/input_validation.dart';
import 'package:flutter/services.dart';
import '../data/kas_store.dart';
import '../widgets/dialog_setoran.dart';
import 'qr_grup_screen.dart';
import 'buat_tagihan_screen.dart';

class DetailGrupScreen extends StatelessWidget {
  const DetailGrupScreen({super.key});

  static const Color _primaryGreen = Color(0xFF074E3B);
  static const Color _emerald = Color(0xFF10B981);
  static const Color _darkBg = Color(0xFF0F172A);

  void _salinKodeUndangan(BuildContext context, String kode) {
    Clipboard.setData(ClipboardData(text: kode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode undangan "$kode" berhasil disalin ke clipboard!'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: _primaryGreen,
      ),
    );
  }

  void _dialogEditNama(BuildContext context, GrupKas grup) {
    final ctrl = TextEditingController(text: grup.namaGrup);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              Icons.edit_note_rounded,
              color: isDark ? const Color(0xFF34D399) : _primaryGreen,
            ),
            const SizedBox(width: 8),
            const Text(
              'Edit Nama Grup',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nama Grup',
            hintText: 'Contoh: Kas Kos 2B',
            filled: true,
            fillColor:
                isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color:
                    isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final baru = ctrl.text.trim();
              if (baru.isEmpty) return;
              kasStore.editNamaGrup(grup.id, baru);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Nama grup diubah menjadi "$baru"'),
                  backgroundColor: _primaryGreen,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _dialogTambahAnggota(BuildContext context) {
    final namaCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    final waKey = GlobalKey<FormFieldState<String>>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              Icons.person_add_rounded,
              color: isDark ? const Color(0xFF34D399) : _primaryGreen,
            ),
            const SizedBox(width: 8),
            const Text(
              'Tambah Anggota Baru',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nama Anggota',
                hintText: 'Contoh: Ahmad Budi',
                filled: true,
                fillColor:
                    isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: waKey,
              controller: waCtrl,
              keyboardType: TextInputType.phone,
              validator: validasiNomorWhatsApp,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                labelText: 'Nomor WhatsApp (opsional)',
                hintText: '081234567890 / +6281234567890',
                filled: true,
                fillColor:
                    isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final nama = namaCtrl.text.trim();
              if (nama.isEmpty) return;
              if (!waKey.currentState!.validate()) return;
              kasStore.tambahAnggota(
                nama: nama,
                noWa: waCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$nama berhasil ditambahkan ke grup'),
                  backgroundColor: _primaryGreen,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _dialogHapusAnggota(
      BuildContext context, AnggotaKas anggota, String grupNama) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (anggota.tagihan > 0) {
      // Step 4.1 (Poin 28): Dialog proteksi tunggakan
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ada Tunggakan Belum Lunas',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${anggota.nama} masih memiliki kewajiban tagihan di grup $grupNama.',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF450A0A)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF991B1B)
                        : const Color(0xFFFECACA),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sisa Tagihan Belum Dibayar:',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFF991B1B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(anggota.tagihan),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Minta anggota melunasi tagihannya terlebih dahulu sebelum dikeluarkan agar pembukuan kas tetap seimbang.',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          actions: [
            if (anggota.noWa.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  kasStore.kirimTagihanWhatsApp(anggota);
                },
                icon: const Icon(Icons.chat_outlined,
                    size: 16, color: Color(0xFF10B981)),
                label: const Text(
                  'Tagih via WA',
                  style: TextStyle(
                      color: Color(0xFF10B981), fontWeight: FontWeight.w600),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _dialogKonfirmasiHapusPaksa(context, anggota, grupNama);
              },
              child: const Text(
                'Tetap Keluarkan',
                style: TextStyle(color: Color(0xFFDC2626), fontSize: 13),
              ),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.person_remove_rounded, color: Color(0xFFB91C1C)),
            SizedBox(width: 8),
            Expanded(
              child: Text('Keluarkan Anggota dari Grup',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: Text(
          'Yakin ingin mengeluarkan "${anggota.nama}" dari grup $grupNama?',
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = kasStore.hapusAnggota(anggota.id);
              Navigator.pop(ctx);
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${anggota.nama} dikeluarkan dari grup'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Keluarkan'),
          ),
        ],
      ),
    );
  }

  void _dialogKonfirmasiHapusPaksa(
      BuildContext context, AnggotaKas anggota, String grupNama) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.warning_rounded, color: Color(0xFFB91C1C)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Hapus & Ikhlaskan Utang?',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(
          'Jika dikeluarkan sekarang, tunggakan ${formatRupiah(anggota.tagihan)} milik "${anggota.nama}" tidak akan dapat ditagih lagi di aplikasi. Lanjutkan pengeluaran?',
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = kasStore.hapusAnggota(anggota.id, paksa: true);
              Navigator.pop(ctx);
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${anggota.nama} dikeluarkan dari grup'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Keluarkan'),
          ),
        ],
      ),
    );
  }

  void _dialogGantiBendahara(
      BuildContext context, AnggotaKas target, GrupKas grup) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.swap_horiz_rounded, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Expanded(
              child: Text('Serahkan Bendahara?',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: Text(
          'Apakah kamu yakin ingin menyerahkan tanggung jawab bendahara kepada "${target.nama}"?\n\nSetelah ini, peran bendahara akan berpindah dan kamu akan menjadi anggota biasa.',
          style: TextStyle(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              kasStore.gantiBendahara(target.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Peran bendahara berhasil diserahkan kepada ${target.nama}'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Serahkan'),
          ),
        ],
      ),
    );
  }

  void _dialogPilihBendaharaBaru(BuildContext context, GrupKas grup) {
    final kandidat = grup.anggota.where((a) {
      final isAnggotaBendahara =
          a.nama.toLowerCase() == grup.bendahara.toLowerCase() ||
              (grup.bendaharaUid != null && a.uid == grup.bendaharaUid);
      return !isAnggotaBendahara;
    }).toList();

    if (kandidat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada anggota lain untuk dijadikan bendahara.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Bendahara Baru',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih anggota yang akan menggantikan peran bendahara di grup ini:',
              style: TextStyle(
                fontSize: 13,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 16),
            ...kandidat.map(
              (a) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: a.avatarColor,
                  child: Text(
                    a.nama.isNotEmpty ? a.nama[0].toUpperCase() : '?',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                ),
                title: Text(a.nama,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(a.noWa.isNotEmpty ? a.noWa : 'Tanpa no. WA',
                    style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                onTap: () {
                  Navigator.pop(ctx);
                  _dialogGantiBendahara(context, a, grup);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _dialogHapusGrup(BuildContext context, GrupKas grup) {
    if (kasStore.daftarGrup.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Tidak bisa menghapus satu-satunya grup yang kamu miliki!'),
          backgroundColor: Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFB91C1C)),
            SizedBox(width: 8),
            Text('Hapus Grup?'),
          ],
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus grup "${grup.namaGrup}"?\n\nSemua data kas, catatan tagihan, dan riwayat di grup ini akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = kasStore.hapusGrup(grup.id);
              Navigator.pop(ctx);
              if (ok) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Grup "${grup.namaGrup}" berhasil dihapus'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }

  void _dialogKeluarGrup(BuildContext context, GrupKas grup) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (kasStore.isBendahara(grup) && grup.anggota.length > 1) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFFDC2626)),
              SizedBox(width: 8),
              Text('Tidak Bisa Keluar',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          content: Text(
            'Kamu adalah bendahara grup ini. Silakan serahkan peran bendahara ke anggota lain terlebih dahulu sebelum keluar.',
            style: TextStyle(
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _dialogPilihBendaharaBaru(context, grup);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('Serahkan Bendahara'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFB91C1C)),
            SizedBox(width: 8),
            Text('Keluar dari Grup?'),
          ],
        ),
        content: Text(
          'Apakah kamu yakin ingin keluar dari "${grup.namaGrup}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await kasStore.keluarDariGrup(grup.id);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Kamu telah keluar dari ${grup.namaGrup}'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderCol =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : _darkBg;
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final accentGreen = isDark ? const Color(0xFF34D399) : _primaryGreen;

    return ValueListenableBuilder<KasRootState>(
      valueListenable: kasStore,
      builder: (context, rootState, _) {
        final grup = rootState.grupAktif;
        final isBendahara = kasStore.isBendahara(grup);
        final isKasResmi = grup.tipeGrup == 'kasResmi';

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            backgroundColor: scaffoldBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderCol),
                  ),
                  child: Icon(Icons.arrow_back_rounded,
                      color: textPrimary, size: 20),
                ),
              ),
            ),
            title: Text(
              'Detail Grup',
              style: TextStyle(
                color: textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QrGrupScreen(grup: grup),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderCol),
                    ),
                    child: Icon(Icons.qr_code_2_rounded,
                        size: 20, color: textPrimary),
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==================== HEADER CARD (FINTECH STYLE) ====================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF064E3B),
                        Color(0xFF047857),
                        Color(0xFF0F766E)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF064E3B).withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isKasResmi
                                        ? Icons.account_balance_rounded
                                        : Icons.splitscreen_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isKasResmi ? 'Kas Resmi' : 'Patungan',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () => _salinKodeUndangan(
                                  context, grup.kodeUndangan),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.key_rounded,
                                        size: 12, color: Colors.white70),
                                    const SizedBox(width: 4),
                                    Text(
                                      grup.kodeUndangan,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.copy_rounded,
                                        size: 12, color: Colors.white),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        grup.namaGrup,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isKasResmi
                            ? 'Total Saldo Kas Grup'
                            : 'Total Tagihan Patungan',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatRupiah(
                            isKasResmi ? grup.saldo : grup.pengeluaran),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.star_rounded,
                                      size: 14, color: Color(0xFFFDE047)),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Bendahara: ${grup.bendahara}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${grup.anggota.length} Anggota',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ==================== CIRCULAR QUICK ACTION ROW ====================
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildQuickActionCircle(
                        icon: Icons.copy_rounded,
                        label: 'Salin Kode',
                        onTap: () =>
                            _salinKodeUndangan(context, grup.kodeUndangan),
                      ),
                    ),
                    Expanded(
                      child: _buildQuickActionCircle(
                        icon: Icons.qr_code_2_rounded,
                        label: 'Kode QR',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QrGrupScreen(grup: grup),
                            ),
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildQuickActionCircle(
                        icon: Icons.share_rounded,
                        label: 'Kirim WA',
                        onTap: () => kasStore.bagikanUndanganGrupWhatsApp(grup),
                      ),
                    ),
                    if (isKasResmi && isBendahara)
                      Expanded(
                        child: _buildQuickActionCircle(
                          icon: Icons.add_card_rounded,
                          label: 'Setor Kas',
                          onTap: () => tampilkanDialogSetoran(context, grup),
                        ),
                      )
                    else if (!isKasResmi)
                      Expanded(
                        child: _buildQuickActionCircle(
                          icon: Icons.receipt_long_rounded,
                          label: 'Split Bill',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const BuatTagihanScreen()),
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 26),

                // ==================== DAFTAR ANGGOTA (YOUR FRIENDS STYLE) ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF064E3B)
                                  : const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.people_alt_rounded,
                                size: 16, color: accentGreen),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Anggota Grup (${grup.anggota.length})',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _dialogTambahAnggota(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark
                              ? accentGreen.withValues(alpha: 0.14)
                              : _primaryGreen.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded,
                                size: 16, color: accentGreen),
                            const SizedBox(width: 4),
                            Text(
                              'Tambah',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Daftar Anggota Cards
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: grup.anggota.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final anggota = grup.anggota[index];
                    final isCurrent = anggota.nama.toLowerCase() ==
                        kasStore.currentUserNama.toLowerCase();
                    final isAnggotaBendahara = anggota.nama.toLowerCase() ==
                            grup.bendahara.toLowerCase() ||
                        (grup.bendaharaUid != null &&
                            anggota.uid == grup.bendaharaUid);
                    final isMenunggu = anggota.status == StatusBayar.menunggu;
                    final isLunas = anggota.status == StatusBayar.lunas;
                    final tagihanEfektif = kasStore.tagihanEfektif(anggota);
                    final isAdaTagihan = tagihanEfektif > 0;
                    final isBebas = !isLunas && !isMenunggu && !isAdaTagihan;

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderCol),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // Avatar with ring & initials
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: anggota.avatarColor,
                                    child: Text(
                                      anggota.nama.isNotEmpty
                                          ? anggota.nama[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: Color(0xFF1E293B),
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (!isBebas)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 15,
                                        height: 15,
                                        decoration: BoxDecoration(
                                          color: isLunas
                                              ? _emerald
                                              : (isMenunggu
                                                  ? const Color(0xFFF59E0B)
                                                  : const Color(0xFFDC2626)),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: cardBg, width: 2),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            isLunas
                                                ? Icons.check
                                                : (isMenunggu
                                                    ? Icons
                                                        .hourglass_top_rounded
                                                    : Icons
                                                        .priority_high_rounded),
                                            size: isMenunggu ? 8 : 9,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              // Nama & Badges
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          anggota.nama,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: textPrimary,
                                          ),
                                        ),
                                        if (isAnggotaBendahara)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? const Color(0xFF451A03)
                                                  : const Color(0xFFFEF3C7),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.star_rounded,
                                                  size: 10,
                                                  color: isDark
                                                      ? const Color(0xFFFCD34D)
                                                      : const Color(0xFFB45309),
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  'Bendahara',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: isDark
                                                        ? const Color(
                                                            0xFFFCD34D)
                                                        : const Color(
                                                            0xFFB45309),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (isCurrent && !isAnggotaBendahara)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? const Color(0xFF064E3B)
                                                  : const Color(0xFFDCFCE7),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Kamu',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? const Color(0xFF6EE7B7)
                                                    : const Color(0xFF15803D),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      anggota.noWa.isNotEmpty
                                          ? anggota.noWa
                                          : 'Tanpa nomor WhatsApp',
                                      style: TextStyle(
                                          fontSize: 12, color: textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isLunas
                                        ? (isDark
                                            ? const Color(0xFF064E3B)
                                            : const Color(0xFFDCFCE7))
                                        : (isMenunggu
                                            ? (isDark
                                                ? const Color(0xFF451A03)
                                                : const Color(0xFFFEF3C7))
                                            : (isAdaTagihan
                                                ? (isDark
                                                    ? const Color(0xFF450A0A)
                                                    : const Color(0xFFFEE2E2))
                                                : (isDark
                                                    ? const Color(0xFF334155)
                                                    : const Color(
                                                        0xFFF1F5F9)))),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isLunas
                                        ? 'Lunas'
                                        : (isMenunggu
                                            ? 'Menunggu'
                                            : (isAdaTagihan
                                                ? formatRupiah(tagihanEfektif)
                                                : 'Bebas')),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isLunas
                                          ? (isDark
                                              ? const Color(0xFF6EE7B7)
                                              : const Color(0xFF15803D))
                                          : (isMenunggu
                                              ? (isDark
                                                  ? const Color(0xFFFCD34D)
                                                  : const Color(0xFFB45309))
                                              : (isAdaTagihan
                                                  ? (isDark
                                                      ? const Color(0xFFFCA5A5)
                                                      : const Color(0xFFB91C1C))
                                                  : textMuted)),
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isAdaTagihan && anggota.noWa.isNotEmpty)
                                      InkWell(
                                        onTap: () => kasStore
                                            .kirimTagihanWhatsApp(anggota),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 4),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                  Icons
                                                      .chat_bubble_outline_rounded,
                                                  size: 12,
                                                  color: accentGreen),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Tagih WA',
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: accentGreen),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    if (isBendahara && !isAnggotaBendahara) ...[
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Serahkan Bendahara',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(4),
                                        icon: const Icon(
                                            Icons.swap_horiz_rounded,
                                            size: 20,
                                            color: Color(0xFF2563EB)),
                                        onPressed: () => _dialogGantiBendahara(
                                            context, anggota, grup),
                                      ),
                                      IconButton(
                                        tooltip: 'Keluarkan Anggota dari Grup',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(4),
                                        icon: const Icon(
                                            Icons.remove_circle_outline_rounded,
                                            size: 18,
                                            color: Color(0xFF94A3B8)),
                                        onPressed: () => _dialogHapusAnggota(
                                            context, anggota, grup.namaGrup),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 28),

                // ==================== PENGATURAN & AKSI GRUP ====================
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pengaturan Grup',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        if (isBendahara) ...[
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E3A8A)
                                    : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.swap_horiz_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFF93C5FD)
                                    : const Color(0xFF2563EB),
                              ),
                            ),
                            title: Text(
                              'Serahkan Peran Bendahara',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary),
                            ),
                            subtitle: Text(
                              'Pilih anggota lain untuk menggantikanmu sebagai bendahara',
                              style: TextStyle(fontSize: 12, color: textMuted),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded,
                                color: Color(0xFF94A3B8)),
                            onTap: () =>
                                _dialogPilihBendaharaBaru(context, grup),
                          ),
                          Divider(
                              height: 1,
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9)),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF451A03)
                                    : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFFFCD34D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                            title: Text(
                              'Edit Nama Grup',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary),
                            ),
                            subtitle: Text(
                              'Ubah nama grup yang ditampilkan ke anggota',
                              style: TextStyle(fontSize: 12, color: textMuted),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded,
                                color: Color(0xFF94A3B8)),
                            onTap: () => _dialogEditNama(context, grup),
                          ),
                          Divider(
                              height: 1,
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9)),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF450A0A)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.delete_forever_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            title: Text(
                              'Hapus Grup',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            subtitle: Text(
                              'Hapus permanen grup ini dan semua catatannya',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFFF87171)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: isDark
                                  ? const Color(0xFFF87171)
                                  : const Color(0xFFEF4444),
                            ),
                            onTap: () => _dialogHapusGrup(context, grup),
                          ),
                          Divider(
                              height: 1,
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9)),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF450A0A)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.logout_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            title: Text(
                              'Keluar dari Grup',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            subtitle: Text(
                              'Serahkan peran bendahara dulu jika ada anggota lain',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFFF87171)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: isDark
                                  ? const Color(0xFFF87171)
                                  : const Color(0xFFEF4444),
                            ),
                            onTap: () => _dialogKeluarGrup(context, grup),
                          ),
                        ] else ...[
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF450A0A)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.logout_rounded,
                                size: 18,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            title: Text(
                              'Keluar dari Grup',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFFB91C1C),
                              ),
                            ),
                            subtitle: Text(
                              'Kamu tidak lagi menjadi anggota grup ini',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFFF87171)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: isDark
                                  ? const Color(0xFFF87171)
                                  : const Color(0xFFEF4444),
                            ),
                            onTap: () => _dialogKeluarGrup(context, grup),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 36),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActionCircle({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Column(
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: isDark ? const Color(0xFF34D399) : _primaryGreen,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
          ],
        );
      },
    );
  }
}
