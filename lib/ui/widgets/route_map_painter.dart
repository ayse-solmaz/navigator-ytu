import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';

class TransitionBadgeInfo {
  const TransitionBadgeInfo({
    required this.node,
    required this.targetSegment,
    required this.label,
    required this.badgeRect,
    required this.isBlockChange,
  });

  final MapNode node;
  final FloorSegmentKey targetSegment;
  final String label;
  final Rect badgeRect;
  final bool isBlockChange;
}

class RouteMapPainter extends CustomPainter {
  RouteMapPainter({
    required this.buildingData,
    required this.nodes,
    required this.edges,
    required this.block,
    required this.floor,
    this.floorImage,
    this.activeRoute,
    this.highlightedNodeId,
  });

  final BuildingData buildingData;
  final List<MapNode> nodes;
  final List<MapEdge> edges;
  final BlockId block;
  final int floor;
  final ui.Image? floorImage;
  final NavigationRoute? activeRoute;
  final String? highlightedNodeId;

  static const double defaultAspectRatio = 16.0 / 9.0;
  static const double _canvasPadding = 20.0;

  static const Color _routeColor = Color(0xFF2DD4BF);
  static const Color _startPinColor = Color(0xFF10B981);
  static const Color _endPinColor = Color(0xFFF43F5E);
  static const Color _floorBadgeColor = Color(0xFFF59E0B);
  static const Color _blockBadgeColor = Color(0xFF38BDF8);

