import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/services/floor_plan_provider.dart';
import 'route_map_painter.dart';

class InteractiveFloorMap extends StatefulWidget {
  const InteractiveFloorMap({
    super.key,
    required this.buildingData,
    required this.block,
    required this.floor,
    required this.floorPlanProvider,
    this.activeRoute,
    this.highlightedNodeId,
    this.onTransitionTap,
    this.transformationController,
  });

  final BuildingData buildingData;
  final BlockId block;
  final int floor;
  final FloorPlanProvider floorPlanProvider;
  final NavigationRoute? activeRoute;
  final String? highlightedNodeId;
  final ValueChanged<FloorSegmentKey>? onTransitionTap;
  final TransformationController? transformationController;

  @override
  State<InteractiveFloorMap> createState() => _InteractiveFloorMapState();
}

class _InteractiveFloorMapState extends State<InteractiveFloorMap> {
  ui.Image? _floorImage;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _loadCurrentFloorImage();
  }

  @override
  void didUpdateWidget(covariant InteractiveFloorMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.block != widget.block ||
        oldWidget.floor != widget.floor ||
        oldWidget.floorPlanProvider != widget.floorPlanProvider) {
      _loadCurrentFloorImage();
    }
  }

  Future<void> _loadCurrentFloorImage() async {
    final token = ++_loadToken;
    final image = await widget.floorPlanProvider.loadFloorImage(
      widget.block,
      widget.floor,
    );
    if (!mounted || token != _loadToken) return;
    setState(() {
      _floorImage = image;
    });
  }

  void _handleTapUp(TapUpDetails details, Size canvasSize) {
    final onTransitionTap = widget.onTransitionTap;
    if (onTransitionTap == null || widget.activeRoute == null) return;

    final badges = RouteMapPainter.computeTransitionBadges(
      canvasSize: canvasSize,
      floorImage: _floorImage,
      activeRoute: widget.activeRoute,
      block: widget.block,
      floor: widget.floor,
    );

    final tapPos = details.localPosition;
    for (final badge in badges) {
      // Dokunma kolaylığı için rozet alanını küçük bir pay ile genişlet
      if (badge.badgeRect.inflate(6.0).contains(tapPos)) {
        onTransitionTap(badge.targetSegment);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final floorNodes = widget.buildingData.nodesFor(widget.block, widget.floor);
    final floorEdges =
        widget.buildingData.intraFloorEdgesFor(widget.block, widget.floor);

    return InteractiveViewer(
      transformationController: widget.transformationController,
      minScale: 0.8,
      maxScale: 6.0,
      boundaryMargin: const EdgeInsets.all(120),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final canvasSize = Size(
            constraints.maxWidth > 0 ? constraints.maxWidth : 600.0,
            constraints.maxHeight > 0 ? constraints.maxHeight : 400.0,
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTapUp(details, canvasSize),
            child: CustomPaint(
              size: canvasSize,
              painter: RouteMapPainter(
                buildingData: widget.buildingData,
                nodes: floorNodes,
                edges: floorEdges,
                block: widget.block,
                floor: widget.floor,
                floorImage: _floorImage,
                activeRoute: widget.activeRoute,
                highlightedNodeId: widget.highlightedNodeId,
              ),
            ),
          );
        },
      ),
    );
  }
}
