import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';

class FloorTransitionBadge {
  const FloorTransitionBadge({
    required this.node,
    required this.targetFloorId,
    required this.label,
    required this.badgeRect,
  });

  final MapNode node;
  final int targetFloorId;
  final String label;
  final Rect badgeRect;
}

class RouteMapPainter extends CustomPainter {
  RouteMapPainter({
    required this.buildingData,
    required this.floorId,
    this.floorImage,
    this.activeRoute,
    this.highlightedNodeId,
  });

  final BuildingData buildingData;
  final int floorId;
  final ui.Image? floorImage;
  final NavigationRoute? activeRoute;
  final String? highlightedNodeId;

  static const double defaultAspectRatio = 2400.0 / 1600.0; // 3:2
  static const double _canvasPadding = 16.0;

  static const Color _routeColor = Color(0xFF2DD4BF);
  static const Color _startPinColor = Color(0xFF10B981);
  static const Color _endPinColor = Color(0xFFF43F5E);
  static const Color _transitionBadgeColor = Color(0xFFF59E0B);

  static Rect computeFittedRect(
    Size canvasSize,
    ui.Image? floorImage, {
    FloorInfo? floorInfo,
    double padding = _canvasPadding,
  }) {
    final availWidth = math.max(1.0, canvasSize.width - padding * 2);
    final availHeight = math.max(1.0, canvasSize.height - padding * 2);
    final targetRatio = floorImage != null && floorImage.height > 0
        ? floorImage.width / floorImage.height
        : (floorInfo?.aspectRatio ?? defaultAspectRatio);

    double fittedW;
    double fittedH;
    if (availWidth / availHeight > targetRatio) {
      fittedH = availHeight;
      fittedW = fittedH * targetRatio;
    } else {
      fittedW = availWidth;
      fittedH = fittedW / targetRatio;
    }

    final left = (canvasSize.width - fittedW) / 2;
    final top = (canvasSize.height - fittedH) / 2;
    return Rect.fromLTWH(left, top, fittedW, fittedH);
  }

  static Offset mapToCanvas(MapNode node, Rect fittedRect) {
    final x = node.x.clamp(0.0, 1.0);
    final y = node.y.clamp(0.0, 1.0);
    return Offset(
      fittedRect.left + x * fittedRect.width,
      fittedRect.top + y * fittedRect.height,
    );
  }

  static List<FloorTransitionBadge> computeTransitionBadges({
    required Size canvasSize,
    required BuildingData buildingData,
    required int floorId,
    required ui.Image? floorImage,
    required NavigationRoute? activeRoute,
  }) {
    if (activeRoute == null || activeRoute.path.length < 2) {
      return const [];
    }

    final fittedRect = computeFittedRect(
      canvasSize,
      floorImage,
      floorInfo: buildingData.getFloorInfo(floorId),
    );
    final badges = <FloorTransitionBadge>[];
    final path = activeRoute.path;

    for (var i = 0; i < path.length - 1; i++) {
      final curr = path[i];
      final next = path[i + 1];
      if (curr.floorId != floorId || next.floorId == floorId) continue;

      final isUp = next.floorId > curr.floorId;
      final arrow = isUp ? '↑' : '↓';
      final verb = isUp ? 'Çık' : 'İn';
      final targetName = buildingData.floorNameFor(next.floorId);
      final via = (curr.type == NodeType.elevator || next.type == NodeType.elevator)
          ? 'Asansörle'
          : 'Merdivenle';
      final label = '$arrow $via $targetName $verb';

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Color(0xFF0B1120),
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

      const padH = 9.0;
      const padV = 4.5;
      final badgeW = textPainter.width + padH * 2;
      final badgeH = textPainter.height + padV * 2;

      final anchor = mapToCanvas(curr, fittedRect);
      double left = anchor.dx - badgeW / 2;
      double top = anchor.dy - badgeH - 16;
      if (top < 6) top = anchor.dy + 16;

      left = left.clamp(6.0, math.max(6.0, canvasSize.width - badgeW - 6));
      top = top.clamp(6.0, math.max(6.0, canvasSize.height - badgeH - 6));

      badges.add(
        FloorTransitionBadge(
          node: curr,
          targetFloorId: next.floorId,
          label: label,
          badgeRect: Rect.fromLTWH(left, top, badgeW, badgeH),
        ),
      );
    }

    return badges;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final floorInfo = buildingData.getFloorInfo(floorId);
    final fittedRect = computeFittedRect(size, floorImage, floorInfo: floorInfo);

    // 1. Arka plan (görsel veya tam kat mimari şablonu)
    _drawBackgroundLayer(canvas, fittedRect);

    // 2. Blok kanatları, koridor bantları, ortak ana galeri ve oda kutuları
    if (floorImage == null) {
      _drawArchitecturalWingsAndGallery(canvas, fittedRect);
    }
    _drawRoomsLayer(canvas, fittedRect);

    // 3. Aktif rota çizgisi ve yön okları
    _drawActiveRouteLayer(canvas, fittedRect);

    // 4. Özel işaretçiler (Aktif adım, Başlangıç, Hedef, Kat geçiş rozetleri)
    _drawPinsAndBadgesLayer(canvas, size, fittedRect);
  }

