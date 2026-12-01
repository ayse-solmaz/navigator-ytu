import 'package:flutter/material.dart';

import '../core/models/graph_models.dart';
import '../core/navigation_engine.dart';
import '../core/services/floor_plan_provider.dart';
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
  static const List<int> _allFloors = [-1, 0, 1, 2, 3];

  late final NavigationEngine _engine;
  late final FloorPlanProvider _floorPlanProvider;
  late final bool _ownsFloorPlanProvider;
  late Future<void> _initFuture;
  final TransformationController _transformationController =
      TransformationController();

  BlockId _selectedBlock = BlockId.C;
  int _selectedFloor = 0;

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
      _selectedBlock = picked.block;
      _selectedFloor = picked.floor;
      _transformationController.value = Matrix4.identity();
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
      _selectedBlock = scannedNode.block;
      _selectedFloor = scannedNode.floor;
      _transformationController.value = Matrix4.identity();
    });
    _recalculateIfReady();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Konumunuz QR ile belirlendi: ${scannedNode.name}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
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
    });
    _recalculateIfReady();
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
    setState(() {
      _accessibleOnly = value;
    });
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
            ? 'Engelsiz rota (asansör öncelikli) ile bu iki nokta arasında ulaşım bulunamadı. Engelsiz Mod\'u kapatıp tekrar deneyebilirsiniz.'
            : 'Seçilen başlangıç ve hedef arasında ulaşılabilir bir rota bulunamadı.';
      } else {
        _activeRoute = route;
        _activeStepIndex = 0;
        _routeError = null;
        if (route.path.isNotEmpty) {
          _selectedBlock = route.path.first.block;
          _selectedFloor = route.path.first.floor;
          _transformationController.value = Matrix4.identity();
        }
      }
    });
  }

  void _selectBlock(BlockId block) {
    setState(() {
      _selectedBlock = block;
      if (!block.floors.contains(_selectedFloor)) {
        _selectedFloor = 0;
      }
      _transformationController.value = Matrix4.identity();
    });
  }

  void _selectFloor(int floor) {
    setState(() {
      _selectedFloor = floor;
      _transformationController.value = Matrix4.identity();
    });
  }

  void _jumpToSegment(FloorSegmentKey segment) {
    setState(() {
      _selectedBlock = segment.block;
      _selectedFloor = segment.floor;
      _transformationController.value = Matrix4.identity();

      final route = _activeRoute;
      if (route != null) {
        final matchIdx = route.steps.indexWhere(
          (s) => s.block == segment.block && s.floor == segment.floor,
        );
        if (matchIdx != -1) {
          _activeStepIndex = matchIdx;
        }
      }
    });
  }

  void _onStepChanged(int index, RouteStep step) {
    setState(() {
      _activeStepIndex = index;
      final segmentChanged =
          _selectedBlock != step.block || _selectedFloor != step.floor;
      _selectedBlock = step.block;
      _selectedFloor = step.floor;
      if (segmentChanged) {
        _transformationController.value = Matrix4.identity();
      }
    });
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  Future<void> _openCampusSitePlan() async {
    final pickedBlock = await CampusSitePlanDialog.show(
      context,
      currentBlock: _selectedBlock,
      activeRoute: _activeRoute,
    );
    if (!mounted || pickedBlock == null) return;
    setState(() {
      _selectedBlock = pickedBlock;
      _selectedFloor = 0;
      _transformationController.value = Matrix4.identity();
    });
  }

  List<FloorSegmentKey> _orderedRouteSegments(NavigationRoute route) {
    final segments = <FloorSegmentKey>[];
    for (final node in route.path) {
      final key = FloorSegmentKey(node.block, node.floor);
      if (segments.isEmpty || segments.last != key) {
        segments.add(key);
      }
    }
    return segments;
  }

  String _floorLabel(int floor) {
    if (floor == 0) return 'Zemin (0)';
    return 'Kat $floor';
  }

  String? get _highlightedNodeId {
    final route = _activeRoute;
    if (route == null || route.steps.isEmpty) return null;
    final safeIdx = _activeStepIndex.clamp(0, route.steps.length - 1);
    return route.steps[safeIdx].node.id;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fakülte Navigasyon',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            Text(
              _selectedBlock.displayName,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: OutlinedButton.icon(
              onPressed: _openCampusSitePlan,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF38BDF8),
                side: const BorderSide(color: Color(0x6638BDF8)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.map_rounded, size: 17),
              label: Text(
                MediaQuery.sizeOf(context).width >= 520
                    ? 'Vaziyet Planı (Kroki)'
                    : 'Kroki',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'QR ile Konum Belirle',
            onPressed: _scanQrForStart,
            icon: const Icon(Icons.qr_code_scanner),
          ),
          IconButton(
            tooltip: 'Görünümü Sıfırla',
            onPressed: _resetZoom,
            icon: const Icon(Icons.center_focus_strong_rounded),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Harita verisi yüklenemedi',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _initFuture = _initializeEngine();
                        });
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tekrar Dene'),
                    ),
                  ],
                ),
              ),
            );
          }

          final buildingData = _engine.buildingData;
          final floorNodes =
              buildingData.nodesFor(_selectedBlock, _selectedFloor);

          return Column(
            children: [
              _buildTopNavigationCard(),
              if (_activeRoute != null)
                _buildRouteSegmentStrip(_activeRoute!)
              else
                _buildBrowseSelectors(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A101E),
                        border: Border.all(color: const Color(0xFF24324B)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(
                        children: [
                          InteractiveFloorMap(
                            buildingData: buildingData,
                            block: _selectedBlock,
                            floor: _selectedFloor,
                            floorPlanProvider: _floorPlanProvider,
                            activeRoute: _activeRoute,
                            highlightedNodeId: _highlightedNodeId,
                            transformationController: _transformationController,
                            onTransitionTap: _jumpToSegment,
                          ),
                          if (floorNodes.isEmpty)
                            IgnorePointer(
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC162033),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFF334155),
                                    ),
                                  ),
                                  child: Text(
                                    '${_selectedBlock.shortName} • ${_floorLabel(_selectedFloor)} için henüz düğüm verisi yok',
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_routeError != null) _buildRouteErrorCard(_routeError!),
              if (_activeRoute != null)
                RouteStepCards(
                  steps: _activeRoute!.steps,
                  currentIndex: _activeStepIndex,
                  onStepChanged: _onStepChanged,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopNavigationCard() {
    final hasAnySelection =
        _startNode != null || _endNode != null || _activeRoute != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: const BoxDecoration(
        color: Color(0xFF111A2E),
        border: Border(
          bottom: BorderSide(color: Color(0xFF1F2D45)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _PlaceSelectorTile(
                      icon: Icons.trip_origin_rounded,
                      iconColor: const Color(0xFF10B981),
                      placeholder: 'Neredesiniz?',
                      selectedNode: _startNode,
                      onTap: _pickStartNode,
                    ),
                    const SizedBox(height: 6),
                    _PlaceSelectorTile(
                      icon: Icons.flag_rounded,
                      iconColor: const Color(0xFFF43F5E),
                      placeholder: 'Nereye Gideceksiniz?',
                      selectedNode: _endNode,
                      onTap: _pickEndNode,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: const Color(0xFF162238),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _swapEndpoints,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 82,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF2B3B58)),
                    ),
                    child: const Icon(
                      Icons.swap_vert_rounded,
                      color: Color(0xFF38BDF8),
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.accessible_rounded,
                size: 18,
                color: Color(0xFF2DD4BF),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Engelsiz Rota (Asansör Öncelikli)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFE2E8F0),
                  ),
                ),
              ),
              Switch(
                value: _accessibleOnly,
                onChanged: _toggleAccessibleOnly,
              ),
              if (hasAnySelection) ...[
                const SizedBox(width: 4),
                TextButton(
                  onPressed: _clearNavigation,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFDA4AF),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Temizle'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBrowseSelectors() {
    final availableFloors = _selectedBlock.floors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        color: Color(0xFF0E1729),
        border: Border(
          bottom: BorderSide(color: Color(0xFF1F2D45)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const _SelectorLabel(label: 'Blok'),
                const SizedBox(width: 8),
                for (final block in BlockId.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${block.name} Blok'),
                      selected: _selectedBlock == block,
                      onSelected: (_) => _selectBlock(block),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const _SelectorLabel(label: 'Kat'),
                const SizedBox(width: 8),
                for (final floor in _allFloors)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(floor == 0 ? '0 (Zemin)' : '$floor'),
                      selected: _selectedFloor == floor,
                      onSelected: availableFloors.contains(floor)
                          ? (_) => _selectFloor(floor)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteSegmentStrip(NavigationRoute route) {
    final segments = _orderedRouteSegments(route);
    final currentKey = FloorSegmentKey(_selectedBlock, _selectedFloor);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF0E1729),
        border: Border(
          bottom: BorderSide(color: Color(0xFF1F2D45)),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(
              Icons.route_rounded,
              size: 16,
              color: Color(0xFF2DD4BF),
            ),
            const SizedBox(width: 8),
            for (var i = 0; i < segments.length; i++) ...[
              _RouteSegmentChip(
                segment: segments[i],
                isSelected: segments[i] == currentKey,
                onTap: () => _jumpToSegment(segments[i]),
              ),
              if (i < segments.length - 1)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '➔',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRouteErrorCard(String message) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x2BF43F5E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x99F43F5E)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFFDA4AF),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFFFECDD3),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceSelectorTile extends StatelessWidget {
  const _PlaceSelectorTile({
    required this.icon,
    required this.iconColor,
    required this.placeholder,
    required this.selectedNode,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String placeholder;
  final MapNode? selectedNode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = selectedNode != null;
    return Material(
      color: const Color(0xFF0D1526),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: hasValue
                  ? iconColor.withValues(alpha: 0.55)
                  : const Color(0xFF2B3B58),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasValue
                      ? '${selectedNode!.name} (${selectedNode!.block.name} · Kat ${selectedNode!.floor})'
                      : placeholder,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    color: hasValue
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
              const Icon(
                Icons.search_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteSegmentChip extends StatelessWidget {
  const _RouteSegmentChip({
    required this.segment,
    required this.isSelected,
    required this.onTap,
  });

  final FloorSegmentKey segment;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFF0F766E) : const Color(0xFF162238),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF2DD4BF)
                  : const Color(0xFF2B3B58),
            ),
          ),
          child: Text(
            '${segment.block.name} · Kat ${segment.floor}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFFCBD5E1),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorLabel extends StatelessWidget {
  const _SelectorLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }
}
