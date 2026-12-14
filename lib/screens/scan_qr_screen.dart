import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  final ImagePicker _picker = ImagePicker();

  bool _isScanned = false;
  bool _isAnalyzingImage = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _ekstrakKodeMentah(String raw) {
    String hasil = raw.trim();
    // Contoh bila format parameter: ?kode=KS2B-7X4Q
    if (hasil.contains('kode=')) {
      final uri = Uri.tryParse(hasil);
      final kodeParam = uri?.queryParameters['kode']?.trim();
      if (kodeParam != null && kodeParam.isNotEmpty) {
        hasil = kodeParam;
      }
    }
    return hasil.toUpperCase();
  }

  bool _adalahFormatKodeGrup(String kode, String raw) {
    final trimmedRaw = raw.trim();
    if (trimmedRaw.contains('kode=')) {
      final uri = Uri.tryParse(trimmedRaw);
      final kodeParam = uri?.queryParameters['kode']?.trim() ?? '';
      if (kodeParam.isEmpty) return false;
    } else if (trimmedRaw.contains('://') ||
        trimmedRaw.contains('?') ||
        trimmedRaw.contains('&')) {
      return false;
    }
    return RegExp(r'^(?=.*[A-Z])[A-Z0-9]{2,12}(?:-[A-Z0-9]{2,12})?$')
        .hasMatch(kode);
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(pesan), behavior: SnackBarBehavior.floating),
      );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned || _isAnalyzingImage) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _isScanned = true;
        final hasil = _ekstrakKodeMentah(raw);
        Navigator.pop(context, hasil);
        break;
      }
    }
  }

  Future<void> _pilihQrDariGaleri() async {
    if (_isScanned || _isAnalyzingImage) return;

    setState(() => _isAnalyzingImage = true);
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      // Pengguna batal memilih gambar
      if (picked == null || !mounted || _isScanned) return;

      final BarcodeCapture? capture = await _controller.analyzeImage(
        picked.path,
      );
      if (!mounted || _isScanned) return;

      String? rawValid;
      if (capture != null) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null && raw.trim().isNotEmpty) {
            rawValid = raw;
            break;
          }
        }
      }

      if (rawValid == null) {
        _tampilkanPesan('Tidak ada QR Code yang terdeteksi pada gambar.');
        return;
      }

      final hasil = _ekstrakKodeMentah(rawValid);
      if (!_adalahFormatKodeGrup(hasil, rawValid)) {
        _tampilkanPesan('QR Code bukan format kode grup KasMate.');
        return;
      }

      _isScanned = true;
      Navigator.pop(context, hasil);
    } on MobileScannerBarcodeException {
      _tampilkanPesan('Gagal membaca QR Code dari gambar yang dipilih.');
    } on MobileScannerException {
      _tampilkanPesan('Gagal memproses gambar QR Code.');
    } on UnsupportedError {
      _tampilkanPesan(
        'Pemindaian QR dari galeri tidak didukung di perangkat ini.',
      );
    } catch (_) {
      _tampilkanPesan('Terjadi kesalahan saat memilih gambar dari galeri.');
    } finally {
      if (mounted && !_isScanned) {
        setState(() => _isAnalyzingImage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Pindai QR Code Grup',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pilih dari Galeri',
            icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
            onPressed: _isAnalyzingImage ? null : _pilihQrDariGaleri,
          ),
          IconButton(
            tooltip: 'Flash',
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (context, state, child) {
                final isOn = state.torchState == TorchState.on;
                return Icon(
                  isOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  color: isOn ? Colors.amber : Colors.white,
                );
              },
            ),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            tooltip: 'Putar Kamera',
            icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Frame scanner overlay
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF10B981), width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          // Petunjuk teks & tombol pilih gambar dari galeri di bawah frame
          Positioned(
            bottom: 32,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Arahkan kamera ke QR Code undangan grup KasMate',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzingImage ? null : _pilihQrDariGaleri,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.black.withValues(alpha: 0.65),
                      side: const BorderSide(color: Color(0xFF10B981)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isAnalyzingImage
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF10B981),
                            ),
                          )
                        : const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(
                      _isAnalyzingImage
                          ? 'Memindai gambar...'
                          : 'Pilih QR dari Galeri',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
