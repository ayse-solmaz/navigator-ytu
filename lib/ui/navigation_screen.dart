import 'package:flutter/material.dart';

import '../core/models/graph_models.dart';
import '../core/navigation_engine.dart';
import '../core/services/floor_plan_provider.dart';
import '../core/theme/app_theme.dart';
import 'qr_scanner_screen.dart';
import 'widgets/campus_site_plan_dialog.dart';
import 'widgets/interactive_floor_map.dart';
import 'widgets/place_picker_sheet.dart';
import 'widgets/route_step_cards.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({
    super.key,
    this.engine,
    this.floorPlanProvider,
  });

  final NavigationEngine? engine;
  final FloorPlanProvider? floorPlanProvider;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  static const List<int> _floorsTopDown = [3, 2, 1, 0, -1];
  static const double _desktopBreakpoint = 840.0;

  late final NavigationEngine _engine;
  late final FloorPlanProvider _floorPlanProvider;
  late final bool _ownsFloorPlanProvider;
  late Future<void> _initFuture;
  final TransformationController _transformationController =
      TransformationController();
  final GlobalKey _mapViewportKey = GlobalKey();

  int _selectedFloorId = -1; // Fakülte Ana Girişi (-1. Kat)

  MapNode? _startNode;
  MapNode? _endNode;
  bool _accessibleOnly = false;
  NavigationRoute? _activeRoute;
  int _activeStepIndex = 0;
  String? _routeError;

  @override
  void initState() {
    super.initState();
    _engine = widget.engine ?? NavigationEngine();
    _ownsFloorPlanProvider = widget.floorPlanProvider == null;
    _floorPlanProvider = widget.floorPlanProvider ?? FloorPlanProvider();
    _initFuture = _initializeEngine();
  }

  Future<void> _initializeEngine() async {
    if (!_engine.isInitialized) {
      await _engine.init();
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    if (_ownsFloorPlanProvider) {
      _floorPlanProvider.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStartNode() async {
    var openQrAfterClose = false;
    final picked = await PlacePickerSheet.show(
      context,
      engine: _engine,
      title: 'Başlangıç Konumu Seç',
      isStartSelection: true,
      onQrScanRequested: () {
        openQrAfterClose = true;
        Navigator.of(context).pop();
      },
    );
    if (!mounted) return;
    if (openQrAfterClose) {
      await _scanQrForStart();
      return;
    }
    if (picked == null) return;
    setState(() {
      _startNode = picked;
      _selectedFloorId = picked.floorId;
      _transformationController.value = Matrix4.identity();
    });
    _recalculateIfReady();
  }

  Future<void> _pickEndNode() async {
    final picked = await PlacePickerSheet.show(
      context,
      engine: _engine,
      title: 'Hedef Konum Seç',
      isStartSelection: false,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _endNode = picked;
      if (_startNode == null) {
        _selectedFloorId = picked.floorId;
        _transformationController.value = Matrix4.identity();
      }
    });
    _recalculateIfReady();
  }

  Future<void> _scanQrForStart() async {
    if (!_engine.isInitialized) return;
    final scannedNode = await Navigator.of(context).push<MapNode>(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(engine: _engine),
      ),
    );
    if (!mounted || scannedNode == null) return;

    setState(() {
      _startNode = scannedNode;
      _selectedFloorId = scannedNode.floorId;
      _transformationController.value = Matrix4.identity();
    });
    _recalculateIfReady();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Konumunuz QR ile belirlendi: ${scannedNode.label}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _swapEndpoints() {
    if (_startNode == null && _endNode == null) return;
    setState(() {
      final tmp = _startNode;
      _startNode = _endNode;
      _endNode = tmp;
    });
    _recalculateIfReady();
  }

  void _toggleAccessibleOnly(bool value) {
    setState(() => _accessibleOnly = value);
    _recalculateIfReady();
  }

  void _clearNavigation() {
    setState(() {
      _startNode = null;
      _endNode = null;
      _activeRoute = null;
      _activeStepIndex = 0;
      _routeError = null;
      _transformationController.value = Matrix4.identity();
    });
  }

  void _recalculateIfReady() {
    final start = _startNode;
    final end = _endNode;
    if (start == null || end == null) {
      setState(() {
        _activeRoute = null;
        _activeStepIndex = 0;
        _routeError = null;
      });
      return;
    }

    final route = _engine.calculateRoute(
      startId: start.id,
      endId: end.id,
      accessibleOnly: _accessibleOnly,
    );

    setState(() {
      if (route == null) {
        _activeRoute = null;
        _activeStepIndex = 0;
        _routeError = _accessibleOnly
            ? 'Engelsiz rota (asansör öncelikli) ile bu iki nokta arasında ulaşım bulunamadı.'
            : 'Seçilen başlangıç ve hedef arasında ulaşılabilir bir rota bulunamadı.';
      } else {
        _activeRoute = route;
        _activeStepIndex = 0;
        _routeError = null;
        if (route.path.isNotEmpty) {
          _selectedFloorId = route.path.first.floorId;
          _transformationController.value = Matrix4.identity();
        }
      }
    });
  }

  void _selectFloor(int floorId) {
    setState(() {
      _selectedFloorId = floorId;
      _transformationController.value = Matrix4.identity();

      final route = _activeRoute;
      if (route != null) {
        final matchIdx = route.steps.indexWhere((s) => s.floorId == floorId);
        if (matchIdx != -1) {
          _activeStepIndex = matchIdx;
        }
      }
    });
  }

  void _onStepChanged(int index, RouteStep step) {
    setState(() {
      _activeStepIndex = index;
      final floorChanged = _selectedFloorId != step.floorId;
      _selectedFloorId = step.floorId;
      if (floorChanged) {
        _transformationController.value = Matrix4.identity();
      }
    });
  }

  void _zoomBy(double factor) {
    final current = _transformationController.value.clone();
    final currentScale = current.getMaxScaleOnAxis();
    final targetScale = (currentScale * factor).clamp(0.8, 6.0);
    final appliedFactor = targetScale / currentScale;

    final box =
        _mapViewportKey.currentContext?.findRenderObject() as RenderBox?;
    final center = box != null
        ? Offset(box.size.width / 2, box.size.height / 2)
        : Offset.zero;

    final next = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0.0, 1.0)
      ..scaleByDouble(appliedFactor, appliedFactor, 1.0, 1.0)
      ..translateByDouble(-center.dx, -center.dy, 0.0, 1.0)
      ..multiply(current);
    _transformationController.value = next;
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  Future<void> _openCampusSitePlan() async {
    final pickedFloor = await CampusSitePlanDialog.show(
      context,
      currentFloorId: _selectedFloorId,
      activeRoute: _activeRoute,
    );
    if (!mounted || pickedFloor == null) return;
    _selectFloor(pickedFloor);
  }

  List<int> _orderedRouteFloors(NavigationRoute route) {
    final floors = <int>[];
    for (final node in route.path) {
      if (floors.isEmpty || floors.last != node.floorId) {
        floors.add(node.floorId);
      }
    }
    return floors;
  }

  String? get _highlightedNodeId {
    final route = _activeRoute;
    if (route == null || route.steps.isEmpty) return null;
    final safeIdx = _activeStepIndex.clamp(0, route.steps.length - 1);
    return route.steps[safeIdx].node.id;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasBg,
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.navyPrimary),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 44,
                      color: AppColors.targetCoral,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Harita verisi yüklenemedi',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() => _initFuture = _initializeEngine());
                      },
                      child: const Text('Tekrar Dene'),
                    ),
                  ],
                ),
              ),
            );
          }

          final buildingData = _engine.buildingData;
          final isDesktop =
              MediaQuery.sizeOf(context).width >= _desktopBreakpoint;

          return isDesktop
              ? _buildDesktopLayout(buildingData)
              : _buildMobileLayout(buildingData);
        },
      ),
    );
  }

  // ===========================================================================
  // GENİŞ EKRAN / TABLET DÜZENİ (width >= 840px)
  // ===========================================================================
  Widget _buildDesktopLayout(BuildingData buildingData) {
    return Row(
      children: [
        // Sol İnce Lacivert Navigasyon Şeridi (68px, #132347)
        Container(
          width: 68,
          color: AppColors.navyPrimary,
          child: SafeArea(
            right: false,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.navigation_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'KAT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: Colors.white54,
                  ),
                ),
                const SizedBox(height: 8),
                for (final floorId in _floorsTopDown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: _RailFloorButton(
                      floorId: floorId,
                      isSelected: _selectedFloorId == floorId,
                      onTap: () => _selectFloor(floorId),
                    ),
                  ),
                const Spacer(),
                const Divider(
                  color: Colors.white12,
                  indent: 14,
                  endIndent: 14,
                ),
                const SizedBox(height: 6),
                IconButton(
                  tooltip: 'Vaziyet Planı (Kroki)',
                  onPressed: _openCampusSitePlan,
                  icon: const Icon(
                    Icons.map_outlined,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(height: 4),
                IconButton(
                  tooltip: 'QR ile Konum Belirle',
                  onPressed: _scanQrForStart,
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),

        // Sağ Ana Alan: Üst Araç Çubuğu + Engelsiz Harita Alanı & Sağ Rota Paneli
        Expanded(
          child: Column(
            children: [
              // Üst Araç Çubuğu
              Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceWhite,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 280,
                      child: InkWell(
                        onTap: _pickEndNode,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.canvasBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _endNode?.label ??
                                      'Derslik, laboratuvar veya birim ara...',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _endNode != null
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    fontWeight: _endNode != null
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        '${buildingData.buildingName} · ${buildingData.floorNameFor(_selectedFloorId)}',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 16.5,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.accessible,
                      size: 18,
                      color: AppColors.navyPrimary,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Engelsiz Rota',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Switch(
                      value: _accessibleOnly,
                      onChanged: _toggleAccessibleOnly,
                    ),
                  ],
                ),
              ),

              // Harita Alanı (Solda tam görünür) + Sağ Yüzen Rota Paneli (320px)
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Stack(
                        key: _mapViewportKey,
                        children: [
                          Positioned.fill(
                            child: InteractiveFloorMap(
                              buildingData: buildingData,
                              floorId: _selectedFloorId,
                              floorPlanProvider: _floorPlanProvider,
                              activeRoute: _activeRoute,
                              highlightedNodeId: _highlightedNodeId,
                              transformationController:
                                  _transformationController,
                              onFloorTransitionTap: _selectFloor,
                            ),
                          ),
                          if (_activeRoute != null)
                            Positioned(
                              top: 14,
                              left: 14,
                              child: _buildFloatingFloorStrip(
                                buildingData,
                                _activeRoute!,
                              ),
                            ),
                          Positioned(
                            right: 16,
                            bottom: 16,
                            child: _ZoomControls(
                              onZoomIn: () => _zoomBy(1.25),
                              onZoomOut: () => _zoomBy(0.8),
                              onReset: _resetZoom,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
                      child: SizedBox(
                        width: 320,
                        child: _buildDesktopRoutePanel(buildingData),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopRoutePanel(BuildingData buildingData) {
    final targetTitle = _endNode?.label ?? 'Rota Planlayıcı';
    final targetSubtitle = _endNode != null
        ? '${_endNode!.areaLabel} · ${buildingData.floorNameFor(_endNode!.floorId)}'
        : 'Başlangıç ve hedef seçerek yol tarifi alın';
    final hasAnySelection =
        _startNode != null || _endNode != null || _activeRoute != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.navyPrimary,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  targetTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontDisplay,
                    fontFamilyFallback: AppTheme.fontFallbacks,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  targetSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Yol Tarifi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (hasAnySelection) ...[
                      InkWell(
                        onTap: _swapEndpoints,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.swap_vert,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: _clearNavigation,
                        child: const Text(
                          'Temizle',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.targetCoral,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                _DirectionEndpointRow(
                  dotColor: AppColors.startEmerald,
                  isHollow: false,
                  label: _startNode?.label ?? 'Neredesiniz?',
                  isPlaceholder: _startNode == null,
                  onTap: _pickStartNode,
                ),
                const SizedBox(height: 8),
                _DirectionEndpointRow(
                  dotColor: AppColors.routeBlue,
                  isHollow: true,
                  label: _endNode?.label ?? 'Nereye Gideceksiniz?',
                  isPlaceholder: _endNode == null,
                  onTap: _pickEndNode,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          Expanded(
            child: _routeError != null
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: _buildInlineError(_routeError!),
                  )
                : _activeRoute == null
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'Yol tarifi adımları burada görünecektir.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: _activeRoute!.steps.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: 46,
                          color: AppColors.borderSubtle,
                        ),
                        itemBuilder: (context, index) {
                          final step = _activeRoute!.steps[index];
                          final isCurrent = index == _activeStepIndex;
                          return InkWell(
                            onTap: () => _onStepChanged(index, step),
                            child: Container(
                              color: isCurrent
                                  ? AppColors.routeBlueSoft
                                  : Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? AppColors.routeBlue
                                          : AppColors.canvasBg,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isCurrent
                                            ? AppColors.routeBlue
                                            : AppColors.wallInner,
                                      ),
                                    ),
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isCurrent
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          step.instruction,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isCurrent
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: AppColors.textPrimary,
                                            height: 1.25,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${step.node.areaLabel} · ${buildingData.floorNameFor(step.floorId)}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              onPressed: _scanQrForStart,
              icon: const Icon(Icons.qr_code_scanner, size: 17),
              label: const Text(
                'QR ile Başlangıç Belirle',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MOBİL EKRAN DÜZENİ (width < 840px)
  // ===========================================================================
  Widget _buildMobileLayout(BuildingData buildingData) {
    final hasAnySelection =
        _startNode != null || _endNode != null || _activeRoute != null;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buildingData.buildingName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontDisplay,
                              fontFamilyFallback: AppTheme.fontFallbacks,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                          Text(
                            buildingData.floorNameFor(_selectedFloorId),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Vaziyet Planı (Kroki)',
                      onPressed: _openCampusSitePlan,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.map_outlined,
                        size: 20,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'QR ile Konum Belirle',
                      onPressed: _scanQrForStart,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.qr_code_scanner,
                        size: 20,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          _MobilePlaceField(
                            dotColor: AppColors.startEmerald,
                            isHollow: false,
                            placeholder: 'Neredesiniz?',
                            value: _startNode?.label,
                            onTap: _pickStartNode,
                          ),
                          const SizedBox(height: 6),
                          _MobilePlaceField(
                            dotColor: AppColors.routeBlue,
                            isHollow: true,
                            placeholder: 'Nereye Gideceksiniz?',
                            value: _endNode?.label,
                            onTap: _pickEndNode,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: _swapEndpoints,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 36,
                        height: 76,
                        decoration: BoxDecoration(
                          color: AppColors.canvasBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: const Icon(
                          Icons.swap_vert,
                          size: 19,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.accessible,
                      size: 17,
                      color: AppColors.navyPrimary,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Engelsiz Rota',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        value: _accessibleOnly,
                        onChanged: _toggleAccessibleOnly,
                      ),
                    ),
                    if (hasAnySelection)
                      TextButton(
                        onPressed: _clearNavigation,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.targetCoral,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Temizle'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_activeRoute != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildFloatingFloorStrip(
                  buildingData,
                  _activeRoute!,
                ),
              ),
            ),
          Expanded(
            child: Stack(
              key: _mapViewportKey,
              children: [
                Positioned.fill(
                  child: InteractiveFloorMap(
                    buildingData: buildingData,
                    floorId: _selectedFloorId,
                    floorPlanProvider: _floorPlanProvider,
                    activeRoute: _activeRoute,
                    highlightedNodeId: _highlightedNodeId,
                    transformationController: _transformationController,
                    onFloorTransitionTap: _selectFloor,
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final floorId in _floorsTopDown)
                          _CompactFloorPill(
                            floorId: floorId,
                            isSelected: _selectedFloorId == floorId,
                            onTap: () => _selectFloor(floorId),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: _ZoomControls(
                    onZoomIn: () => _zoomBy(1.25),
                    onZoomOut: () => _zoomBy(0.8),
                    onReset: _resetZoom,
                  ),
                ),
              ],
            ),
          ),
          if (_routeError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: _buildInlineError(_routeError!),
            ),
          if (_activeRoute != null)
            RouteStepCards(
              buildingData: buildingData,
              steps: _activeRoute!.steps,
              currentIndex: _activeStepIndex,
              onStepChanged: _onStepChanged,
            ),
        ],
      ),
    );
  }

  Widget _buildFloatingFloorStrip(
    BuildingData buildingData,
    NavigationRoute route,
  ) {
    final floors = _orderedRouteFloors(route);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < floors.length; i++) ...[
              InkWell(
                onTap: () => _selectFloor(floors[i]),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: floors[i] == _selectedFloorId
                        ? AppColors.navyPrimary
                        : AppColors.canvasBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    buildingData.floorNameFor(floors[i]),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: floors[i] == _selectedFloorId
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (i < floors.length - 1)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5),
                  child: Icon(
                    Icons.arrow_forward,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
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
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF9F1239),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailFloorButton extends StatelessWidget {
  const _RailFloorButton({
    required this.floorId,
    required this.isSelected,
    required this.onTap,
  });

  final int floorId;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 44,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$floorId',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? AppColors.navyPrimary : Colors.white70,
          ),
        ),
      ),
    );
  }
}

class _CompactFloorPill extends StatelessWidget {
  const _CompactFloorPill({
    required this.floorId,
    required this.isSelected,
    required this.onTap,
  });

  final int floorId;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        width: 34,
        height: 30,
        margin: const EdgeInsets.symmetric(vertical: 1.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.navyPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          '$floorId',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ZoomIconButton(
            tooltip: 'Yakınlaştır',
            icon: Icons.add,
            onTap: onZoomIn,
          ),
          const SizedBox(
            width: 36,
            child: Divider(height: 1, color: AppColors.borderSubtle),
          ),
          _ZoomIconButton(
            tooltip: 'Uzaklaştır',
            icon: Icons.remove,
            onTap: onZoomOut,
          ),
          const SizedBox(
            width: 36,
            child: Divider(height: 1, color: AppColors.borderSubtle),
          ),
          _ZoomIconButton(
            tooltip: 'Görünümü Sıfırla',
            icon: Icons.center_focus_strong_outlined,
            onTap: onReset,
          ),
        ],
      ),
    );
  }
}

class _ZoomIconButton extends StatelessWidget {
  const _ZoomIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 34,
          child: Icon(icon, size: 18, color: AppColors.navyPrimary),
        ),
      ),
    );
  }
}

class _DirectionEndpointRow extends StatelessWidget {
  const _DirectionEndpointRow({
    required this.dotColor,
    required this.isHollow,
    required this.label,
    required this.isPlaceholder,
    required this.onTap,
  });

  final Color dotColor;
  final bool isHollow;
  final String label;
  final bool isPlaceholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.canvasBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isHollow ? Colors.white : dotColor,
                border:
                    isHollow ? Border.all(color: dotColor, width: 2.5) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      isPlaceholder ? FontWeight.w400 : FontWeight.w600,
                  color: isPlaceholder
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'Düzenle',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.routeBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobilePlaceField extends StatelessWidget {
  const _MobilePlaceField({
    required this.dotColor,
    required this.isHollow,
    required this.placeholder,
    required this.value,
    required this.onTap,
  });

  final Color dotColor;
  final bool isHollow;
  final String placeholder;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 35,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.canvasBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isHollow ? Colors.white : dotColor,
                border:
                    isHollow ? Border.all(color: dotColor, width: 2.2) : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasValue ? value! : placeholder,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                  color: hasValue
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const Icon(
              Icons.search,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
