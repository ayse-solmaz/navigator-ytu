import 'models/graph_models.dart';
import 'services/graph_loader.dart';
import 'services/graph_validator.dart';
import 'services/pathfinder.dart';
import 'services/place_search_service.dart';

class NavigationEngine {
  NavigationEngine({
    GraphLoader? loader,
    GraphValidator? validator,
    PlaceSearchService? searchService,
  })  : _loader = loader ?? GraphLoader(),
        _validator = validator ?? const GraphValidator(),
        _searchService = searchService ?? const PlaceSearchService();

  final GraphLoader _loader;
  final GraphValidator _validator;
  final PlaceSearchService _searchService;

  BuildingData? _buildingData;
  Pathfinder? _pathfinder;
  List<String> _validationWarnings = const [];

  bool get isInitialized => _buildingData != null;

  BuildingData get buildingData {
    final data = _buildingData;
    if (data == null) {
      throw StateError(
        'NavigationEngine henüz başlatılmadı. Önce init() çağırın.',
      );
    }
    return data;
  }

  List<String> get validationWarnings => _validationWarnings;

  List<MapNode> get allPlaceNodes {
    final sorted = buildingData.nodes
        .where((n) => n.type != NodeType.corridor)
        .toList();
    sorted.sort((a, b) {
      final floorCmp = a.floorId.compareTo(b.floorId);
      if (floorCmp != 0) return floorCmp;
      return a.label.compareTo(b.label);
    });
    return List.unmodifiable(sorted);
  }

  Future<void> init() async {
    final data = await _loader.load();
    _buildingData = data;
    _validationWarnings = _validator.validate(data);
    _pathfinder = Pathfinder(data);
  }

  NavigationRoute? calculateRoute({
    required String startId,
    required String endId,
    bool accessibleOnly = false,
  }) {
    final finder = _pathfinder;
    if (finder == null) {
      throw StateError(
        'NavigationEngine henüz başlatılmadı. Önce init() çağırın.',
      );
    }
    return finder.findRoute(
      startId: startId,
      endId: endId,
      accessibleOnly: accessibleOnly,
    );
  }

  List<MapNode> searchPlaces(String query, {String? category}) {
    return _searchService.search(buildingData, query, category: category);
  }

  /// Okunan QR metnini `trim()` uygulayarak hem `node.qrCode` hem de `node.id`
  /// alanlarıyla büyük/küçük harf duyarsız eşleştirir.
  MapNode? findNodeByQr(String rawCode) {
    final normalized = rawCode.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    for (final node in buildingData.nodes) {
      final qr = node.qrCode?.trim().toLowerCase();
      if (qr != null && qr.isNotEmpty && qr == normalized) {
        return node;
      }
      if (node.id.trim().toLowerCase() == normalized) {
        return node;
      }
    }
    return null;
  }
}
