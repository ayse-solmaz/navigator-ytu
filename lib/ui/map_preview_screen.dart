import 'package:flutter/material.dart';

import '../core/models/graph_models.dart';
import '../core/navigation_engine.dart';
import '../core/services/floor_plan_provider.dart';
import 'widgets/interactive_floor_map.dart';

class MapPreviewScreen extends StatefulWidget {
  const MapPreviewScreen({
    super.key,
    this.engine,
    this.floorPlanProvider,
  });

  final NavigationEngine? engine;
  final FloorPlanProvider? floorPlanProvider;

  @override
  State<MapPreviewScreen> createState() => _MapPreviewScreenState();
}

class _MapPreviewScreenState extends State<MapPreviewScreen> {
  static const List<int> _allFloors = [-1, 0, 1, 2, 3];

  late final NavigationEngine _engine;
  late final FloorPlanProvider _floorPlanProvider;
  late final bool _ownsFloorPlanProvider;
  late Future<void> _initFuture;
  final TransformationController _transformationController =
      TransformationController();

  BlockId _selectedBlock = BlockId.C;
  int _selectedFloor = 0;

  String? _startNodeId;
  String? _endNodeId;
  bool _accessibleOnly = false;
  NavigationRoute? _activeRoute;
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
    final places = _engine.allPlaceNodes;
    if (places.isNotEmpty) {
      _startNodeId ??= places.any((n) => n.id == 'f_0_entrance')
          ? 'f_0_entrance'
          : places.first.id;
      _endNodeId ??= places.any((n) => n.id == 'c_1_106')
          ? 'c_1_106'
          : places.last.id;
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

  void _jumpToSegment(FloorSegmentKey segment) {
    setState(() {
      _selectedBlock = segment.block;
      _selectedFloor = segment.floor;
      _transformationController.value = Matrix4.identity();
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

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  void _calculateRoute() {
    final startId = _startNodeId;
    final endId = _endNodeId;
    if (startId == null || endId == null) return;

    final route = _engine.calculateRoute(
      startId: startId,
      endId: endId,
      accessibleOnly: _accessibleOnly,
    );

    setState(() {
      if (route == null) {
        _activeRoute = null;
        _routeError = 'Seçilen noktalar arasında uygun rota bulunamadı.';
      } else {
        _activeRoute = route;
        _routeError = null;
        if (route.path.isNotEmpty) {
          _selectedBlock = route.path.first.block;
          _selectedFloor = route.path.first.floor;
          _transformationController.value = Matrix4.identity();
        }
      }
    });
  }

  void _clearRoute() {
    setState(() {
      _activeRoute = null;
      _routeError = null;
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
              'Fakülte İç Mekan Haritası',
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
          final floorEdges =
              buildingData.intraFloorEdgesFor(_selectedBlock, _selectedFloor);

          return Column(
            children: [
              _buildSelectors(context),
              if (_activeRoute != null) _buildRouteSegmentStrip(_activeRoute!),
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
              _buildRouteTestPanel(context),
              _buildStatusBar(
                context,
                nodeCount: floorNodes.length,
                edgeCount: floorEdges.length,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSelectors(BuildContext context) {
    final availableFloors = _selectedBlock.floors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF111A2E),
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
          const SizedBox(height: 8),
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

  Widget _buildRouteTestPanel(BuildContext context) {
    final places = _engine.allPlaceNodes;
    if (places.isEmpty) return const SizedBox.shrink();

    final dropdownItems = places
        .map(
          (node) => DropdownMenuItem<String>(
            value: node.id,
            child: Text(
              '[${node.block.name}/${node.floor}] ${node.name}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        )
        .toList(growable: false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0F182B),
        border: Border(
          top: BorderSide(color: Color(0xFF1F2D45)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _startNodeId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Başlangıç',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: dropdownItems,
                  onChanged: (value) => setState(() => _startNodeId = value),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _endNodeId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Hedef',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: dropdownItems,
                  onChanged: (value) => setState(() => _endNodeId = value),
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
              const Text(
                'Engelsiz Mod',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 4),
              Switch(
                value: _accessibleOnly,
                onChanged: (val) => setState(() => _accessibleOnly = val),
              ),
              const Spacer(),
              if (_activeRoute != null || _routeError != null)
                IconButton(
                  tooltip: 'Rotayı Temizle',
                  onPressed: _clearRoute,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              FilledButton.icon(
                onPressed: _calculateRoute,
                icon: const Icon(Icons.alt_route_rounded, size: 18),
                label: const Text('Rota Hesapla'),
              ),
            ],
          ),
          if (_routeError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x33F43F5E),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0x99F43F5E)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFFDA4AF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _routeError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFFECDD3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_activeRoute != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 108),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF132038),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x662DD4BF)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _activeRoute!.steps.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 8,
                  color: Color(0xFF1E293B),
                ),
                itemBuilder: (context, index) {
                  final step = _activeRoute!.steps[index];
                  final icon = step.isBlockChange
                      ? Icons.compare_arrows_rounded
                      : step.isFloorChange
                          ? Icons.stairs_rounded
                          : index == 0
                              ? Icons.trip_origin_rounded
                              : Icons.flag_rounded;
                  return InkWell(
                    onTap: () =>
                        _jumpToSegment(FloorSegmentKey(step.block, step.floor)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(icon, size: 15, color: const Color(0xFF2DD4BF)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${index + 1}. ${step.instruction}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                          Text(
                            '${step.block.name}/${step.floor}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(
    BuildContext context, {
    required int nodeCount,
    required int edgeCount,
  }) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: Color(0xFF111A2E),
          border: Border(
            top: BorderSide(color: Color(0xFF1F2D45)),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.layers_rounded,
              size: 16,
              color: Color(0xFF38BDF8),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${_selectedBlock.shortName} • ${_floorLabel(_selectedFloor)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFE2E8F0),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Text(
                '$nodeCount düğüm • $edgeCount bağlantı',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ),
          ],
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
