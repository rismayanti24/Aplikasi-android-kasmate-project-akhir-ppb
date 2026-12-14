import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/kas_store.dart';
import '../services/firestore_service.dart';
import '../widgets/success_dialog.dart';

class KonfirmasiPembayaranScreen extends StatelessWidget {
  final bool showBackButton;
  const KonfirmasiPembayaranScreen({super.key, this.showBackButton = true});

  Widget _buildPlaceholder(String namaFile, {double? height}) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final mutedCol =
            isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
        return Container(
          height: height ?? 165,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 36,
                color: mutedCol,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  namaFile.isEmpty ? 'Bukti transfer' : namaFile,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: mutedCol,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBuktiWidget(
    String grupId,
    String buktiPath,
    String namaFile, {
    double? height,
    BoxFit fit = BoxFit.contain,
  }) {
    if (buktiPath.isEmpty) {
      return _buildPlaceholder(namaFile, height: height);
    }

    // 1. Jika tersimpan di subkoleksi (ID bkt_...)
    if (buktiPath.startsWith('bkt_')) {
      final cached = firestoreService.getBuktiFromCache(grupId, buktiPath);
      if (cached != null && cached.isNotEmpty) {
        try {
          final bytes = base64Decode(cached);
          return Image.memory(
            bytes,
            fit: fit,
            width: double.infinity,
            height: height,
          );
        } catch (_) {}
      }
      return FutureBuilder<String?>(
        future: firestoreService.getBuktiTransfer(
          grupId: grupId,
          buktiId: buktiPath,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Container(
              height: height ?? 165,
              width: double.infinity,
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF3F4F6),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF00B074),
                ),
              ),
            );
          }
          final b64 = snapshot.data;
          if (b64 != null && b64.isNotEmpty) {
            try {
              final bytes = base64Decode(b64);
              return Image.memory(
                bytes,
                fit: fit,
                width: double.infinity,
                height: height,
              );
            } catch (_) {}
          }
          return _buildPlaceholder(namaFile, height: height);
        },
      );
    }

    // 2. Jika base64 data URI
    if (buktiPath.startsWith('data:image')) {
      try {
        final base64Str = buktiPath.split(',').last;
        return Image.memory(
          base64Decode(base64Str),
          fit: fit,
          width: double.infinity,
          height: height,
        );
      } catch (_) {}
    }

    // 3. Jika URL jaringan
    if (buktiPath.startsWith('http://') || buktiPath.startsWith('https://')) {
      return Image.network(
        buktiPath,
        fit: fit,
        width: double.infinity,
        height: height,
        errorBuilder: (_, __, ___) =>
            _buildPlaceholder(namaFile, height: height),
      );
    }

    // 4. Jika file lokal di perangkat
    if (!kIsWeb) {
      try {
        final file = File(buktiPath);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: fit,
            width: double.infinity,
            height: height,
          );
        }
      } catch (_) {}
    }

    // 5. Fallback jika base64 polos langsung
    if (!buktiPath.startsWith('/') && !buktiPath.contains(':\\')) {
      try {
        final bytes = base64Decode(buktiPath);
        return Image.memory(
          bytes,
          fit: fit,
          width: double.infinity,
          height: height,
        );
      } catch (_) {}
    }

    return _buildPlaceholder(namaFile, height: height);
  }

  void _lihatBuktiFull(
      BuildContext context, KonfirmasiItem item, String grupId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Bukti Transfer - ${item.namaAnggota}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildBuktiWidget(
                  grupId,
                  item.buktiPath,
                  item.namaFileBukti,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFFAFAFA);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderCol =
        isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
    final textPrimary =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);

    return ValueListenableBuilder<KasRootState>(
      valueListenable: kasStore,
      builder: (context, rootState, _) {
        final antrean = rootState.grupAktif.daftarKonfirmasi;

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            backgroundColor: scaffoldBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            automaticallyImplyLeading: showBackButton,
            iconTheme: IconThemeData(color: textPrimary),
            title: Text(
              'Konfirmasi pembayaran',
              style: TextStyle(
                color: textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: SafeArea(
            child: antrean.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 48,
                          color: Color(0xFF9CA3AF),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tidak ada pembayaran yang menunggu konfirmasi',
                          style: TextStyle(
                            fontSize: 14,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    itemCount: antrean.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = antrean[index];
                      return Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isDark
                                      ? const Color(0xFF1E3A8A)
                                      : const Color(0xFFDBEAFE),
                                  child: Text(
                                    item.namaAnggota[0].toUpperCase(),
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF93C5FD)
                                          : const Color(0xFF1D4ED8),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.namaAnggota,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatRupiah(item.nominal)} • ${item.judulTagihan}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Preview Bukti Transfer Asli (Bisa diklik untuk zoom)
                            GestureDetector(
                              onTap: () => _lihatBuktiFull(
                                context,
                                item,
                                rootState.grupAktif.id,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    _buildBuktiWidget(
                                      rootState.grupAktif.id,
                                      item.buktiPath,
                                      item.namaFileBukti,
                                      height: 165,
                                      fit: BoxFit.cover,
                                    ),
                                    Container(
                                      margin: const EdgeInsets.all(8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Ketuk untuk perbesar',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildMetaRow(
                              'Nominal diunggah',
                              formatRupiah(item.nominal),
                            ),
                            const SizedBox(height: 8),
                            _buildMetaRow('Waktu unggah', item.waktuUnggah),
                            const SizedBox(height: 18),
                            if (kasStore.bisaVerifikasiKonfirmasi(item))
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        kasStore.verifikasiPembayaran(
                                          item.id,
                                          diterima: false,
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Pembayaran ${item.namaAnggota} ditolak & dicatat di riwayat',
                                            ),
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize:
                                            const Size(double.infinity, 46),
                                        foregroundColor: isDark
                                            ? const Color(0xFFFCA5A5)
                                            : const Color(0xFFB91C1C),
                                        side: BorderSide(
                                          color: isDark
                                              ? const Color(0xFF991B1B)
                                              : const Color(0xFFFECACA),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text(
                                        'Tolak',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () {
                                        kasStore.verifikasiPembayaran(
                                          item.id,
                                          diterima: true,
                                        );
                                        KasSuccessDialog.show(
                                          context,
                                          title: 'Pembayaran Lunas!',
                                          message: item.sumberDana ==
                                                  'Dana pribadi'
                                              ? '${item.namaAnggota} dikonfirmasi LUNAS! Pembayaran talangan pribadi telah diterima.'
                                              : '${item.namaAnggota} dikonfirmasi LUNAS! Saldo kas bertambah.',
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF074E3B),
                                        foregroundColor: Colors.white,
                                        minimumSize:
                                            const Size(double.infinity, 46),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text(
                                        'Konfirmasi lunas',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF451A03)
                                      : const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF92400E)
                                        : const Color(0xFFFED7AA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.hourglass_top_rounded,
                                      size: 20,
                                      color: isDark
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFFEA580C),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Menunggu verifikasi oleh ${item.namaPenerima?.isNotEmpty == true ? item.namaPenerima : 'Bendahara'}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? const Color(0xFFFDE68A)
                                              : const Color(0xFFEA580C),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color:
                    isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827),
              ),
            ),
          ],
        );
      },
    );
  }
}
