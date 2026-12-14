import 'scan_struk_screen.dart';
import '../utils/hitung_tagihan.dart';
import 'package:flutter/material.dart';
import '../data/kas_store.dart';
import '../utils/format.dart' show CurrencyInputFormatter, parseNominal;
import 'buat_grup_screen.dart';

class BuatTagihanScreen extends StatefulWidget {
  const BuatTagihanScreen({super.key});

  @override
  State<BuatTagihanScreen> createState() => _BuatTagihanScreenState();
}

class _BuatTagihanScreenState extends State<BuatTagihanScreen> {
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _namaItemController = TextEditingController();
  final TextEditingController _hargaItemController = TextEditingController();
  final _pajakPersenController = TextEditingController(text: '10');
  final _diskonController = TextEditingController();
  final _biayaLayananController = TextEditingController();
  final _penyesuaianKey = GlobalKey<FormState>();

  int _sumberDanaIndex = 0;
  int _bagiKeIndex = 0;
  String? _penalangiId;
  bool _pakaiPajak = false;
  DateTime _jatuhTempo = DateTime.now().add(const Duration(days: 7));

  String _namaBulan(int month) {
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    if (month >= 1 && month <= 12) return bulan[month - 1];
    return '';
  }

  final List<ItemBelanja> _items = [];
  final Set<String> _anggotaTerpilih = {};
  final Map<String, TextEditingController> _customNominalControllers = {};

  static const Color _primaryGreen = Color(0xFF074E3B);

  @override
  void initState() {
    super.initState();
    final grup = kasStore.grupAktif;
    if (grup.tipeGrup == 'patungan') {
      _sumberDanaIndex = 1;
    }
    for (final a in grup.anggota) {
      _anggotaTerpilih.add(a.id);
    }
    final me = kasStore.currentAnggota;
    final myUid = kasStore.currentUserUid;
    final matchingAnggota = me ??
        grup.anggota.cast<AnggotaKas?>().firstWhere(
              (a) =>
                  a != null &&
                  ((myUid.isNotEmpty && (a.uid == myUid || a.id == myUid)) ||
                      (kasStore.currentUserNama != 'Pengguna' &&
                          a.nama.toLowerCase() ==
                              kasStore.currentUserNama.toLowerCase())),
              orElse: () => null,
            );
    _penalangiId = matchingAnggota?.id ??
        (grup.anggota.isNotEmpty ? grup.anggota.first.id : null);
  }

