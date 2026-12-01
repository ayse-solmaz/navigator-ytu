import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/theme/app_theme.dart';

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

class _WingGeometry {
  const _WingGeometry({
    required this.block,
    required this.title,
    required this.topF,
    required this.botF,
    required this.corF,
    required this.corHalfF,
  });

  final BlockId block;
  final String title;
  final double topF;
  final double botF;
  final double corF;
  final double corHalfF;

  double get corTopF => corF - corHalfF;
  double get corBotF => corF + corHalfF;
}

class RouteMapPainter extends CustomPainter {
  RouteMapPainter({
    required this.buildingData,
    required this.floorId,
    this.floorImage,
    this.activeRoute,
    this.highlightedNodeId,
    this.currentScale = 1.0,
  });

  final BuildingData buildingData;
  final int floorId;
  final ui.Image? floorImage;
  final NavigationRoute? activeRoute;
  final String? highlightedNodeId;
  final double currentScale;

  static const double defaultAspectRatio = 2400.0 / 1600.0; // 3:2
  static const double _canvasPadding = 20.0;

  static const double _wingLeftF = 0.03;
  static const double _wingRightF = 0.775;
  static const double _galleryLeftF = 0.775;
  static const double _galleryCorRightF = 0.865;
  static const double _galleryRightF = 0.975;

