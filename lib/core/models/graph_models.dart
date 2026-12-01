// ignore_for_file: constant_identifier_names

enum BlockId { D, C, B, A }

extension BlockIdExtension on BlockId {
  String get displayName {
    switch (this) {
      case BlockId.D:
        return 'D Blok - Bilgisayar Mühendisliği';
      case BlockId.C:
        return 'C Blok - Elektrik Mühendisliği';
      case BlockId.B:
        return 'B Blok - Elektronik ve Haberleşme Mühendisliği';
      case BlockId.A:
        return 'A Blok - Kontrol ve Otomasyon Mühendisliği';
    }
  }

  String get shortName => '$name Blok';

  static BlockId? tryFromNodeId(String id) {
    final upper = id.trim().toUpperCase();
    if (upper.startsWith('D_')) return BlockId.D;
    if (upper.startsWith('C_')) return BlockId.C;
    if (upper.startsWith('B_')) return BlockId.B;
    if (upper.startsWith('A_')) return BlockId.A;
    return null;
  }
}

enum NodeType {
  room,
  lab,
  amfi,
  office,
  corridor,
  stairs,
  elevator,
  entrance,
  wc,
  conference,
  other,
}

extension NodeTypeExtension on NodeType {
  String get displayName {
    switch (this) {
      case NodeType.room:
        return 'Derslik';
      case NodeType.lab:
        return 'Laboratuvar';
      case NodeType.amfi:
        return 'Amfi';
      case NodeType.office:
        return 'Ofis / İdari';
      case NodeType.corridor:
        return 'Koridor';
      case NodeType.stairs:
        return 'Merdiven';
      case NodeType.elevator:
        return 'Asansör';
      case NodeType.entrance:
        return 'Giriş';
      case NodeType.wc:
        return 'WC';
      case NodeType.conference:
        return 'Konferans Salonu';
      case NodeType.other:
        return 'Diğer';
    }
  }

  static NodeType fromString(String value) {
    final normalized = value.trim();
    return NodeType.values.firstWhere(
      (t) => t.name == normalized,
      orElse: () => NodeType.other,
    );
  }
}

enum TransitionType {
  corridor,
  stairs,
  elevator,
  gallery,
}

extension TransitionTypeExtension on TransitionType {
  String get displayName {
    switch (this) {
      case TransitionType.corridor:
        return 'Koridor';
      case TransitionType.stairs:
        return 'Merdiven';
      case TransitionType.elevator:
        return 'Asansör';
      case TransitionType.gallery:
        return 'Ana Galeri Geçişi';
    }
  }

  static TransitionType fromString(String value) {
    final normalized = value.trim();
    return TransitionType.values.firstWhere(
      (t) => t.name == normalized,
      orElse: () => TransitionType.corridor,
    );
  }
}

class FloorInfo {
  const FloorInfo({
    required this.floorId,
    required this.floorName,
    required this.imageAsset,
    required this.width,
    required this.height,
  });

  final int floorId;
  final String floorName;
  final String imageAsset;
  final int width;
  final int height;

  double get aspectRatio => height > 0 ? width / height : 1.5;

  factory FloorInfo.fromJson(Map<String, dynamic> json) {
    return FloorInfo(
      floorId: (json['floor_id'] as num).toInt(),
      floorName: json['floor_name'] as String,
      imageAsset: json['image_asset'] as String,
      width: (json['width'] as num?)?.toInt() ?? 2400,
      height: (json['height'] as num?)?.toInt() ?? 1600,
    );
  }
}

class MapNode {
  const MapNode({
    required this.id,
    required this.floorId,
    required this.x,
    required this.y,
    required this.type,
    required this.label,
    this.keywords = const [],
    this.qrCode,
  });

  final String id;
  final int floorId;
  final double x;
  final double y;
  final NodeType type;
  final String label;
  final List<String> keywords;
  final String? qrCode;

  /// Düğümün ait olduğu blok (`D`, `C`, `B`, `A`) veya ortak ana galeri için `null`.
  BlockId? get block => BlockIdExtension.tryFromNodeId(id);

  String get areaLabel => block?.shortName ?? 'Ortak Ana Galeri';

