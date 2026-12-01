import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/models/graph_models.dart';
import '../core/navigation_engine.dart';
import '../core/theme/app_theme.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    super.key,
    required this.engine,
    this.enableCamera = true,
  });

  final NavigationEngine engine;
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
      setState(() => _torchEnabled = !_torchEnabled);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu cihazda flaş desteklenmiyor.'),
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
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        title: const Text('QR Kodu Elle Gir / Test Et'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Örn: QR_F_M1_ANA_GIRIS veya D_0_GIRIS',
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
        title: const Text('QR ile Konum Belirle'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderSubtle),
        ),
        actions: [
          if (_scannerController != null)
            IconButton(
              tooltip: _torchEnabled ? 'Flaşı Kapat' : 'Flaşı Aç',
              onPressed: _toggleTorch,
              icon: Icon(
                _torchEnabled ? Icons.flash_on : Icons.flash_off,
                color: _torchEnabled
                    ? AppColors.routeBlue
                    : AppColors.textSecondary,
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
                if (_scannerController != null)
                  const IgnorePointer(child: _ScannerTargetFrame()),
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
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDA4AF)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.targetCoral,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _unrecognizedMessage!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF9F1239),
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
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surfaceWhite,
                border: Border(top: BorderSide(color: AppColors.borderSubtle)),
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
                        foregroundColor: AppColors.navyPrimary,
                        side: const BorderSide(color: AppColors.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      icon: const Icon(Icons.keyboard_outlined, size: 18),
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
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: quickNodes.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final node = quickNodes[index];
                          final code = node.qrCode!;
                          return ActionChip(
                            avatar: const Icon(
                              Icons.qr_code_2,
                              size: 16,
                              color: AppColors.navyPrimary,
                            ),
                            label: Text(
                              '$code (${node.label})',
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
      color: AppColors.canvasBg,
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Icon(
                Icons.qr_code_scanner,
                size: 34,
                color: AppColors.navyPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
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
        width: 230,
        height: 230,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2.5),
        ),
      ),
    );
  }
}