  @override
  void dispose() {
    _judulController.dispose();
    _namaItemController.dispose();
    _hargaItemController.dispose();
    _pajakPersenController.dispose();
    _diskonController.dispose();
    _biayaLayananController.dispose();
    for (final ctrl in _customNominalControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _customControllerFor(String anggotaId) {
    return _customNominalControllers.putIfAbsent(
      anggotaId,
      () => TextEditingController(),
    );
  }

  Map<String, int> _customPorsiDariInput(List<AnggotaKas> anggotaBagi) {
    final hasil = <String, int>{};
    for (final anggota in anggotaBagi) {
      final ctrl = _customNominalControllers[anggota.id];
      hasil[anggota.id] = ctrl == null ? 0 : _parseHarga(ctrl.text);
    }
    return hasil;
  }

  int _totalCustomDariInput(List<AnggotaKas> anggotaBagi) {
    return _customPorsiDariInput(anggotaBagi)
        .values
        .fold<int>(0, (sum, v) => sum + v);
  }

  void _bersihkanNominalPenalang() {
    if (_sumberDanaIndex == 1 && _penalangiId != null) {
      _customNominalControllers[_penalangiId!]?.clear();
    }
  }

  int _parseHarga(String text) {
    return parseNominal(text);
  }

  List<AnggotaKas> _anggotaUntukDibagi(GrupKas grup) {
    if (_sumberDanaIndex == 1 && _penalangiId != null) {
      return grup.anggota.where((a) => a.id != _penalangiId).toList();
    }
    return grup.anggota;
  }

  List<String> _targetIdsUntukBagi(GrupKas grup) {
    final kandidat = _anggotaUntukDibagi(grup);
    if (_bagiKeIndex == 0) {
      return kandidat.map((a) => a.id).toList();
    }
    if (_bagiKeIndex == 2) {
      final custom = _customPorsiDariInput(kandidat);
      return kandidat
          .where((a) => (custom[a.id] ?? 0) > 0)
          .map((a) => a.id)
          .toList();
    }
    final kandidatIds = kandidat.map((a) => a.id).toSet();
    return _anggotaTerpilih.where(kandidatIds.contains).toList();
  }

  List<ItemBelanja> get _semuaItemAktif {
    final list = List<ItemBelanja>.from(_items);
    final namaDraft = _namaItemController.text.trim();
    final hargaDraft = _parseHarga(_hargaItemController.text);
    if (hargaDraft > 0) {
      list.add(
        ItemBelanja(
          id: 'draft',
          nama: namaDraft.isEmpty
              ? (_judulController.text.trim().isEmpty
                  ? 'Pengeluaran'
                  : _judulController.text.trim())
              : namaDraft,
          harga: hargaDraft,
        ),
      );
    }
    return list;
  }

  int get _subtotal =>
      _semuaItemAktif.fold<int>(0, (sum, item) => sum + item.harga);
  RincianTagihan? get _rincian {
    final persen =
        _pakaiPajak ? parsePersenPajak(_pajakPersenController.text) : 0.0;
    if (persen == null) return null;
    try {
      return RincianTagihan.hitung(
        subtotal: _subtotal,
        pajakPersen: persen,
        diskon: parseNominal(_diskonController.text),
        biayaLayanan: parseNominal(_biayaLayananController.text),
      );
    } on ArgumentError {
      return null;
    }
  }

  int get _total => _rincian?.total ?? 0;

  Future<void> _bukaScanStruk() async {
    final hasil = await Navigator.push<HasilScanStruk>(
      context,
      MaterialPageRoute(builder: (_) => const ScanStrukScreen()),
    );

    if (hasil != null && hasil.items.isNotEmpty) {
      setState(() {
        if (_judulController.text.trim().isEmpty) {
          _judulController.text = hasil.judulPrediksi;
        }
        _items.addAll(hasil.items);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Berhasil memasukkan ${hasil.items.length} item dari struk belanja!',
            ),
            backgroundColor: _primaryGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _tambahItemKeDaftar() {
    final nama = _namaItemController.text.trim();
    final harga = _parseHarga(_hargaItemController.text);

    if (nama.isEmpty || harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama item dan nominal harga terlebih dahulu'),
        ),
      );
      return;
    }

    setState(() {
      _items.add(
        ItemBelanja(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          nama: nama,
          harga: harga,
        ),
      );
      _namaItemController.clear();
      _hargaItemController.clear();
    });
  }

  void _simpanTagihan() {
    final daftarFinal = _semuaItemAktif;

    if (daftarFinal.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan minimal 1 item pengeluaran dan nominalnya'),
        ),
      );
      return;
    }

    final grup = kasStore.grupAktif;
    final anggotaBagi = _anggotaUntukDibagi(grup);
    if (_sumberDanaIndex == 1 && anggotaBagi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada anggota lain selain penalang untuk ditagih'),
        ),
      );
      return;
    }

