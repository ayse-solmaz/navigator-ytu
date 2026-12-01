import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';

class CampusSitePlanDialog extends StatelessWidget {
  const CampusSitePlanDialog({
    super.key,
    required this.currentFloorId,
    this.activeRoute,
  });

  final int currentFloorId;
  final NavigationRoute? activeRoute;

  static Future<int?> show(
    BuildContext context, {
    required int currentFloorId,
    NavigationRoute? activeRoute,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) => CampusSitePlanDialog(
        currentFloorId: currentFloorId,
        activeRoute: activeRoute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visitedBlocks = <BlockId>{};
    if (activeRoute != null) {
      for (final node in activeRoute!.path) {
        if (node.block != null) visitedBlocks.add(node.block!);
      }
    }

    return Dialog(
      backgroundColor: const Color(0xFF111A2E),
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF24334D)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 540),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.map_rounded,
                    color: Color(0xFF38BDF8),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Elektrik-Elektronik Fakültesi Vaziyet Planı',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF8FAFC),
                          ),
                        ),
                        Text(
                          'Üstten Alta: D → C → B → A Blokları • Sağda Ortak Ana Galeri (-1 / 0)',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFF1F2D45)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _SitePlanPainter(visitedBlocks: visitedBlocks),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.door_front_door_rounded,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                    label: const Text('Bodrum Kat (-1) · Ana Giriş'),
                    onPressed: () => Navigator.of(context).pop(-1),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.layers_rounded,
                      size: 16,
                      color: Color(0xFF38BDF8),
                    ),
                    label: const Text('Zemin Kat (0) · Blok Girişleri'),
                    onPressed: () => Navigator.of(context).pop(0),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SitePlanPainter extends CustomPainter {
  _SitePlanPainter({required this.visitedBlocks});

  final Set<BlockId> visitedBlocks;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas.drawRRect(bg, Paint()..color = const Color(0xFF0A101E));
    canvas.drawRRect(
      bg,
      Paint()
        ..color = const Color(0xFF1F2D45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    const blocks = <(BlockId, String)>[
      (BlockId.D, 'D BLOK • Bilgisayar Mühendisliği'),
      (BlockId.C, 'C BLOK • Elektrik Mühendisliği'),
      (BlockId.B, 'B BLOK • Elektronik ve Haberleşme Müh.'),
      (BlockId.A, 'A BLOK • Kontrol ve Otomasyon Müh.'),
    ];

    final pad = 16.0;
    final wingW = (size.width - pad * 3) * 0.68;
    final galX = pad + wingW + pad * 0.6;
    final galW = size.width - galX - pad;
    final rowH = (size.height - pad * 2 - 12 * 3) / 4;

    // Sağda Ortak Ana Galeri
    final galRect = Rect.fromLTWH(galX, pad, galW, size.height - pad * 2);
    final galRRect = RRect.fromRectAndRadius(galRect, const Radius.circular(12));
    canvas.drawRRect(galRRect, Paint()..color = const Color(0xFF152440));
    canvas.drawRRect(
      galRRect,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    _paintCenteredText(
      canvas,
      'ORTAK ANA GALERİ\n(-1 ve 0. Kat)\n\n• İdari Birimler (C/D)\n• Dekanlık (Orta)\n• Fakülte Ana Girişi (-1)\n• Konferans Salonu (A/B)',
      galRect.deflate(8),
      const TextStyle(
        color: Color(0xFFE2E8F0),
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w500,
      ),
    );

    // 4 blok üstten alta: D -> C -> B -> A
    for (var i = 0; i < blocks.length; i++) {
      final (block, title) = blocks[i];
      final top = pad + i * (rowH + 12);
      final rect = Rect.fromLTWH(pad, top, wingW, rowH);
      final isVisited = visitedBlocks.contains(block);
      final borderColor =
          isVisited ? const Color(0xFF2DD4BF) : const Color(0xFF33486B);

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isVisited
              ? const Color(0xFF2DD4BF).withValues(alpha: 0.18)
              : const Color(0xFF142038),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isVisited ? 2.2 : 1.3,
      );

      // Galeri bağlantısı çizgisi
      canvas.drawLine(
        Offset(rect.right, rect.center.dy),
        Offset(galRect.left, rect.center.dy),
        Paint()
          ..color = borderColor
          ..strokeWidth = 3.0,
      );

      _paintCenteredText(
        canvas,
        '$title\nKatlar: -1, 0, 1, 2, 3 • Dış Giriş: 0. Kat',
        rect.deflate(8),
        TextStyle(
          color: isVisited ? const Color(0xFF2DD4BF) : const Color(0xFFF1F5F9),
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      );
    }
  }

  void _paintCenteredText(
    Canvas canvas,
    String text,
    Rect bounds,
    TextStyle style,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: bounds.width);

    tp.paint(
      canvas,
      Offset(
        bounds.center.dx - tp.width / 2,
        bounds.center.dy - tp.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _SitePlanPainter oldDelegate) {
    return oldDelegate.visitedBlocks != visitedBlocks;
  }
}