  factory MapNode.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'] as List<dynamic>? ?? const [];
    return MapNode(
      id: json['id'] as String,
      floorId: (json['floor_id'] as num).toInt(),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      type: NodeTypeExtension.fromString(json['type'] as String),
      label: json['label'] as String,
      keywords: rawKeywords.map((e) => e.toString()).toList(growable: false),
      qrCode: json['qr_code'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'floor_id': floorId,
        'x': x,
        'y': y,
        'type': type.name,
        'label': label,
        'keywords': keywords,
        'qr_code': qrCode,
      };
}

class MapEdge {
  const MapEdge({
    required this.from,
    required this.to,
    required this.weight,
    required this.isAccessible,
    required this.transitionType,
  });

  final String from;
  final String to;
  final double weight;
  final bool isAccessible;
  final TransitionType transitionType;

  factory MapEdge.fromJson(Map<String, dynamic> json) {
    final type = TransitionTypeExtension.fromString(
      json['transition_type'] as String? ?? 'corridor',
    );
    return MapEdge(
      from: json['from'] as String,
      to: json['to'] as String,
      weight: (json['weight'] as num).toDouble(),
      isAccessible:
          json['is_accessible'] as bool? ?? (type != TransitionType.stairs),
      transitionType: type,
    );
  }

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'weight': weight,
        'is_accessible': isAccessible,
        'transition_type': transitionType.name,
      };
}

class BuildingData {
  BuildingData({
    this.buildingName = 'Elektrik-Elektronik Fakültesi',
    required List<FloorInfo> floors,
    required List<MapNode> nodes,
    required List<MapEdge> edges,
  })  : floors = List.unmodifiable(floors),
        nodes = List.unmodifiable(nodes),
        edges = List.unmodifiable(edges),
        _nodeIndex = {for (final node in nodes) node.id: node},
        _floorIndex = {for (final floor in floors) floor.floorId: floor};

  final String buildingName;
  final List<FloorInfo> floors;
  final List<MapNode> nodes;
  final List<MapEdge> edges;
  final Map<String, MapNode> _nodeIndex;
  final Map<int, FloorInfo> _floorIndex;

  factory BuildingData.fromJson(Map<String, dynamic> json) {
    final rawFloors = json['floors'] as List<dynamic>? ?? const [];
    final rawNodes = json['nodes'] as List<dynamic>? ?? const [];
    final rawEdges = json['edges'] as List<dynamic>? ?? const [];

    return BuildingData(
      buildingName:
          json['building_name'] as String? ?? 'Elektrik-Elektronik Fakültesi',
      floors: rawFloors
          .map((item) => FloorInfo.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      nodes: rawNodes
          .map((item) => MapNode.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      edges: rawEdges
          .map((item) => MapEdge.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  MapNode? getNodeById(String id) => _nodeIndex[id];

  FloorInfo? getFloorInfo(int floorId) => _floorIndex[floorId];

  String floorNameFor(int floorId) {
    final info = _floorIndex[floorId];
    if (info != null) return info.floorName;
    if (floorId == -1) return 'Bodrum Kat (-1)';
    if (floorId == 0) return 'Zemin Kat (0)';
    return '$floorId. Kat';
  }

  List<MapNode> nodesForFloor(int floorId) {
    return nodes
        .where((node) => node.floorId == floorId)
        .toList(growable: false);
  }

  List<MapEdge> intraFloorEdgesFor(int floorId) {
    return edges.where((edge) {
      final fromNode = _nodeIndex[edge.from];
      final toNode = _nodeIndex[edge.to];
      if (fromNode == null || toNode == null) return false;
      return fromNode.floorId == floorId && toNode.floorId == floorId;
    }).toList(growable: false);
  }
}

class RouteStep {
  const RouteStep({
    required this.floorId,
    required this.instruction,
    required this.node,
    this.isFloorChange = false,
    this.isBlockChange = false,
  });

  final int floorId;
  final String instruction;
  final MapNode node;
  final bool isFloorChange;
  final bool isBlockChange;
}

class NavigationRoute {
  const NavigationRoute({
    required this.path,
    required this.pathByFloor,
    required this.steps,
    required this.totalCost,
  });

  final List<MapNode> path;
  final Map<int, List<MapNode>> pathByFloor;
  final List<RouteStep> steps;
  final double totalCost;
}