  /// `BoxFit.contain` mantığıyla kat planının tuval içinde kaplayacağı
  /// sabit oranlı gerçek [Rect] alanını hesaplar.
  static Rect computeFittedRect(
    Size canvasSize,
    ui.Image? floorImage, {
    double padding = _canvasPadding,
  }) {
    final availWidth = math.max(1.0, canvasSize.width - padding * 2);
    final availHeight = math.max(1.0, canvasSize.height - padding * 2);
    final targetRatio = floorImage != null && floorImage.height > 0
        ? floorImage.width / floorImage.height
        : defaultAspectRatio;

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

  /// Seçili `(block, floor)` segmentinden bir sonraki kat veya bloğa geçiş
  /// noktalarının rozet bilgilerini ve tıklanabilir [Rect] alanlarını hesaplar.
  static List<TransitionBadgeInfo> computeTransitionBadges({
    required Size canvasSize,
    required ui.Image? floorImage,
    required NavigationRoute? activeRoute,
    required BlockId block,
    required int floor,
  }) {
    if (activeRoute == null || activeRoute.path.length < 2) {
      return const [];
    }

    final fittedRect = computeFittedRect(canvasSize, floorImage);
    final badges = <TransitionBadgeInfo>[];
    final path = activeRoute.path;

    for (var i = 0; i < path.length - 1; i++) {
      final curr = path[i];
      final next = path[i + 1];
      if (curr.block != block || curr.floor != floor) continue;
      if (next.block == block && next.floor == floor) continue;

      final isBlockChange = next.block != curr.block;
      final label = _buildTransitionLabel(curr, next, isBlockChange);

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Color(0xFF0B1120),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

      const padH = 10.0;
      const padV = 5.0;
      final badgeW = textPainter.width + padH * 2;
      final badgeH = textPainter.height + padV * 2;

      final anchor = mapToCanvas(curr, fittedRect);
      double left = anchor.dx - badgeW / 2;
      double top = anchor.dy - badgeH - 18;

      if (top < 6) {
        top = anchor.dy + 18;
      }
      left = left.clamp(6.0, math.max(6.0, canvasSize.width - badgeW - 6));
      top = top.clamp(6.0, math.max(6.0, canvasSize.height - badgeH - 6));

      badges.add(
        TransitionBadgeInfo(
          node: curr,
          targetSegment: FloorSegmentKey(next.block, next.floor),
          label: label,
          badgeRect: Rect.fromLTWH(left, top, badgeW, badgeH),
          isBlockChange: isBlockChange,
        ),
      );
    }

    return badges;
  }

  static String _buildTransitionLabel(
    MapNode curr,
    MapNode next,
    bool isBlockChange,
  ) {
    if (isBlockChange) {
      return "→ ${next.block.name} Blok'a Geç";
    }
    final isUp = next.floor > curr.floor;
    final arrow = isUp ? '↑' : '↓';
    final verb = isUp ? 'Çık' : 'İn';

    if (curr.type == NodeType.elevator || next.type == NodeType.elevator) {
      return '$arrow Asansörle ${next.floor}. Kata $verb';
    }
    if (curr.type == NodeType.stairs || next.type == NodeType.stairs) {
      return '$arrow Merdivenle ${next.floor}. Kata $verb';
    }
    return '$arrow ${next.floor}. Kata $verb';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fittedRect = computeFittedRect(size, floorImage);

    // 1. Katman: Arka plan (görsel veya mimari ızgara + filigran)
    _drawBackgroundLayer(canvas, fittedRect);

    // 2. Katman: Yürüme koridoru bandı ve vektörel mimari oda kutuları
    _drawCorridorBandLayer(canvas, fittedRect);
    _drawArchitecturalRoomsLayer(canvas, fittedRect);

    // 3. Katman: Aktif rota çizgisi ve yön okları (chevron)
    _drawActiveRouteLayer(canvas, fittedRect);

    // 4. Katman: Özel işaretçiler (Aktif adım, Başlangıç, Hedef, Geçiş Rozetleri)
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
      canvas.drawRRect(
        rrect,
        Paint()..color = const Color(0xFF0E172A),
      );

      canvas.save();
      canvas.clipRRect(rrect);

      final minorGridPaint = Paint()
        ..color = const Color(0xFF15223B)
        ..strokeWidth = 0.75;
      final majorGridPaint = Paint()
        ..color = const Color(0xFF1D2F4F)
        ..strokeWidth = 1.1;

      const divisionsX = 16;
      const divisionsY = 9;
      final stepX = fittedRect.width / divisionsX;
      final stepY = fittedRect.height / divisionsY;

      for (var i = 1; i < divisionsX; i++) {
        final x = fittedRect.left + stepX * i;
        canvas.drawLine(
          Offset(x, fittedRect.top),
          Offset(x, fittedRect.bottom),
          i % 4 == 0 ? majorGridPaint : minorGridPaint,
        );
      }
      for (var j = 1; j < divisionsY; j++) {
        final y = fittedRect.top + stepY * j;
        canvas.drawLine(
          Offset(fittedRect.left, y),
          Offset(fittedRect.right, y),
          j % 3 == 0 ? majorGridPaint : minorGridPaint,
        );
      }

      // Blok / Kat filigranı
      final floorText = floor == 0 ? 'ZEMİN KAT (0)' : 'KAT $floor';
      final watermark = TextPainter(
        text: TextSpan(
          text: '${block.name} BLOK • $floorText',
          style: TextStyle(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.08),
            fontSize: math.max(16.0, fittedRect.width * 0.042),
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      watermark.paint(
        canvas,
        Offset(
          fittedRect.center.dx - watermark.width / 2,
          fittedRect.top + 8,
        ),
      );

      canvas.restore();
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF2D4063)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawCorridorBandLayer(Canvas canvas, Rect fittedRect) {
    if (nodes.isEmpty) return;

    // Koridor bandını oluşturan yatay omurga düğümleri (y ≈ 0.50 veya koridor/merdiven/asansör/giriş)
    final spineNodes = nodes
        .where(
          (n) =>
              n.type == NodeType.corridor ||
              n.type == NodeType.entrance ||
              n.type == NodeType.stairs ||
              n.type == NodeType.elevator,
        )
        .toList();

    if (spineNodes.length >= 2) {
      double minX = 1.0;
      double maxX = 0.0;
      double sumY = 0.0;
      for (final n in spineNodes) {
        if (n.x < minX) minX = n.x;
        if (n.x > maxX) maxX = n.x;
        sumY += n.y;
      }
      final avgY = sumY / spineNodes.length;
      final bandHeight = math.max(24.0, fittedRect.height * 0.14);
      final left = fittedRect.left + math.max(0.03, minX - 0.03) * fittedRect.width;
      final right =
          fittedRect.left + math.min(0.97, maxX + 0.03) * fittedRect.width;
      final centerY = fittedRect.top + avgY * fittedRect.height;

      final corridorRect = Rect.fromLTRB(
        left,
        centerY - bandHeight / 2,
        right,
        centerY + bandHeight / 2,
      );
      final rrect =
          RRect.fromRectAndRadius(corridorRect, const Radius.circular(8));

      canvas.drawRRect(
        rrect,
        Paint()..color = const Color(0xFF1B2B46).withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = const Color(0xFF3B5278)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      // Koridor orta kılavuz çizgisi
      final dashPaint = Paint()
        ..color = const Color(0xFF475569).withValues(alpha: 0.45)
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(left + 10, centerY),
        Offset(right - 10, centerY),
        dashPaint,
      );
    } else if (edges.isNotEmpty) {
      final edgePaint = Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (final edge in edges) {
        final fromNode = buildingData.getNodeById(edge.from);
        final toNode = buildingData.getNodeById(edge.to);
        if (fromNode == null || toNode == null) continue;
        canvas.drawLine(
          mapToCanvas(fromNode, fittedRect),
          mapToCanvas(toNode, fittedRect),
          edgePaint,
        );
      }
    }
  }

  void _drawArchitecturalRoomsLayer(Canvas canvas, Rect fittedRect) {
    final hasRoute = activeRoute != null;
    final segmentNodes =
        activeRoute?.pathBySegment[FloorSegmentKey(block, floor)] ??
            const <MapNode>[];
    final routeNodeIds = {for (final n in segmentNodes) n.id};

    final drawableNodes =
        nodes.where((n) => n.type != NodeType.corridor).toList(growable: false);

    // Aynı satırdaki en yakın yatay komşuya göre çakışmayan kutu genişliği hesapla
    for (final node in drawableNodes) {
      final center = mapToCanvas(node, fittedRect);
      final isOnRoute = routeNodeIds.contains(node.id);
      final isTechnical = _isTechnicalType(node.type);

      double minNeighborDx = fittedRect.width * 0.14;
      for (final other in drawableNodes) {
        if (other.id == node.id) continue;
        if ((other.y - node.y).abs() < 0.08) {
          final dx = (other.x - node.x).abs() * fittedRect.width;
          if (dx > 1.0 && dx < minNeighborDx) {
            minNeighborDx = dx;
          }
        }
      }

      final boxWidth = isTechnical
          ? math.min(math.max(26.0, fittedRect.width * 0.064), minNeighborDx * 0.90)
          : math.min(math.max(11.0, minNeighborDx * 0.90), fittedRect.width * 0.13);
      final boxHeight = isTechnical
          ? math.max(20.0, fittedRect.height * 0.11)
          : math.max(26.0, fittedRect.height * 0.21);

      final rect = Rect.fromCenter(
        center: center,
        width: boxWidth,
        height: boxHeight,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

      final palette = _roomPalette(node.type);
      final fillAlpha = hasRoute && !isOnRoute ? 0.14 : 0.24;
      final borderAlpha = hasRoute && !isOnRoute ? 0.45 : 0.95;

      // Oda dolgusu
      canvas.drawRRect(
        rrect,
        Paint()..color = palette.fill.withValues(alpha: fillAlpha),
      );

      // Oda duvar çerçevesi
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isOnRoute
              ? _routeColor
              : palette.border.withValues(alpha: borderAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isOnRoute
              ? 2.2
              : (node.type == NodeType.staffElevator ? 2.0 : 1.2),
      );

      // Personel asansörü için kırmızı yasak / kilit rozeti
      if (node.type == NodeType.staffElevator) {
        _drawStaffElevatorLock(canvas, rect);
      } else if (node.type == NodeType.stairs) {
        _drawStairsGlyph(canvas, rect, palette.border);
      }

      // Oda kodu etiketi
      final shortLabel = _shortCodeForBox(node);
      final fontSize = boxWidth < 20
          ? 5.8
          : boxWidth < 30
              ? 7.2
              : boxWidth < 42
                  ? 8.5
                  : 9.8;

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
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: math.max(12.0, boxWidth - 4));

      final textOffsetY = node.type == NodeType.staffElevator
          ? rect.bottom - labelPainter.height - 2
          : center.dy - labelPainter.height / 2;

      labelPainter.paint(
        canvas,
        Offset(center.dx - labelPainter.width / 2, textOffsetY),
      );
    }
  }

  void _drawStaffElevatorLock(Canvas canvas, Rect rect) {
    final cx = rect.center.dx;
    final cy = rect.top + 8.5;
    final lockPaint = Paint()
      ..color = const Color(0xFFF43F5E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // Kilit kemeri
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy - 1.5), width: 6, height: 6),
      math.pi,
      math.pi,
      false,
      lockPaint,
    );
    // Kilit gövdesi
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 2.5), width: 8, height: 5.5),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFF43F5E),
    );
  }

  void _drawStairsGlyph(Canvas canvas, Rect rect, Color color) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.32)
      ..strokeWidth = 1.1;
    final left = rect.left + 4;
    final top = rect.top + 4;
    for (var i = 0; i < 3; i++) {
      final y = top + i * 3.0;
      canvas.drawLine(Offset(left, y), Offset(left + 7 - i * 1.5, y), p);
    }
  }

  bool _isTechnicalType(NodeType type) {
    return type == NodeType.stairs ||
        type == NodeType.elevator ||
        type == NodeType.staffElevator ||
        type == NodeType.wc ||
        type == NodeType.entrance;
  }

  String _shortCodeForBox(MapNode node) {
    switch (node.type) {
      case NodeType.wc:
        return 'WC';
      case NodeType.entrance:
        return node.block == BlockId.F ? 'GİRİŞ' : 'ÇIKIŞ';
      case NodeType.stairs:
        return node.name.contains('2') ? 'M2' : 'M1';
      case NodeType.elevator:
        return 'ASANSÖR';
      case NodeType.staffElevator:
        return 'PERS.';
      default:
        break;
    }

    // "C-334 Laboratuvarı" -> "C-334", "Böl. Bşk. B-101" -> "B-101"
    final codeMatch = RegExp(r'[A-F]{1,2}-[A-Z]?\d+[A-Z]?').firstMatch(node.name);
    if (codeMatch != null) {
      return codeMatch.group(0)!;
    }
    if (node.name.length <= 12) return node.name;
    return '${node.name.substring(0, 10)}…';
  }

  ({Color fill, Color border}) _roomPalette(NodeType type) {
    switch (type) {
      case NodeType.room:
      case NodeType.amfi:
      case NodeType.canteen:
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
      case NodeType.staffElevator:
        return (
          fill: const Color(0xFFF43F5E),
          border: const Color(0xFFFB7185),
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
      ..strokeWidth = 12.0
      ..strokeCap = StrokeCap.round;

    final outlinePaint = Paint()
      ..color = const Color(0xFF082F49)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round;

    final corePaint = Paint()
      ..color = _routeColor
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final path = route.path;
    for (var i = 1; i < path.length; i++) {
      final prev = path[i - 1];
      final curr = path[i];
      if (prev.block != block ||
          prev.floor != floor ||
          curr.block != block ||
          curr.floor != floor) {
        continue;
      }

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
      ..moveTo(-5.0, -5.0)
      ..lineTo(4.0, 0.0)
      ..lineTo(-5.0, 5.0);

    canvas.drawPath(
      chevronPath,
      Paint()
        ..color = const Color(0xFF082F49)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(
      chevronPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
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

    // Aktif adım düğümü vurgusu
    if (highlightedNodeId != null) {
      final activeNode = buildingData.getNodeById(highlightedNodeId!);
      if (activeNode != null &&
          activeNode.block == block &&
          activeNode.floor == floor) {
        final center = mapToCanvas(activeNode, fittedRect);
        canvas.drawCircle(
          center,
          24.0,
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.22),
        );
        canvas.drawCircle(
          center,
          19.0,
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }
    }

    // Başlangıç pini
    if (startNode.block == block && startNode.floor == floor) {
      _drawEndpointPin(
        canvas: canvas,
        center: mapToCanvas(startNode, fittedRect),
        canvasSize: canvasSize,
        color: _startPinColor,
        tag: 'BAŞLANGIÇ',
        subtitle: startNode.name,
      );
    }

    // Hedef pini
    if (endNode.block == block && endNode.floor == floor) {
      _drawEndpointPin(
        canvas: canvas,
        center: mapToCanvas(endNode, fittedRect),
        canvasSize: canvasSize,
        color: _endPinColor,
        tag: 'HEDEF',
        subtitle: endNode.name,
      );
    }

    // Kat / Blok geçiş rozetleri
    final badges = computeTransitionBadges(
      canvasSize: canvasSize,
      floorImage: floorImage,
      activeRoute: route,
      block: block,
      floor: floor,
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
      16.0,
      Paint()..color = color.withValues(alpha: 0.28),
    );
    canvas.drawCircle(center, 9.0, Paint()..color = color);
    canvas.drawCircle(
      center,
      9.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(center, 3.0, Paint()..color = Colors.white);

    final labelPainter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$tag  ',
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          TextSpan(
            text: subtitle,
            style: const TextStyle(
              color: Color(0xFFF8FAFC),
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 200);

    const padH = 8.0;
    const padV = 4.0;
    final boxW = labelPainter.width + padH * 2;
    final boxH = labelPainter.height + padV * 2;

    double left = center.dx - boxW / 2;
    double top = center.dy + 14;
    if (top + boxH > canvasSize.height - 6) {
      top = center.dy - boxH - 14;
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
    TransitionBadgeInfo badge,
    Rect fittedRect,
  ) {
    final accent = badge.isBlockChange ? _blockBadgeColor : _floorBadgeColor;
    final anchor = mapToCanvas(badge.node, fittedRect);

    canvas.drawCircle(
      anchor,
      13.0,
      Paint()..color = accent.withValues(alpha: 0.3),
    );
    canvas.drawCircle(anchor, 7.5, Paint()..color = accent);
    canvas.drawCircle(
      anchor,
      7.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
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
        ..color = accent
        ..strokeWidth = 1.6,
    );

    final rrect = RRect.fromRectAndRadius(
      badge.badgeRect,
      const Radius.circular(999),
    );

    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    canvas.drawRRect(rrect, Paint()..color = accent);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: badge.label,
        style: const TextStyle(
          color: Color(0xFF0B1120),
          fontSize: 11.5,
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
    return oldDelegate.block != block ||
        oldDelegate.floor != floor ||
        oldDelegate.nodes != nodes ||
        oldDelegate.edges != edges ||
        oldDelegate.floorImage != floorImage ||
        oldDelegate.activeRoute != activeRoute ||
        oldDelegate.highlightedNodeId != highlightedNodeId;
  }
}
