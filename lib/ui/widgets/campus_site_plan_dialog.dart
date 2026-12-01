import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';

class CampusSitePlanDialog extends StatelessWidget {
  const CampusSitePlanDialog({
    super.key,
    required this.currentBlock,
    this.activeRoute,
  });

  final BlockId currentBlock;
  final NavigationRoute? activeRoute;

  static Future<BlockId?> show(
    BuildContext context, {
    required BlockId currentBlock,
    NavigationRoute? activeRoute,
  }) {
    return showDialog<BlockId>(
      context: context,
      builder: (_) => CampusSitePlanDialog(
        currentBlock: currentBlock,
        activeRoute: activeRoute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visitedBlocks = <BlockId>[];
    if (activeRoute != null) {
      for (final node in activeRoute!.path) {
        if (visitedBlocks.isEmpty || visitedBlocks.last != node.block) {
          visitedBlocks.add(node.block);
        }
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
                          'Fakülte Vaziyet Planı (Kroki)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF8FAFC),
                          ),
                        ),
                        Text(
                          'Geçmek istediğiniz bloğa dokunun',
                          style: TextStyle(
                            fontSize: 12,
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    final blockRects = _CampusSitePlanPainter.blockRects(size);

                    return GestureDetector(
                      onTapUp: (details) {
                        final pos = details.localPosition;
                        for (final entry in blockRects.entries) {
                          if (entry.value.contains(pos)) {
                            Navigator.of(context).pop<BlockId>(entry.key);
                            return;
                          }
                        }
                      },
                      child: CustomPaint(
                        size: size,
                        painter: _CampusSitePlanPainter(
                          currentBlock: currentBlock,
                          visitedBlocks: visitedBlocks,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  const _LegendDot(
                    color: Color(0xFF38BDF8),
                    label: 'Seçili Blok',
                  ),
                  const _LegendDot(
                    color: Color(0xFF2DD4BF),
                    label: 'Aktif Rota Geçişi',
                  ),
                  if (visitedBlocks.length >= 2)
                    Text(
                      'Rota: ${visitedBlocks.map((b) => '${b.name} Blok').join(' ➔ ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2DD4BF),
                      ),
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

class _CampusSitePlanPainter extends CustomPainter {
  _CampusSitePlanPainter({
    required this.currentBlock,
    required this.visitedBlocks,
  });

  final BlockId currentBlock;
  final List<BlockId> visitedBlocks;

  static Map<BlockId, Rect> blockRects(Size size) {
    final w = size.width;
    final h = size.height;
    final deptW = math.min(w * 0.175, 118.0);
    final deptH = math.min(h * 0.25, 76.0);
    final fW = math.min(w * 0.23, 152.0);
    final fH = math.min(h * 0.34, 108.0);

    return {
      BlockId.A: Rect.fromCenter(
        center: Offset(w * 0.14, h * 0.36),
        width: deptW,
        height: deptH,
      ),
      BlockId.B: Rect.fromCenter(
        center: Offset(w * 0.34, h * 0.21),
        width: deptW,
        height: deptH,
      ),
      BlockId.C: Rect.fromCenter(
        center: Offset(w * 0.56, h * 0.21),
        width: deptW,
        height: deptH,
      ),
      BlockId.D: Rect.fromCenter(
        center: Offset(w * 0.75, h * 0.36),
        width: deptW,
        height: deptH,
      ),
      BlockId.F: Rect.fromCenter(
        center: Offset(w * 0.80, h * 0.74),
        width: fW,
        height: fH,
      ),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas.drawRRect(bgRect, Paint()..color = const Color(0xFF0A101E));
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = const Color(0xFF1F2D45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final rects = blockRects(size);

    // Ana Yay Koridor (A - B - C - D ve F bağlantısı)
    final arcPath = Path()
      ..moveTo(rects[BlockId.A]!.center.dx, rects[BlockId.A]!.bottom + 20)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.42,
        rects[BlockId.D]!.center.dx,
        rects[BlockId.D]!.bottom + 20,
      )
      ..lineTo(rects[BlockId.F]!.center.dx, rects[BlockId.F]!.top);

    canvas.drawPath(
      arcPath,
      Paint()
        ..color = const Color(0xFF1E2E4A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      arcPath,
      Paint()
        ..color = const Color(0xFF33486B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Her bloğu yay koridora bağlayan giriş kolları
    for (final b in [BlockId.A, BlockId.B, BlockId.C, BlockId.D]) {
      final r = rects[b]!;
      canvas.drawLine(
        Offset(r.center.dx, r.bottom),
        Offset(r.center.dx, r.bottom + 20),
        Paint()
          ..color = const Color(0xFF33486B)
          ..strokeWidth = 4,
      );
    }

    // Aktif rota blok geçiş çizgisi
    if (visitedBlocks.length >= 2) {
      final glowPaint = Paint()
        ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.3)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      final linePaint = Paint()
        ..color = const Color(0xFF2DD4BF)
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round;

      for (var i = 1; i < visitedBlocks.length; i++) {
        final p1 = rects[visitedBlocks[i - 1]]!.center;
        final p2 = rects[visitedBlocks[i]]!.center;
        canvas.drawLine(p1, p2, glowPaint);
        canvas.drawLine(p1, p2, linePaint);

        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
        _drawArrow(canvas, mid, angle);
      }
    }

    // Blok kutularını çiz
    const subLabels = {
      BlockId.A: 'Kontrol ve\nOtomasyon',
      BlockId.B: 'Elektronik ve\nHaberleşme',
      BlockId.C: 'Elektrik\nMüh.',
      BlockId.D: 'Bilgisayar\nMüh.',
      BlockId.F: 'Dekanlık • Kantin\nKonferans Salonu',
    };

    for (final entry in rects.entries) {
      final block = entry.key;
      final rect = entry.value;
      final isCurrent = block == currentBlock;
      final isVisited = visitedBlocks.contains(block);
      final isStart = visitedBlocks.isNotEmpty && visitedBlocks.first == block;
      final isEnd = visitedBlocks.length > 1 && visitedBlocks.last == block;

      final borderColor = isStart
          ? const Color(0xFF10B981)
          : isEnd
              ? const Color(0xFFF43F5E)
              : isVisited
                  ? const Color(0xFF2DD4BF)
                  : isCurrent
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF33486B);

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isCurrent || isVisited
              ? borderColor.withValues(alpha: 0.2)
              : const Color(0xFF152036),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCurrent || isVisited ? 2.4 : 1.4,
      );

      final titlePainter = TextPainter(
        text: TextSpan(
          text: '${block.name} BLOK',
          style: TextStyle(
            color: borderColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final subPainter = TextPainter(
        text: TextSpan(
          text: subLabels[block]!,
          style: const TextStyle(
            color: Color(0xFFCBD5E1),
            fontSize: 10,
            height: 1.2,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rect.width - 10);

      final totalH = titlePainter.height + 3 + subPainter.height;
      final startY = rect.center.dy - totalH / 2;

      titlePainter.paint(
        canvas,
        Offset(rect.center.dx - titlePainter.width / 2, startY),
      );
      subPainter.paint(
        canvas,
        Offset(
          rect.center.dx - subPainter.width / 2,
          startY + titlePainter.height + 3,
        ),
      );
    }

    // Yay Koridor etiketi
    final arcLabel = TextPainter(
      text: const TextSpan(
        text: 'ANA YAY KORİDOR (ZEMİN KAT)',
        style: TextStyle(
          color: Color(0xFF64748B),
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    arcLabel.paint(
      canvas,
      Offset(size.width * 0.36 - arcLabel.width / 2, size.height * 0.62),
    );
  }

  void _drawArrow(Canvas canvas, Offset pos, double angle) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);
    final p = Path()
      ..moveTo(-6, -5)
      ..lineTo(5, 0)
      ..lineTo(-6, 5);
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CampusSitePlanPainter oldDelegate) {
    return oldDelegate.currentBlock != currentBlock ||
        oldDelegate.visitedBlocks != visitedBlocks;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}
