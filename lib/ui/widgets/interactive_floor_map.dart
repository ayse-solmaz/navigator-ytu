import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/graph_models.dart';
import '../../core/services/floor_plan_provider.dart';
import 'route_map_painter.dart';

class InteractiveFloorMap extends StatefulWidget {
  const InteractiveFloorMap({
    super.key,
    required this.buildingData,
    required this.floorId,
    required this.floorPlanProvider,
    this.activeRoute,
    this.highlightedNodeId,
    this.onFloorTransitionTap,
    this.transformationController,
  });

  final BuildingData buildingData;
  final int floorId;
  final FloorPlanProvider floorPlanProvider;
  final NavigationRoute? activeRoute;
  final String? highlightedNodeId;
  final ValueChanged<int>? onFloorTransitionTap;
  final TransformationController? transformationController;

  @override
  State<InteractiveFloorMap> createState() => _InteractiveFloorMapState();
}

class _InteractiveFloorMapState extends State<InteractiveFloorMap> {
  ui.Image? _floorImage;
  int _loadToken = 0;
  late TransformationController _controller;
  late bool _ownsController;
  double _currentScale = 1.0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.transformationController == null;
    _controller = widget.transformationController ?? TransformationController();
    _controller.addListener(_onTransformChanged);
    _currentScale = _controller.value.getMaxScaleOnAxis();
    _loadCurrentFloorImage();
  }

  @override
  void didUpdateWidget(covariant InteractiveFloorMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transformationController != widget.transformationController) {
      _controller.removeListener(_onTransformChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.transformationController == null;
      _controller = widget.transformationController ?? TransformationController();
      _controller.addListener(_onTransformChanged);
      _currentScale = _controller.value.getMaxScaleOnAxis();
    }
    if (oldWidget.floorId != widget.floorId ||
        oldWidget.floorPlanProvider != widget.floorPlanProvider) {
      _loadCurrentFloorImage();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTransformChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onTransformChanged() {
    final nextScale = _controller.value.getMaxScaleOnAxis();
    if ((nextScale - _currentScale).abs() >= 0.08) {
      setState(() {
        _currentScale = nextScale;
      });
    }
  }

  Future<void> _loadCurrentFloorImage() async {
    final token = ++_loadToken;
    final floorInfo = widget.buildingData.getFloorInfo(widget.floorId);
    final image = await widget.floorPlanProvider.loadFloorImage(
      widget.floorId,
      floorInfo: floorInfo,
    );
    if (!mounted || token != _loadToken) return;
    setState(() {
      _floorImage = image;
    });
  }

  void _handleTapUp(TapUpDetails details, Size canvasSize) {
    final onFloorTransitionTap = widget.onFloorTransitionTap;
    if (onFloorTransitionTap == null || widget.activeRoute == null) return;

    final badges = RouteMapPainter.computeTransitionBadges(
      canvasSize: canvasSize,
      buildingData: widget.buildingData,
      floorId: widget.floorId,
      floorImage: _floorImage,
      activeRoute: widget.activeRoute,
      currentScale: _currentScale,
    );

    final tapPos = details.localPosition;
    for (final badge in badges) {
      if (badge.badgeRect.inflate(6.0).contains(tapPos)) {
        onFloorTransitionTap(badge.targetFloorId);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _controller,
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
                floorId: widget.floorId,
                floorImage: _floorImage,
                activeRoute: widget.activeRoute,
                highlightedNodeId: widget.highlightedNodeId,
                currentScale: _currentScale,
              ),
            ),
          );
        },
      ),
    );
  }
}