  void _drawBackgroundLayer(Canvas canvas, Rect fittedRect) {
    final rrect = RRect.fromRectAndRadius(fittedRect, const Radius.circular(12));

    if (floorImage != null) {
      canvas.save();
      canvas.clipRRect(rrect);
      final src = Rect.fromLTWH(
        0,
        0,
        floorImage!.width.toDouble(),
        floorImage!.height.toDouble(),
      );
      canvas.drawImageRect(
        floorImage!,
        src,
        fittedRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
    } else {
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFF0C1426));

      canvas.save();
      canvas.clipRRect(rrect);
      final gridPaint = Paint()
        ..color = const Color(0xFF15223B)
        ..strokeWidth = 0.7;
      for (var i = 1; i < 24; i++) {
        final x = fittedRect.left + fittedRect.width * (i / 24);
        canvas.drawLine(
          Offset(x, fittedRect.top),
          Offset(x, fittedRect.bottom),
          gridPaint,
        );
      }
      for (var j = 1; j < 16; j++) {
        final y = fittedRect.top + fittedRect.height * (j / 16);
        canvas.drawLine(
          Offset(fittedRect.left, y),
          Offset(fittedRect.right, y),
          gridPaint,
        );
      }
      canvas.restore();
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF2D4063)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawArchitecturalWingsAndGallery(Canvas canvas, Rect fittedRect) {
    // 4 blok kanadı (üstten alta: D -> C -> B -> A)
    const wings = <(BlockId, double, double, double)>[
      (BlockId.D, 0.045, 0.245, 0.145),
      (BlockId.C, 0.275, 0.475, 0.375),
      (BlockId.B, 0.515, 0.715, 0.615),
      (BlockId.A, 0.755, 0.955, 0.855),
    ];

    for (final (block, topF, botF, corF) in wings) {
      final wingRect = Rect.fromLTRB(
        fittedRect.left + fittedRect.width * 0.025,
        fittedRect.top + fittedRect.height * topF,
        fittedRect.left + fittedRect.width * 0.785,
        fittedRect.top + fittedRect.height * botF,
      );
      final wingRRect =
          RRect.fromRectAndRadius(wingRect, const Radius.circular(8));

      canvas.drawRRect(
        wingRRect,
        Paint()..color = const Color(0xFF111D34).withValues(alpha: 0.72),
      );
      canvas.drawRRect(
        wingRRect,
        Paint()
          ..color = const Color(0xFF243757)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );

      // Yatay koridor bandı
      final corY = fittedRect.top + fittedRect.height * corF;
      final corH = math.max(10.0, fittedRect.height * 0.044);
      final corRect = Rect.fromLTRB(
        wingRect.left + 6,
        corY - corH / 2,
        wingRect.right - 2,
        corY + corH / 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(corRect, const Radius.circular(4)),
        Paint()..color = const Color(0xFF1D2F4E),
      );

      // Sol üst kanat etiketi (D BLOK, C BLOK, B BLOK, A BLOK)
      final tag = TextPainter(
        text: TextSpan(
          text: '${block.name} BLOK',
          style: TextStyle(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.85),
            fontSize: math.max(8.5, fittedRect.height * 0.022),
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tag.paint(canvas, Offset(wingRect.left + 6, wingRect.top + 3));
    }

    // Ortak Ana Galeri (yalnızca Bodrum Kat -1 ve Zemin Kat 0)
    if (floorId == -1 || floorId == 0) {
      final galleryRect = Rect.fromLTRB(
        fittedRect.left + fittedRect.width * 0.79,
        fittedRect.top + fittedRect.height * 0.08,
        fittedRect.left + fittedRect.width * 0.975,
        fittedRect.top + fittedRect.height * 0.92,
      );
      final galRRect =
          RRect.fromRectAndRadius(galleryRect, const Radius.circular(10));
      canvas.drawRRect(
        galRRect,
        Paint()..color = const Color(0xFF162542).withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        galRRect,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );

      // Dikey galeri yürüme koridoru
      final galSpineX = fittedRect.left + fittedRect.width * 0.83;
      final galSpineW = math.max(12.0, fittedRect.width * 0.026);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            galSpineX - galSpineW / 2,
            fittedRect.top + fittedRect.height * 0.13,
            galSpineX + galSpineW / 2,
            fittedRect.top + fittedRect.height * 0.87,
          ),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF1E3254),
      );

      final galTitle = TextPainter(
        text: TextSpan(
          text: 'ORTAK ANA GALERİ',
          style: TextStyle(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.8),
            fontSize: math.max(8.0, fittedRect.height * 0.02),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      galTitle.paint(
        canvas,
        Offset(galleryRect.center.dx - galTitle.width / 2, galleryRect.top + 5),
      );
    }
  }

  void _drawRoomsLayer(Canvas canvas, Rect fittedRect) {
    final floorNodes = buildingData.nodesForFloor(floorId);
    final hasRoute = activeRoute != null;
    final routeNodesOnFloor =
        activeRoute?.pathByFloor[floorId] ?? const <MapNode>[];
    final routeNodeIds = {for (final n in routeNodesOnFloor) n.id};

    final drawableNodes = floorNodes
        .where((n) => n.type != NodeType.corridor)
        .toList(growable: false);

    for (final node in drawableNodes) {
      final center = mapToCanvas(node, fittedRect);
      final isOnRoute = routeNodeIds.contains(node.id);
      final isGalleryUnit = node.block == null && node.x > 0.88;
      final isTechnical = node.type == NodeType.stairs ||
          node.type == NodeType.elevator ||
          node.type == NodeType.wc ||
          node.type == NodeType.entrance;

      double minDx = fittedRect.width * 0.08;
      for (final other in drawableNodes) {
        if (other.id == node.id) continue;
        if ((other.y - node.y).abs() < 0.04) {
          final dx = (other.x - node.x).abs() * fittedRect.width;
          if (dx > 1.0 && dx < minDx) {
            minDx = dx;
          }
        }
      }

      final double boxW;
      final double boxH;
      if (isGalleryUnit) {
        boxW = math.max(38.0, fittedRect.width * 0.082);
        boxH = math.max(20.0, fittedRect.height * 0.075);
      } else if (isTechnical) {
        boxW = math.min(
          math.max(16.0, fittedRect.width * 0.036),
          minDx * 0.90,
        );
        boxH = math.max(12.0, fittedRect.height * 0.036);
      } else {
        boxW = math.min(
          math.max(9.0, minDx * 0.88),
          fittedRect.width * 0.068,
        );
        boxH = math.max(13.0, fittedRect.height * 0.052);
      }

      final rect = Rect.fromCenter(center: center, width: boxW, height: boxH);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

      final palette = _roomPalette(node.type);
      final fillAlpha = hasRoute && !isOnRoute ? 0.14 : 0.28;
      final borderAlpha = hasRoute && !isOnRoute ? 0.45 : 0.95;

      canvas.drawRRect(
        rrect,
        Paint()..color = palette.fill.withValues(alpha: fillAlpha),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isOnRoute
              ? _routeColor
              : palette.border.withValues(alpha: borderAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isOnRoute ? 2.0 : 1.0,
      );

      final shortLabel = _shortCodeForBox(node);
      final fontSize = isGalleryUnit
          ? math.max(7.0, fittedRect.height * 0.017)
          : boxW < 18
              ? 4.8
              : boxW < 28
                  ? 6.2
                  : 7.4;

      final labelPainter = TextPainter(
        text: TextSpan(
          text: shortLabel,
          style: TextStyle(
            color: hasRoute && !isOnRoute
                ? const Color(0xFF94A3B8)
                : const Color(0xFFF8FAFC),
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: isGalleryUnit ? 2 : 1,
        ellipsis: '…',
      )..layout(maxWidth: math.max(8.0, boxW - 3));

      labelPainter.paint(
        canvas,
        Offset(
          center.dx - labelPainter.width / 2,
          center.dy - labelPainter.height / 2,
        ),
      );
    }
  }

  String _shortCodeForBox(MapNode node) {
    if (node.id == 'F_M1_ANA_GIRIS') return 'ANA GİRİŞ';
    switch (node.type) {
      case NodeType.wc:
        return 'WC';
      case NodeType.entrance:
        return 'GİRİŞ';
      case NodeType.stairs:
        return node.id.endsWith('_M2') ? 'M2' : 'M1';
      case NodeType.elevator:
        return 'AS';
      default:
        break;
    }
    final codeMatch = RegExp(r'[A-D]-[A-Z]?\d+[A-Z]?').firstMatch(node.label);
    if (codeMatch != null) return codeMatch.group(0)!;
    if (node.label.length <= 16) return node.label;
    return '${node.label.substring(0, 14)}…';
  }

  ({Color fill, Color border}) _roomPalette(NodeType type) {
    switch (type) {
      case NodeType.room:
      case NodeType.amfi:
        return (
          fill: const Color(0xFFF59E0B),
          border: const Color(0xFFFBBF24),
        );
      case NodeType.lab:
        return (
          fill: const Color(0xFF14B8A6),
          border: const Color(0xFF2DD4BF),
        );
      case NodeType.office:
      case NodeType.conference:
        return (
          fill: const Color(0xFFF97316),
          border: const Color(0xFFFB923C),
        );
      case NodeType.other:
        return (
          fill: const Color(0xFFA855F7),
          border: const Color(0xFFC084FC),
        );
      case NodeType.stairs:
        return (
          fill: const Color(0xFF38BDF8),
          border: const Color(0xFF7DD3FC),
        );
      case NodeType.elevator:
        return (
          fill: const Color(0xFF06B6D4),
          border: const Color(0xFF22D3EE),
        );
      case NodeType.wc:
        return (
          fill: const Color(0xFF0EA5E9),
          border: const Color(0xFF38BDF8),
        );
      case NodeType.entrance:
        return (
          fill: const Color(0xFF10B981),
          border: const Color(0xFF34D399),
        );
      case NodeType.corridor:
        return (
          fill: const Color(0xFF64748B),
          border: const Color(0xFF94A3B8),
        );
    }
  }

  void _drawActiveRouteLayer(Canvas canvas, Rect fittedRect) {
    final route = activeRoute;
    if (route == null || route.path.length < 2) return;

    final glowPaint = Paint()
      ..color = _routeColor.withValues(alpha: 0.30)
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    final outlinePaint = Paint()
      ..color = const Color(0xFF082F49)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    final corePaint = Paint()
      ..color = _routeColor
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;

    final path = route.path;
    for (var i = 1; i < path.length; i++) {
      final prev = path[i - 1];
      final curr = path[i];
      if (prev.floorId != floorId || curr.floorId != floorId) continue;

      final p1 = mapToCanvas(prev, fittedRect);
      final p2 = mapToCanvas(curr, fittedRect);

      canvas.drawLine(p1, p2, glowPaint);
      canvas.drawLine(p1, p2, outlinePaint);
      canvas.drawLine(p1, p2, corePaint);

      final segmentLen = (p2 - p1).distance;
      if (segmentLen >= 22.0) {
        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
        _drawChevron(canvas, mid, angle);
      }
    }
  }

  void _drawChevron(Canvas canvas, Offset position, double angle) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);

    final chevronPath = Path()
      ..moveTo(-4.5, -4.5)
      ..lineTo(3.5, 0.0)
      ..lineTo(-4.5, 4.5);

    canvas.drawPath(
      chevronPath,
      Paint()
        ..color = const Color(0xFF082F49)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      chevronPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  void _drawPinsAndBadgesLayer(
    Canvas canvas,
    Size canvasSize,
    Rect fittedRect,
  ) {
    final route = activeRoute;
    if (route == null || route.path.isEmpty) return;

    final startNode = route.path.first;
    final endNode = route.path.last;

    if (highlightedNodeId != null) {
      final activeNode = buildingData.getNodeById(highlightedNodeId!);
      if (activeNode != null && activeNode.floorId == floorId) {
        final center = mapToCanvas(activeNode, fittedRect);
        canvas.drawCircle(
          center,
          20.0,
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.24),
        );
        canvas.drawCircle(
          center,
          16.0,
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    if (startNode.floorId == floorId) {
      _drawEndpointPin(
        canvas: canvas,
        center: mapToCanvas(startNode, fittedRect),
        canvasSize: canvasSize,
        color: _startPinColor,
        tag: 'BAŞLANGIÇ',
        subtitle: startNode.label,
      );
    }

    if (endNode.floorId == floorId) {
      _drawEndpointPin(
        canvas: canvas,
        center: mapToCanvas(endNode, fittedRect),
        canvasSize: canvasSize,
        color: _endPinColor,
        tag: 'HEDEF',
        subtitle: endNode.label,
      );
    }

    final badges = computeTransitionBadges(
      canvasSize: canvasSize,
      buildingData: buildingData,
      floorId: floorId,
      floorImage: floorImage,
      activeRoute: route,
    );

    for (final badge in badges) {
      _drawTransitionBadge(canvas, badge, fittedRect);
    }
  }

  void _drawEndpointPin({
    required Canvas canvas,
    required Offset center,
    required Size canvasSize,
    required Color color,
    required String tag,
    required String subtitle,
  }) {
    canvas.drawCircle(
      center,
      14.0,
      Paint()..color = color.withValues(alpha: 0.28),
    );
    canvas.drawCircle(center, 8.0, Paint()..color = color);
    canvas.drawCircle(
      center,
      8.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(center, 2.5, Paint()..color = Colors.white);

    final labelPainter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$tag  ',
            style: TextStyle(
              color: color,
              fontSize: 10.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          TextSpan(
            text: subtitle,
            style: const TextStyle(
              color: Color(0xFFF8FAFC),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 210);

    const padH = 8.0;
    const padV = 4.0;
    final boxW = labelPainter.width + padH * 2;
    final boxH = labelPainter.height + padV * 2;

    double left = center.dx - boxW / 2;
    double top = center.dy + 13;
    if (top + boxH > canvasSize.height - 6) {
      top = center.dy - boxH - 13;
    }
    left = left.clamp(6.0, math.max(6.0, canvasSize.width - boxW - 6));
    top = top.clamp(6.0, math.max(6.0, canvasSize.height - boxH - 6));

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, boxW, boxH),
      const Radius.circular(8),
    );

    canvas.drawRRect(rect, Paint()..color = const Color(0xEB0B1120));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    labelPainter.paint(canvas, Offset(left + padH, top + padV));
  }

  void _drawTransitionBadge(
    Canvas canvas,
    FloorTransitionBadge badge,
    Rect fittedRect,
  ) {
    final anchor = mapToCanvas(badge.node, fittedRect);

    canvas.drawCircle(
      anchor,
      11.0,
      Paint()..color = _transitionBadgeColor.withValues(alpha: 0.32),
    );
    canvas.drawCircle(anchor, 6.5, Paint()..color = _transitionBadgeColor);
    canvas.drawCircle(
      anchor,
      6.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final badgeAttach = Offset(
      badge.badgeRect.center.dx,
      badge.badgeRect.bottom < anchor.dy
          ? badge.badgeRect.bottom
          : badge.badgeRect.top,
    );
    canvas.drawLine(
      anchor,
      badgeAttach,
      Paint()
        ..color = _transitionBadgeColor
        ..strokeWidth = 1.5,
    );

    final rrect = RRect.fromRectAndRadius(
      badge.badgeRect,
      const Radius.circular(999),
    );
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(rrect, Paint()..color = _transitionBadgeColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: badge.label,
        style: const TextStyle(
          color: Color(0xFF0B1120),
          fontSize: 11.0,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        badge.badgeRect.center.dx - textPainter.width / 2,
        badge.badgeRect.center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant RouteMapPainter oldDelegate) {
    return oldDelegate.floorId != floorId ||
        oldDelegate.floorImage != floorImage ||
        oldDelegate.activeRoute != activeRoute ||
        oldDelegate.highlightedNodeId != highlightedNodeId;
  }
}
