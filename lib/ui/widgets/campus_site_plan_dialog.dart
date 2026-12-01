import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/theme/app_theme.dart';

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
      backgroundColor: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderSubtle),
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
                    Icons.map_outlined,
                    color: AppColors.navyPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Elektrik-Elektronik Fakültesi Vaziyet Planı',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Üstten Alta: D → C → B → A Blokları · Sağda Ortak Ana Galeri (-1 / 0)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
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
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(-1),
                    child: const Text('Bodrum Kat (-1) · Ana Giriş'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(0),
                    child: const Text('Zemin Kat (0) · Blok Girişleri'),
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
      const Radius.circular(10),
    );
    canvas.drawRRect(bg, Paint()..color = AppColors.canvasBg);
    canvas.drawRRect(
      bg,
      Paint()
        ..color = AppColors.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    const blocks = <(BlockId, String)>[
      (BlockId.D, 'D BLOK · Bilgisayar Mühendisliği'),
      (BlockId.C, 'C BLOK · Elektrik Mühendisliği'),
      (BlockId.B, 'B BLOK · Elektronik ve Haberleşme Müh.'),
      (BlockId.A, 'A BLOK · Kontrol ve Otomasyon Müh.'),
    ];

    const pad = 16.0;
    final wingW = (size.width - pad * 3) * 0.68;
    final galX = pad + wingW + pad * 0.6;
    final galW = size.width - galX - pad;
    final rowH = (size.height - pad * 2 - 12 * 3) / 4;

    final galRect = Rect.fromLTWH(galX, pad, galW, size.height - pad * 2);
    final galRRect =
        RRect.fromRectAndRadius(galRect, const Radius.circular(10));
    canvas.drawRRect(galRRect, Paint()..color = AppColors.surfaceWhite);
    canvas.drawRRect(
      galRRect,
      Paint()
        ..color = AppColors.wallOuter
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    _paintCenteredText(
      canvas,
      'ORTAK ANA GALERİ\n(-1 ve 0. Kat)\n\nİdari Birimler (C/D)\nDekanlık (Orta)\nAna Giriş (-1. Kat)\nKonferans Salonu (A/B)',
      galRect.deflate(8),
      const TextStyle(
        fontFamily: AppTheme.fontText,
        fontFamilyFallback: AppTheme.fontFallbacks,
        color: AppColors.textPrimary,
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w500,
      ),
    );

    for (var i = 0; i < blocks.length; i++) {
      final (block, title) = blocks[i];
      final top = pad + i * (rowH + 12);
      final rect = Rect.fromLTWH(pad, top, wingW, rowH);
      final isVisited = visitedBlocks.contains(block);
      final borderColor = isVisited ? AppColors.routeBlue : AppColors.wallOuter;

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color =
              isVisited ? AppColors.routeBlueSoft : AppColors.surfaceWhite,
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isVisited ? 2.2 : 1.5,
      );

      canvas.drawLine(
        Offset(rect.right, rect.center.dy),
        Offset(galRect.left, rect.center.dy),
        Paint()
          ..color = borderColor
          ..strokeWidth = 2.5,
      );

      _paintCenteredText(
        canvas,
        '$title\nKatlar: -1, 0, 1, 2, 3 · Dış Giriş: 0. Kat',
        rect.deflate(8),
        TextStyle(
          fontFamily: AppTheme.fontText,
          fontFamilyFallback: AppTheme.fontFallbacks,
          color: isVisited ? AppColors.routeBlue : AppColors.textPrimary,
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