    final targetIds = _targetIdsUntukBagi(grup);
    if (_bagiKeIndex == 1 && targetIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 1 anggota yang ditagih'),
        ),
      );
      return;
    }

    if (!_penyesuaianKey.currentState!.validate()) return;
    final rincian = _rincian;
    if (rincian == null || rincian.total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total pengeluaran harus lebih dari nol')),
      );
      return;
    }

    Map<String, int>? customPorsi;
    if (_bagiKeIndex == 2) {
      customPorsi = _customPorsiDariInput(anggotaBagi);
      final totalCustom = customPorsi.values.fold<int>(0, (sum, v) => sum + v);
      if (targetIds.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Isi nominal minimal 1 anggota pada mode Custom'),
          ),
        );
        return;
      }
      if (totalCustom != rincian.total) {
        final selisih = rincian.total - totalCustom;
        final infoSelisih = selisih > 0
            ? 'kurang ${formatRupiah(selisih)}'
            : 'lebih ${formatRupiah(-selisih)}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Total pembagian custom belum cocok ($infoSelisih)',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
        return;
      }
    }

    final judulFinal = _judulController.text.trim().isEmpty
        ? daftarFinal.first.nama
        : _judulController.text.trim();

    final sumberDana = _sumberDanaIndex == 0 ? 'Kas grup' : 'Dana pribadi';

    // Validasi saldo kas jika mengambil dari kas bersama
    if (sumberDana == 'Kas grup' && _total > kasStore.grupAktif.saldo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saldo kas tidak cukup! Saldo saat ini: ${formatRupiah(kasStore.grupAktif.saldo)}, total pengeluaran: ${formatRupiah(_total)}',
          ),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      return;
    }

    final sukses = kasStore.tambahTagihan(
      judul: judulFinal,
      sumberDana: sumberDana,
      items: daftarFinal,
      idAnggotaDitagih: targetIds,
      penerimaIdOverride: _sumberDanaIndex == 1 ? _penalangiId : null,
      pakaiPajak: _pakaiPajak,
      pajakPersen: rincian.pajakPersen,
      diskon: rincian.diskon,
      biayaLayanan: rincian.biayaLayanan,
      jatuhTempo: _jatuhTempo,
      customPorsiAnggota: _bagiKeIndex == 2 ? customPorsi : null,
    );

    if (!sukses) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Gagal membuat tagihan: Saldo kas grup tidak mencukupi!'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tagihan "$judulFinal" (${formatRupiah(_total)}) berhasil ditambahkan!',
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
    final inputInnerBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFFAFAFA);
    final borderCol =
        isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
    final textPrimary =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
    final textLabel =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF374151);
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final accentGreen = isDark ? const Color(0xFF34D399) : _primaryGreen;

    if (!kasStore.value.adaGrup) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          backgroundColor: scaffoldBg,
          elevation: 0,
          iconTheme: IconThemeData(color: textPrimary),
          title: Text('Catat Pengeluaran',
              style:
                  TextStyle(color: textPrimary, fontWeight: FontWeight.w700)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long_outlined,
                    size: 64, color: Color(0xFF9CA3AF)),
                const SizedBox(height: 16),
                Text('Belum Ada Grup',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textPrimary)),
                const SizedBox(height: 8),
                Text(
                    'Buat grup terlebih dahulu untuk mulai mencatat pengeluaran & split bill bersama teman.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textMuted)),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryGreen,
                      foregroundColor: Colors.white),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BuatGrupScreen())),
                  child: const Text('Buat Grup Sekarang'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final grup = kasStore.grupAktif;
    final semuaAnggota = grup.anggota;
    final anggotaBagi = _anggotaUntukDibagi(grup);
    final isPatungan = grup.tipeGrup == 'patungan';
    final me = kasStore.currentAnggota;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        title: Text(
          'Catat pengeluaran',
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                'Judul pengeluaran',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textLabel,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _judulController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Contoh: Belanja dapur, Galon, Token listrik',
                  hintStyle: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: cardBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderCol),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: accentGreen, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Batas Pembayaran (Jatuh Tempo)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textLabel,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _jatuhTempo,
                    firstDate:
                        DateTime.now().subtract(const Duration(days: 30)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _jatuhTempo = picked);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderCol),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_note_rounded,
                          size: 20, color: accentGreen),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_jatuhTempo.day} ${_namaBulan(_jatuhTempo.month)} ${_jatuhTempo.year}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Pilih Tanggal',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accentGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sumber dana',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textLabel,
                ),
              ),
              const SizedBox(height: 8),
              if (!isPatungan) ...[
                _buildSumberDanaOption(
                  title: 'Ambil dari Kas Bersama',
                  subtitle:
                      'Sisa saldo: ${formatRupiah(grup.saldo)} • Pakai uang kas',
                  icon: Icons.account_balance_wallet_outlined,
                  isSelected: _sumberDanaIndex == 0,
                  onTap: () => setState(() {
                    _sumberDanaIndex = 0;
                    _bersihkanNominalPenalang();
                  }),
                ),
                const SizedBox(height: 8),
              ],
              _buildSumberDanaOption(
                title: 'Ada yang nalangin dulu',
                subtitle: 'Anggota lain bayar balik ke dia',
                icon: Icons.person_outline_rounded,
                isSelected: _sumberDanaIndex == 1,
                onTap: () => setState(() {
                  _sumberDanaIndex = 1;
                  _bersihkanNominalPenalang();
                }),
              ),
              if (!isPatungan &&
                  _sumberDanaIndex == 0 &&
                  _total > grup.saldo &&
                  _total > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF450A0A)
                        : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF991B1B)
                          : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Saldo kas tidak cukup (${formatRupiah(grup.saldo)}). Total tagihan ${formatRupiah(_total)}. Pilih talangan atau kurangi nominal.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFFDC2626),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (isPatungan)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    '* Grup patungan tidak memiliki kas bersama, pengeluaran ditalangi anggota.',
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: textMuted,
                    ),
                  ),
                ),
              if (_sumberDanaIndex == 1) ...[
                const SizedBox(height: 14),
                Text(
                  'Ditalangi oleh',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textLabel,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: semuaAnggota.map((anggota) {
                    final myUid = kasStore.currentUserUid;
                    final isCurrentUser = (myUid.isNotEmpty &&
                            ((anggota.uid != null && anggota.uid == myUid) ||
                                anggota.id == myUid)) ||
                        (me != null && anggota.id == me.id) ||
                        (kasStore.currentUserNama != 'Pengguna' &&
                            anggota.nama.toLowerCase() ==
                                kasStore.currentUserNama.toLowerCase());
                    final isSelected = _penalangiId == anggota.id;
                    final label = isCurrentUser ? 'Aku sendiri' : anggota.nama;

                    return ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 10,
                        backgroundColor:
                            isSelected ? _primaryGreen : anggota.avatarColor,
                        child: Text(
                          anggota.nama.isNotEmpty
                              ? anggota.nama[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF374151),
                          ),
                        ),
                      ),
                      label: Text(label),
                      selected: isSelected,
                      selectedColor: isDark
                          ? const Color(0xFF064E3B)
                          : const Color(0xFFDCFCE7),
                      backgroundColor: cardBg,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? (isDark ? const Color(0xFF6EE7B7) : _primaryGreen)
                            : textLabel,
                      ),
                      side: BorderSide(
                        color: isSelected ? accentGreen : borderCol,
                      ),
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _penalangiId = anggota.id;
                            _bersihkanNominalPenalang();
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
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
                          Text(
                            'Rincian pengeluaran',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _bukaScanStruk,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: accentGreen,
                              side: BorderSide(color: accentGreen),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.document_scanner_outlined,
                                size: 15),
                            label: const Text(
                              'Scan Struk OCR',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _namaItemController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Nama barang / keperluan',
                        hintText: 'Contoh: Air galon 2x',
                        filled: true,
                        fillColor: inputInnerBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _hargaItemController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [CurrencyInputFormatter()],
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Nominal',
                              hintText: '20.000',
                              prefixText: 'Rp ',
                              filled: true,
                              fillColor: inputInnerBg,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _tambahItemKeDaftar,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF064E3B)
                                : const Color(0xFFECFDF5),
                            foregroundColor: isDark
                                ? const Color(0xFF6EE7B7)
                                : _primaryGreen,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(color: accentGreen),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text(
                            'Tambah',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_semuaItemAktif.length} item pengeluaran',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF15803D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_items.isEmpty && _semuaItemAktif.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Belum ada item. Ketik barang dan nominal di atas.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ..._items.map(
                      (item) => Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.nama,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              Text(
                                formatRupiah(item.harga),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  setState(() => _items.remove(item));
                                },
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                          Divider(color: borderCol, height: 20),
                        ],
                      ),
                    ),
                    if (_parseHarga(_hargaItemController.text) > 0) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _namaItemController.text.trim().isEmpty
                                  ? (_judulController.text.trim().isEmpty
                                      ? 'Pengeluaran (draft)'
                                      : '${_judulController.text.trim()} (draft)')
                                  : '${_namaItemController.text.trim()} (draft)',
                              style: TextStyle(
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF4B5563),
                              ),
                            ),
                          ),
                          Text(
                            formatRupiah(
                              _parseHarga(_hargaItemController.text),
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF4B5563),
                            ),
                          ),
                        ],
                      ),
                      Divider(color: borderCol, height: 20),
                    ],
                    _buildPenyesuaianTagihan(),
                    Divider(color: borderCol, height: 20),
                    _buildReceiptRow(
                      'Total',
                      _rincian == null ? '—' : formatRupiah(_total),
                      isBold: true,
                    ),
                    if (_sumberDanaIndex == 1) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Masukkan total tanpa bagian penalang.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Bagi ke',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textLabel,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildSelectableChip(
                    label: 'Rata (${anggotaBagi.length} orang)',
                    isSelected: _bagiKeIndex == 0,
                    onTap: () => setState(() => _bagiKeIndex = 0),
                  ),
                  _buildSelectableChip(
                    label: 'Pilih anggota',
                    isSelected: _bagiKeIndex == 1,
                    onTap: () => setState(() => _bagiKeIndex = 1),
                  ),
                  _buildSelectableChip(
                    label: 'Custom',
                    isSelected: _bagiKeIndex == 2,
                    onTap: () => setState(() => _bagiKeIndex = 2),
                  ),
                ],
              ),
              if (_sumberDanaIndex == 1 && anggotaBagi.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Belum ada anggota lain selain penalang untuk ditagih.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ] else if (_bagiKeIndex == 1) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: anggotaBagi.map((anggota) {
                    final dipilih = _anggotaTerpilih.contains(anggota.id);
                    return FilterChip(
                      label: Text(anggota.nama),
                      selected: dipilih,
                      selectedColor: isDark
                          ? const Color(0xFF064E3B)
                          : const Color(0xFFDCFCE7),
                      backgroundColor: isDark ? const Color(0xFF1E293B) : null,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _anggotaTerpilih.add(anggota.id);
                          } else {
                            _anggotaTerpilih.remove(anggota.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ] else if (_bagiKeIndex == 2) ...[
                const SizedBox(height: 12),
                ...anggotaBagi.map((anggota) {
                  final ctrl = _customControllerFor(anggota.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            anggota.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 130,
                          child: TextField(
                            controller: ctrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [CurrencyInputFormatter()],
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              prefixText: 'Rp ',
                              hintText: '0',
                              isDense: true,
                              filled: true,
                              fillColor: cardBg,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: borderCol),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: accentGreen,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                Builder(
                  builder: (context) {
                    final totalCustom = _totalCustomDariInput(anggotaBagi);
                    final selisih = _total - totalCustom;
                    final cocok = _total > 0 && selisih == 0;
                    final infoColor = cocok
                        ? (isDark
                            ? const Color(0xFF34D399)
                            : const Color(0xFF15803D))
                        : (isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFDC2626));
                    final teksSelisih = cocok
                        ? 'Pas! Total sudah sesuai.'
                        : (selisih > 0
                            ? 'Selisih: kurang ${formatRupiah(selisih)}'
                            : 'Selisih: lebih ${formatRupiah(-selisih)}');
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: cocok
                              ? (isDark
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF86EFAC))
                              : (isDark
                                  ? const Color(0xFF991B1B)
                                  : const Color(0xFFFECACA)),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total dibagi: ${formatRupiah(totalCustom)} / ${formatRupiah(_total)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textLabel,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            teksSelisih,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: infoColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 16),
              _buildRincianPembagian(),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: ElevatedButton(
                  onPressed: _simpanTagihan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Simpan tagihan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectableChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen = isDark ? const Color(0xFF34D399) : _primaryGreen;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5))
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? accentGreen
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB)),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? (isDark ? const Color(0xFF6EE7B7) : _primaryGreen)
                : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827)),
          ),
        ),
      ),
    );
  }

  Widget _buildSumberDanaOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGreen = isDark ? const Color(0xFF34D399) : _primaryGreen;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5))
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? accentGreen
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB)),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? accentGreen.withValues(alpha: 0.16)
                    : (isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFF3F4F6)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected
                    ? accentGreen
                    : (isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF6B7280)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? (isDark ? const Color(0xFF6EE7B7) : _primaryGreen)
                          : (isDark
                              ? const Color(0xFFF8FAFC)
                              : const Color(0xFF111827)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? (isDark
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFF047857))
                          : (isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF6B7280)),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: isSelected ? accentGreen : const Color(0xFF9CA3AF),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRincianPembagian() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = _rincian?.total;
    final grup = kasStore.grupAktif;
    final targetIds = _targetIdsUntukBagi(grup);
    if (total == null || total <= 0 || targetIds.isEmpty) {
      return const SizedBox.shrink();
    }
    if (_bagiKeIndex == 2) {
      final anggotaBagi = _anggotaUntukDibagi(grup);
      final porsiCustom = _customPorsiDariInput(anggotaBagi);
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Rincian pembagian',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final id in targetIds) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      grup.anggota.firstWhere((a) => a.id == id).nama,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatRupiah(porsiCustom[id] ?? 0)),
                ],
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'Dibagi sesuai nominal custom.',
              style: TextStyle(
                fontSize: 12,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      );
    }
    final porsi = bagiRataTagihan(
      total,
      targetIds,
      penanggungSisaId: _sumberDanaIndex == 1 ? _penalangiId : null,
    );
    final sisa = total % targetIds.length;
    final penanggungId = porsi.keys.firstWhere(
      (id) => porsi[id]! > total ~/ targetIds.length,
      orElse: () => targetIds.first,
    );
    final penanggung = grup.anggota.firstWhere((a) => a.id == penanggungId);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rincian pembagian',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final id in targetIds) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    grup.anggota.firstWhere((a) => a.id == id).nama,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Text(formatRupiah(porsi[id]!)),
              ],
            ),
            const SizedBox(height: 4),
          ],
          Text(
            sisa > 0
                ? 'Sisa pembulatan ${formatRupiah(sisa)} masuk ke bagian ${penanggung.nama}.'
                : 'Dibagi rata tanpa sisa pembulatan.',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
            ),
          ),
          if (_sumberDanaIndex == 1 && porsi.containsKey(_penalangiId))
            Text(
              'Bagian orang yang menalangi sudah dibayar dan tidak ditagih lagi.',
              style: TextStyle(
                fontSize: 12,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPenyesuaianTagihan() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedCol = isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final rincian = _rincian;
    return Form(
      key: _penyesuaianKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title:
                  const Text('Tambahkan pajak', style: TextStyle(fontSize: 13)),
              value: _pakaiPajak,
              activeThumbColor: _primaryGreen,
              onChanged: (value) => setState(() => _pakaiPajak = value),
            ),
          ),
          if (_pakaiPajak) ...[
            TextFormField(
              controller: _pajakPersenController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Pajak',
                suffixText: '%',
                hintText: '10',
                errorMaxLines: 2,
                border: OutlineInputBorder(),
              ),
              validator: (value) => parsePersenPajak(value ?? '') == null
                  ? 'Isi pajak 0–100%, maksimal dua angka desimal'
                  : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Jika total pada struk sudah termasuk pajak, jangan aktifkan pajak '
            'lagi agar tidak dihitung dua kali.',
            style: TextStyle(fontSize: 12, color: mutedCol),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _diskonController,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Diskon (nominal)',
              prefixText: 'Rp ',
              hintText: '0',
              errorMaxLines: 2,
              border: OutlineInputBorder(),
            ),
            validator: (value) => parseNominal(value ?? '') > _subtotal
                ? 'Diskon tidak boleh melebihi subtotal'
                : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _biayaLayananController,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Biaya layanan (nominal)',
              prefixText: 'Rp ',
              hintText: '0',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text(
            'Pajak dihitung setelah diskon. Biaya layanan ditambahkan setelah '
            'pajak. Nominal pajak dibulatkan ke rupiah terdekat.',
            style: TextStyle(fontSize: 12, color: mutedCol),
          ),
          Divider(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
            height: 20,
          ),
          _buildReceiptRow('Subtotal', formatRupiah(_subtotal)),
          if (rincian != null) ...[
            if (rincian.diskon > 0)
              _buildReceiptRow('Diskon', '-${formatRupiah(rincian.diskon)}'),
            if (_pakaiPajak)
              _buildReceiptRow(
                'Pajak ${formatPersenPajak(rincian.pajakPersen)}%',
                formatRupiah(rincian.pajak),
                isMuted: true,
              ),
            if (rincian.biayaLayanan > 0)
              _buildReceiptRow(
                  'Biaya layanan', formatRupiah(rincian.biayaLayanan)),
          ] else
            const Text(
              'Periksa persentase pajak dan nominal diskon.',
              style: TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
            ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(
    String name,
    String price, {
    bool isBold = false,
    bool isMuted = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final col = isMuted
        ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280))
        : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827));
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            name,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              color: col,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          price,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: col,
          ),
        ),
      ],
    );
  }
}