  // Üstten alta kesin bina düzeni: D -> C -> B -> A
  static const List<_WingGeometry> _wings = [
    _WingGeometry(
      block: BlockId.D,
      title: 'D BLOK · Bilgisayar Müh.',
      topF: 0.045,
      botF: 0.245,
      corF: 0.145,
      corHalfF: 0.028,
    ),
    _WingGeometry(
      block: BlockId.C,
      title: 'C BLOK · Elektrik Müh.',
      topF: 0.275,
      botF: 0.475,
      corF: 0.375,
      corHalfF: 0.028,
    ),
    _WingGeometry(
      block: BlockId.B,
      title: 'B BLOK · Elektronik ve Hab. Müh.',
      topF: 0.515,
      botF: 0.715,
      corF: 0.615,
      corHalfF: 0.028,
    ),
    _WingGeometry(
      block: BlockId.A,
      title: 'A BLOK · Kontrol ve Otomasyon Müh.',
      topF: 0.755,
      botF: 0.955,
      corF: 0.855,
      corHalfF: 0.028,
    ),
  ];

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
      final verb = isUp ? 'Çık' : 'İn';
      final targetName = buildingData.floorNameFor(next.floorId);
      final via =
          (curr.type == NodeType.elevator || next.type == NodeType.elevator)
              ? 'Asansör'
              : 'Merdiven';
      final label = '$via · $targetName $verb';

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontFamily: AppTheme.fontText,
            fontFamilyFallback: AppTheme.fontFallbacks,
            color: AppColors.navyPrimary,
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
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
      double top = anchor.dy - badgeH - 14;
      if (top < 6) top = anchor.dy + 14;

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
    // 0. Soğuk açık gri mimari tuval zemini
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.canvasBg);

    final floorInfo = buildingData.getFloorInfo(floorId);
    final fittedRect = computeFittedRect(size, floorImage, floorInfo: floorInfo);

    if (floorImage != null) {
      _drawFloorImage(canvas, fittedRect);
    } else {
      // 1. Mimari bina kabuğu, saf beyaz koridorlar ve duvar-duvara bitişik oda bölmeleri
      _drawFlushArchitecturalFloorPlan(canvas, fittedRect);
    }

    // 2. Aktif rota hattı (8px saf beyaz kontur + 5px kobalt mavi + yön okları)
    _drawActiveRouteLayer(canvas, fittedRect);

    // 3. Başlangıç halkası, hedef damla pini, aktif adım ve kat geçiş etiketleri
    _drawPinsAndBadgesLayer(canvas, size, fittedRect);
  }

  void _drawFloorImage(Canvas canvas, Rect fittedRect) {
    final rrect = RRect.fromRectAndRadius(fittedRect, const Radius.circular(8));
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
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.wallOuter
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawFlushArchitecturalFloorPlan(Canvas canvas, Rect fittedRect) {
    final floorNodes = buildingData.nodesForFloor(floorId);
    final routeNodeIds = {
      for (final n in activeRoute?.pathByFloor[floorId] ?? const <MapNode>[])
        n.id,
    };

    final outerWallPaint = Paint()
      ..color = AppColors.wallOuter
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final innerWallPaint = Paint()
      ..color = AppColors.wallInner
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final hasGallery = floorId == -1 || floorId == 0;

    // 1. Önce tüm kanatların ve galerinin saf beyaz yürüme zeminini çiz
    for (final wing in _wings) {
      final wingRect = _wingRect(wing, fittedRect);
      canvas.drawRect(wingRect, Paint()..color = AppColors.corridorWhite);
    }

    Rect? galleryRect;
    if (hasGallery) {
      galleryRect = Rect.fromLTRB(
        fittedRect.left + fittedRect.width * _galleryLeftF,
        fittedRect.top + fittedRect.height * _wings.first.topF,
        fittedRect.left + fittedRect.width * _galleryRightF,
        fittedRect.top + fittedRect.height * _wings.last.botF,
      );
      canvas.drawRect(galleryRect, Paint()..color = AppColors.corridorWhite);
    }

    // 2. Her kanadın kuzey (üst) ve güney (alt) oda sıralarını duvar-duvara bitişik çiz
    for (final wing in _wings) {
      final wingRect = _wingRect(wing, fittedRect);
      final corTopY = fittedRect.top + fittedRect.height * wing.corTopF;
      final corBotY = fittedRect.top + fittedRect.height * wing.corBotF;

      final wingNodes = floorNodes
          .where((n) => n.block == wing.block && n.type != NodeType.corridor)
          .toList();

      // Üst oda sırası (y < corF - 0.04) ve teknik çekirdekler hariç
      final topRowNodes = wingNodes
          .where(
            (n) =>
                n.y < wing.corF - 0.04 &&
                n.type != NodeType.stairs &&
                n.type != NodeType.elevator,
          )
          .toList()
        ..sort((a, b) => a.x.compareTo(b.x));

      final bottomRowNodes = wingNodes
          .where(
            (n) =>
                n.y > wing.corF + 0.04 &&
                n.type != NodeType.stairs &&
                n.type != NodeType.elevator,
          )
          .toList()
        ..sort((a, b) => a.x.compareTo(b.x));

      final techNodes = wingNodes
          .where(
            (n) =>
                n.type == NodeType.stairs ||
                n.type == NodeType.elevator ||
                n.type == NodeType.entrance,
          )
          .toList();

      // Kuzey oda şeridi: duvar-duvara bitişik bölmeler
      _drawFlushRoomRow(
        canvas: canvas,
        nodes: topRowNodes,
        rowTopY: wingRect.top,
        rowBotY: corTopY,
        minLeftX: wingRect.left,
        maxRightX: wingRect.right,
        fittedRect: fittedRect,
        routeNodeIds: routeNodeIds,
      );

      // Güney oda şeridi: duvar-duvara bitişik bölmeler
      if (bottomRowNodes.isNotEmpty) {
        _drawFlushRoomRow(
          canvas: canvas,
          nodes: bottomRowNodes,
          rowTopY: corBotY,
          rowBotY: wingRect.bottom,
          minLeftX: wingRect.left,
          maxRightX: wingRect.right,
          fittedRect: fittedRect,
          routeNodeIds: routeNodeIds,
        );
      } else {
        // Güney tarafı boş olan üst katlarda açık nötr mimari dolgu
        canvas.drawRect(
          Rect.fromLTRB(
            wingRect.left,
            corBotY,
            wingRect.right,
            wingRect.bottom,
          ),
          Paint()..color = AppColors.canvasBg.withValues(alpha: 0.55),
        );
      }

      // Koridor duvar sınır çizgileri (saf beyaz koridoru netleştirir)
      canvas.drawLine(
        Offset(wingRect.left, corTopY),
        Offset(wingRect.right, corTopY),
        innerWallPaint,
      );
      canvas.drawLine(
        Offset(wingRect.left, corBotY),
        Offset(wingRect.right, corBotY),
        innerWallPaint,
      );

      // Dikey teknik birimler (Merdiven 1, Asansör, Merdiven 2, Zemin Giriş)
      for (final tech in techNodes) {
        _drawTechnicalBadgeBox(
          canvas: canvas,
          node: tech,
          fittedRect: fittedRect,
          wingRect: wingRect,
          corTopY: corTopY,
          corBotY: corBotY,
          isOnRoute: routeNodeIds.contains(tech.id),
        );
      }

      // Kalın dış bina kabuğu (sağ uç galeriye açıksa o açıklığı koru)
      final shellPath = Path()
        ..moveTo(wingRect.right, corTopY)
        ..lineTo(wingRect.right, wingRect.top)
        ..lineTo(wingRect.left, wingRect.top)
        ..lineTo(wingRect.left, wingRect.bottom)
        ..lineTo(wingRect.right, wingRect.bottom)
        ..lineTo(wingRect.right, corBotY);
      if (!hasGallery) {
        shellPath.close();
      }
      canvas.drawPath(shellPath, outerWallPaint);

      // Kanat üst başlığı (dış boşlukta, hiçbir odayı kapatmaz)
      final wingLabel = TextPainter(
        text: TextSpan(
          text: wing.title,
          style: TextStyle(
            fontFamily: AppTheme.fontDisplay,
            fontFamilyFallback: AppTheme.fontFallbacks,
            color: AppColors.navyPrimary,
            fontSize: math.max(8.5, fittedRect.height * 0.017),
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      wingLabel.paint(
        canvas,
        Offset(wingRect.left + 2, wingRect.top - wingLabel.height - 2),
      );
    }

    // 3. Ortak Ana Galeri (Bodrum Kat -1 ve Zemin Kat 0)
    if (hasGallery && galleryRect != null) {
      final galUnitsLeftX =
          fittedRect.left + fittedRect.width * _galleryCorRightF;
      final galleryNodes = floorNodes
          .where((n) => n.block == null && n.type != NodeType.corridor)
          .toList();

      final eastUnits = galleryNodes.where((n) => n.x >= 0.89).toList()
        ..sort((a, b) => a.y.compareTo(b.y));

      // Doğu tarafındaki büyük kurumsal birimler (İdari Birimler, Dekanlık, Ana Giriş, Konferans)
      for (var i = 0; i < eastUnits.length; i++) {
        final node = eastUnits[i];
        final center = mapToCanvas(node, fittedRect);
        final prevMidY = i == 0
            ? galleryRect.top + 18
            : (mapToCanvas(eastUnits[i - 1], fittedRect).dy + center.dy) / 2;
        final nextMidY = i == eastUnits.length - 1
            ? galleryRect.bottom - 10
            : (center.dy + mapToCanvas(eastUnits[i + 1], fittedRect).dy) / 2;

        final unitRect = Rect.fromLTRB(
          galUnitsLeftX,
          prevMidY,
          galleryRect.right,
          nextMidY,
        );
        final palette = _roomPalette(node.type);
        final isOnRoute = routeNodeIds.contains(node.id);

        canvas.drawRect(unitRect, Paint()..color = palette.fill);
        canvas.drawRect(
          unitRect,
          Paint()
            ..color = isOnRoute ? AppColors.routeBlue : palette.border
            ..style = PaintingStyle.stroke
            ..strokeWidth = isOnRoute ? 1.8 : 1.0,
        );

        _drawRoomContent(
          canvas: canvas,
          rect: unitRect,
          node: node,
          forceBadge: true,
          forceLabel: true,
          isLargeUnit: true,
        );
      }

      // Ana Galeri Merdiveni ve Asansörü
      for (final node
          in galleryNodes.where((n) => n.type == NodeType.stairs || n.type == NodeType.elevator)) {
        final center = mapToCanvas(node, fittedRect);
        final r = Rect.fromCenter(
          center: center,
          width: math.max(22.0, fittedRect.width * 0.032),
          height: math.max(20.0, fittedRect.height * 0.044),
        );
        final rrect = RRect.fromRectAndRadius(r, const Radius.circular(5));
        canvas.drawRRect(rrect, Paint()..color = AppColors.commonFill);
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = routeNodeIds.contains(node.id)
                ? AppColors.routeBlue
                : AppColors.wallInner
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        _drawRoomContent(
          canvas: canvas,
          rect: r,
          node: node,
          forceBadge: currentScale >= 1.0,
          forceLabel: true,
          isLargeUnit: false,
        );
      }

      // Galeri dış kabuğu
      canvas.drawLine(
        Offset(galleryRect.left, galleryRect.top),
        Offset(galleryRect.right, galleryRect.top),
        outerWallPaint,
      );
      canvas.drawLine(
        Offset(galleryRect.right, galleryRect.top),
        Offset(galleryRect.right, galleryRect.bottom),
        outerWallPaint,
      );
      canvas.drawLine(
        Offset(galleryRect.right, galleryRect.bottom),
        Offset(galleryRect.left, galleryRect.bottom),
        outerWallPaint,
      );

      // Galeri üst başlığı
      final galHeader = TextPainter(
        text: TextSpan(
          text: 'ORTAK ANA GALERİ',
          style: TextStyle(
            fontFamily: AppTheme.fontDisplay,
            fontFamilyFallback: AppTheme.fontFallbacks,
            color: AppColors.navyPrimary,
            fontSize: math.max(8.5, fittedRect.height * 0.017),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      galHeader.paint(
        canvas,
        Offset(
          galleryRect.center.dx - galHeader.width / 2,
          galleryRect.top - galHeader.height - 2,
        ),
      );
    }
  }

  Rect _wingRect(_WingGeometry wing, Rect fittedRect) {
    return Rect.fromLTRB(
      fittedRect.left + fittedRect.width * _wingLeftF,
      fittedRect.top + fittedRect.height * wing.topF,
      fittedRect.left + fittedRect.width * _wingRightF,
      fittedRect.top + fittedRect.height * wing.botF,
    );
  }

  void _drawFlushRoomRow({
    required Canvas canvas,
    required List<MapNode> nodes,
    required double rowTopY,
    required double rowBotY,
    required double minLeftX,
    required double maxRightX,
    required Rect fittedRect,
    required Set<String> routeNodeIds,
  }) {
    if (nodes.isEmpty) return;

    final centersX = nodes
        .map((n) => fittedRect.left + n.x.clamp(0.0, 1.0) * fittedRect.width)
        .toList();

    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      final cx = centersX[i];

      final double leftX;
      if (i == 0) {
        final halfNext = nodes.length > 1
            ? (centersX[1] - cx) / 2
            : fittedRect.width * 0.04;
        leftX = math.max(minLeftX, cx - math.min(halfNext, fittedRect.width * 0.045));
      } else {
        leftX = (centersX[i - 1] + cx) / 2;
      }

      final double rightX;
      if (i == nodes.length - 1) {
        final halfPrev = nodes.length > 1
            ? (cx - centersX[i - 1]) / 2
            : fittedRect.width * 0.04;
        rightX = math.min(maxRightX, cx + math.min(halfPrev, fittedRect.width * 0.045));
      } else {
        rightX = (cx + centersX[i + 1]) / 2;
      }

      final rect = Rect.fromLTRB(leftX, rowTopY, rightX, rowBotY);
      final palette = _roomPalette(node.type);
      final isOnRoute = routeNodeIds.contains(node.id);

      canvas.drawRect(rect, Paint()..color = palette.fill);
      canvas.drawRect(
        rect,
        Paint()
          ..color = isOnRoute ? AppColors.routeBlue : AppColors.wallInner
          ..style = PaintingStyle.stroke
          ..strokeWidth = isOnRoute ? 1.6 : 1.0,
      );

      final isDetailed = currentScale >= 1.1;
      final showLabel = isDetailed || isOnRoute || rect.width >= 26.0;
      final showBadge = isDetailed && rect.width >= 20.0 && rect.height >= 22.0;

      if (showLabel) {
        _drawRoomContent(
          canvas: canvas,
          rect: rect,
          node: node,
          forceBadge: showBadge,
          forceLabel: true,
          isLargeUnit: false,
        );
      }
    }
  }

  void _drawTechnicalBadgeBox({
    required Canvas canvas,
    required MapNode node,
    required Rect fittedRect,
    required Rect wingRect,
    required double corTopY,
    required double corBotY,
    required bool isOnRoute,
  }) {
    final center = mapToCanvas(node, fittedRect);
    final isEntrance = node.type == NodeType.entrance;
    final boxW = isEntrance
        ? math.max(22.0, fittedRect.width * 0.036)
        : math.max(18.0, fittedRect.width * 0.028);
    final boxH = isEntrance
        ? (corBotY - corTopY)
        : math.max(16.0, fittedRect.height * 0.036);

    final rect = Rect.fromCenter(center: center, width: boxW, height: boxH);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isEntrance
            ? AppColors.startEmerald.withValues(alpha: 0.14)
            : AppColors.commonFill,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isOnRoute
            ? AppColors.routeBlue
            : isEntrance
                ? AppColors.startEmerald
                : AppColors.wallInner
        ..style = PaintingStyle.stroke
        ..strokeWidth = isOnRoute ? 1.6 : 1.0,
    );

    _drawRoomContent(
      canvas: canvas,
      rect: rect,
      node: node,
      forceBadge: currentScale >= 1.3 && rect.width >= 20,
      forceLabel: true,
      isLargeUnit: false,
    );
  }

  void _drawRoomContent({
    required Canvas canvas,
    required Rect rect,
    required MapNode node,
    required bool forceBadge,
    required bool forceLabel,
    required bool isLargeUnit,
  }) {
    final shortLabel = _shortCodeForBox(node);
    final fontSize = isLargeUnit
        ? math.max(8.5, math.min(11.0, rect.width * 0.115))
        : rect.width < 18
            ? 5.2
            : rect.width < 28
                ? 6.6
                : rect.width < 42
                    ? 8.0
                    : 9.2;

    final labelPainter = TextPainter(
      text: TextSpan(
        text: shortLabel,
        style: TextStyle(
          fontFamily: AppTheme.fontText,
          fontFamilyFallback: AppTheme.fontFallbacks,
          color: AppColors.textPrimary,
          fontSize: fontSize,
          fontWeight: isLargeUnit ? FontWeight.w600 : FontWeight.w500,
          height: 1.15,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: isLargeUnit ? 2 : 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(6.0, rect.width - 4));

    if (forceBadge && rect.height >= labelPainter.height + 16) {
      final badgeR = isLargeUnit
          ? math.min(10.0, rect.height * 0.18)
          : math.min(6.5, math.min(rect.width * 0.22, rect.height * 0.22));
      final totalH = badgeR * 2 + 3.0 + labelPainter.height;
      final badgeCenter = Offset(
        rect.center.dx,
        rect.center.dy - totalH / 2 + badgeR,
      );

      canvas.drawCircle(badgeCenter, badgeR, Paint()..color = Colors.white);
      canvas.drawCircle(
        badgeCenter,
        badgeR,
        Paint()
          ..color = AppColors.wallInner
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );

      final iconData = _iconForType(node.type);
      final iconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(iconData.codePoint),
          style: TextStyle(
            fontSize: badgeR * 1.25,
            fontFamily: iconData.fontFamily,
            package: iconData.fontPackage,
            color: AppColors.navyPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      iconPainter.paint(
        canvas,
        Offset(
          badgeCenter.dx - iconPainter.width / 2,
          badgeCenter.dy - iconPainter.height / 2,
        ),
      );

      if (forceLabel) {
        labelPainter.paint(
          canvas,
          Offset(
            rect.center.dx - labelPainter.width / 2,
            badgeCenter.dy + badgeR + 2.5,
          ),
        );
      }
    } else if (forceLabel) {
      labelPainter.paint(
        canvas,
        Offset(
          rect.center.dx - labelPainter.width / 2,
          rect.center.dy - labelPainter.height / 2,
        ),
      );
    }
  }

  IconData _iconForType(NodeType type) {
    switch (type) {
      case NodeType.room:
        return Icons.meeting_room_outlined;
      case NodeType.amfi:
        return Icons.stadium_outlined;
      case NodeType.lab:
        return Icons.science_outlined;
      case NodeType.office:
        return Icons.business_center_outlined;
      case NodeType.conference:
        return Icons.campaign_outlined;
      case NodeType.stairs:
        return Icons.stairs_outlined;
      case NodeType.elevator:
        return Icons.elevator_outlined;
      case NodeType.wc:
        return Icons.wc_outlined;
      case NodeType.entrance:
        return Icons.door_front_door_outlined;
      case NodeType.corridor:
      case NodeType.other:
        return Icons.tune_outlined;
    }
  }

  String _shortCodeForBox(MapNode node) {
    if (node.id == 'F_M1_ANA_GIRIS') return 'Ana Giriş (-1)';
    switch (node.type) {
      case NodeType.wc:
        return 'WC';
      case NodeType.entrance:
        return 'Giriş';
      case NodeType.stairs:
        return node.id.endsWith('_M2') ? 'M2' : 'M1';
      case NodeType.elevator:
        return 'AS';
      default:
        break;
    }
    final codeMatch = RegExp(r'[A-D]-[A-Z]?\d+[A-Z]?').firstMatch(node.label);
    if (codeMatch != null) return codeMatch.group(0)!;
    if (node.label.length <= 18) return node.label;
    return '${node.label.substring(0, 16)}…';
  }

  ({Color fill, Color border}) _roomPalette(NodeType type) {
    switch (type) {
      case NodeType.room:
      case NodeType.amfi:
        return (fill: AppColors.roomFill, border: AppColors.roomBorder);
      case NodeType.lab:
        return (fill: AppColors.labFill, border: AppColors.labBorder);
      case NodeType.office:
      case NodeType.conference:
        return (fill: AppColors.officeFill, border: AppColors.officeBorder);
      case NodeType.other:
        return (fill: AppColors.otherFill, border: AppColors.otherBorder);
      case NodeType.stairs:
      case NodeType.elevator:
      case NodeType.wc:
      case NodeType.entrance:
      case NodeType.corridor:
        return (fill: AppColors.commonFill, border: AppColors.commonBorder);
    }
  }

  void _drawActiveRouteLayer(Canvas canvas, Rect fittedRect) {
    final route = activeRoute;
    if (route == null || route.path.length < 2) return;

    final whiteOutlinePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cobaltCorePaint = Paint()
      ..color = AppColors.routeBlue
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = route.path;
    for (var i = 1; i < path.length; i++) {
      final prev = path[i - 1];
      final curr = path[i];
      if (prev.floorId != floorId || curr.floorId != floorId) continue;

      final p1 = mapToCanvas(prev, fittedRect);
      final p2 = mapToCanvas(curr, fittedRect);

      canvas.drawLine(p1, p2, whiteOutlinePaint);
      canvas.drawLine(p1, p2, cobaltCorePaint);

      final segmentLen = (p2 - p1).distance;
      if (segmentLen >= 22.0) {
        final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
        final count = math.max(1, (segmentLen / 50.0).floor());
        for (var k = 1; k <= count; k++) {
          final t = k / (count + 1);
          final pt = Offset.lerp(p1, p2, t)!;
          _drawWhiteChevron(canvas, pt, angle);
        }
      }
    }
  }

  void _drawWhiteChevron(Canvas canvas, Offset position, double angle) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);

    final chevron = Path()
      ..moveTo(-2.6, -2.6)
      ..lineTo(1.8, 0.0)
      ..lineTo(-2.6, 2.6);

    canvas.drawPath(
      chevron,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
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
          15.0,
          Paint()..color = AppColors.routeBlue.withValues(alpha: 0.14),
        );
        canvas.drawCircle(
          center,
          12.0,
          Paint()
            ..color = AppColors.routeBlue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }

    if (startNode.floorId == floorId) {
      final center = mapToCanvas(startNode, fittedRect);
      canvas.drawCircle(
        center,
        12.0,
        Paint()..color = AppColors.startEmerald.withValues(alpha: 0.18),
      );
      canvas.drawCircle(center, 7.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        center,
        6.0,
        Paint()
          ..color = AppColors.startEmerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
      canvas.drawCircle(center, 2.5, Paint()..color = AppColors.startEmerald);
      _drawCleanPinTag(
        canvas,
        center,
        canvasSize,
        startNode.label,
        AppColors.startEmerald,
      );
    }

    if (endNode.floorId == floorId) {
      final tip = mapToCanvas(endNode, fittedRect);
      _drawTeardropPin(canvas, tip, AppColors.targetCoral);
      _drawCleanPinTag(
        canvas,
        tip,
        canvasSize,
        endNode.label,
        AppColors.targetCoral,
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
      _drawTransitionPill(canvas, badge, fittedRect);
    }
  }

  void _drawTeardropPin(Canvas canvas, Offset tip, Color pinColor) {
    const double r = 9.0;
    final headCenter = Offset(tip.dx, tip.dy - 17.0);

    final pinPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..cubicTo(
        tip.dx - r * 1.15,
        tip.dy - 7.5,
        headCenter.dx - r,
        headCenter.dy + 2.5,
        headCenter.dx - r,
        headCenter.dy,
      )
      ..arcTo(
        Rect.fromCircle(center: headCenter, radius: r),
        math.pi,
        math.pi,
        false,
      )
      ..cubicTo(
        headCenter.dx + r,
        headCenter.dy + 2.5,
        tip.dx + r * 1.15,
        tip.dy - 7.5,
        tip.dx,
        tip.dy,
      )
      ..close();

    canvas.drawPath(
      pinPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(pinPath, Paint()..color = pinColor);
    canvas.drawCircle(headCenter, 3.4, Paint()..color = Colors.white);
  }

  void _drawCleanPinTag(
    Canvas canvas,
    Offset anchor,
    Size canvasSize,
    String text,
    Color dotColor,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: AppTheme.fontText,
          fontFamilyFallback: AppTheme.fontFallbacks,
          color: AppColors.textPrimary,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 180);

    const padH = 8.0;
    const padV = 3.5;
    final boxW = tp.width + padH * 2 + 10;
    final boxH = tp.height + padV * 2;

    double left = anchor.dx - boxW / 2;
    double top = anchor.dy + 10;
    if (top + boxH > canvasSize.height - 6) {
      top = anchor.dy - boxH - 28;
    }
    left = left.clamp(6.0, math.max(6.0, canvasSize.width - boxW - 6));
    top = top.clamp(6.0, math.max(6.0, canvasSize.height - boxH - 6));

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, boxW, boxH),
      const Radius.circular(8),
    );

    canvas.drawRRect(rrect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      Offset(left + 9, top + boxH / 2),
      3.5,
      Paint()..color = dotColor,
    );
    tp.paint(canvas, Offset(left + 16, top + padV));
  }

  void _drawTransitionPill(
    Canvas canvas,
    FloorTransitionBadge badge,
    Rect fittedRect,
  ) {
    final anchor = mapToCanvas(badge.node, fittedRect);

    canvas.drawCircle(anchor, 6.0, Paint()..color = Colors.white);
    canvas.drawCircle(
      anchor,
      5.0,
      Paint()
        ..color = AppColors.routeBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final rrect = RRect.fromRectAndRadius(
      badge.badgeRect,
      const Radius.circular(999),
    );
    canvas.drawRRect(rrect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.wallInner
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: badge.label,
        style: const TextStyle(
          fontFamily: AppTheme.fontText,
          fontFamilyFallback: AppTheme.fontFallbacks,
          color: AppColors.navyPrimary,
          fontSize: 11.0,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    tp.paint(
      canvas,
      Offset(
        badge.badgeRect.center.dx - tp.width / 2,
        badge.badgeRect.center.dy - tp.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant RouteMapPainter oldDelegate) {
    return oldDelegate.floorId != floorId ||
        oldDelegate.floorImage != floorImage ||
        oldDelegate.activeRoute != activeRoute ||
        oldDelegate.highlightedNodeId != highlightedNodeId ||
        (oldDelegate.currentScale - currentScale).abs() > 0.05;
  }
}
