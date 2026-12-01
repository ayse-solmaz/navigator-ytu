import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/models/graph_models.dart';
import '../core/navigation_engine.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    super.key,
    required this.engine,
    this.enableCamera = true,
  });

  final NavigationEngine engine;

  /// Testlerde veya kamerasız ortamlarda kamerayı kapatmak için kullanılır.
  final bool enableCamera;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController? _scannerController;
  bool _torchEnabled = false;
  bool _hasPopped = false;
  String? _unrecognizedMessage;
  String? _lastRejectedCode;

  bool get _isCameraPlatformSupported {
    if (!widget.enableCamera) return false;
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void initState() {
    super.initState();
    if (_isCameraPlatformSupported) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
      );
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  void _handleRawCode(String rawCode) {
    if (_hasPopped) return;
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) return;

    final matched = widget.engine.findNodeByQr(trimmed);
    if (matched != null) {
      _hasPopped = true;
      Navigator.of(context).pop<MapNode>(matched);
      return;
    }

    if (_lastRejectedCode != trimmed) {
      setState(() {
        _lastRejectedCode = trimmed;
        _unrecognizedMessage =
            'Tanınmayan QR kod: "$trimmed". Lütfen geçerli bir fakülte QR kodu okutun.';
      });
    }
  }

  void _onBarcodeDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _handleRawCode(value);
        return;
      }
    }
  }

  Future<void> _toggleTorch() async {
    final controller = _scannerController;
    if (controller == null) return;
    try {
      await controller.toggleTorch();
      if (!mounted) return;
      setState(() {
        _torchEnabled = !_torchEnabled;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu cihazda flaş (torch) desteklenmiyor.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openManualInputDialog() async {
    final controller = TextEditingController();
    final entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF111A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF24334D)),
        ),
        title: const Text('QR Kodu Elle Gir / Test Et'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Örn: QR-F-0-ENTRANCE veya c_0_entrance',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (val) => Navigator.of(dialogContext).pop(val),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Konumu Bul'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (!mounted || entered == null || entered.trim().isEmpty) return;
    _handleRawCode(entered);
  }

  List<MapNode> get _quickTestNodes {
    return widget.engine.buildingData.nodes
        .where((n) => n.qrCode != null && n.qrCode!.trim().isNotEmpty)
        .take(10)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final quickNodes = _quickTestNodes;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'QR ile Konum Belirle',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (_scannerController != null)
            IconButton(
              tooltip: _torchEnabled ? 'Flaşı Kapat' : 'Flaşı Aç',
              onPressed: _toggleTorch,
              icon: Icon(
                _torchEnabled
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                color: _torchEnabled ? const Color(0xFFFBBF24) : null,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_scannerController != null)
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: _onBarcodeDetect,
                    errorBuilder: (context, error) => _buildCameraFallback(
                      title: 'Kamera Başlatılamadı',
                      subtitle:
                          'Kamerasız ortamdasınız veya kamera izni verilmedi. Aşağıdaki simülatör ile QR kodu test edebilirsiniz.',
                    ),
                  )
                else
                  _buildCameraFallback(
                    title: 'Kamera Simülatör Modu',
                    subtitle:
                        'Bu platformda canlı kamera yerine aşağıdaki hızlı QR test çiplerini veya elle kod girişini kullanabilirsiniz.',
                  ),

                // Ortada hedefleme çerçevesi
                if (_scannerController != null)
                  const IgnorePointer(child: _ScannerTargetFrame()),

                // Tanınmayan QR uyarısı
                if (_unrecognizedMessage != null)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xE63B1222),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF43F5E)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFFDA4AF),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _unrecognizedMessage!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFFFECDD3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Alt geliştirici / elle giriş ve hızlı test paneli
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: Color(0xFF111A2E),
                border: Border(top: BorderSide(color: Color(0xFF1F2D45))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openManualInputDialog,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF38BDF8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.keyboard_rounded, size: 19),
                      label: const Text(
                        'QR Kodu Elle Gir / Test Et',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (quickNodes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Hızlı Test QR Kodları:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: quickNodes.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final node = quickNodes[index];
                          final code = node.qrCode!;
                          return ActionChip(
                            avatar: const Icon(
                              Icons.qr_code_2_rounded,
                              size: 16,
                              color: Color(0xFF2DD4BF),
                            ),
                            label: Text(
                              '$code (${node.name})',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () => _handleRawCode(code),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraFallback({
    required String title,
    required String subtitle,
  }) {
    return Container(
      color: const Color(0xFF0A101E),
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0x1F38BDF8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0x6638BDF8)),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                size: 38,
                color: Color(0xFF38BDF8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFFF8FAFC),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF94A3B8),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerTargetFrame extends StatelessWidget {
  const _ScannerTargetFrame();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: const Color(0xFF2DD4BF),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2DD4BF).withValues(alpha: 0.25),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}
