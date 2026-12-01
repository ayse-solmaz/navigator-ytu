// ignore_for_file: constant_identifier_names

enum BlockId { A, B, C, D, F }

extension BlockIdExtension on BlockId {
  String get displayName {
    switch (this) {
      case BlockId.A:
        return 'A Blok - Kontrol ve Otomasyon Müh.';
      case BlockId.B:
        return 'B Blok - Elektronik ve Haberleşme Müh.';
      case BlockId.C:
        return 'C Blok - Elektrik Müh.';
      case BlockId.D:
        return 'D Blok - Bilgisayar Müh.';
      case BlockId.F:
        return 'F Blok - Merkez / Dekanlık';
    }
  }

  String get shortName => '$name Blok';

  List<int> get floors {
    switch (this) {
      case BlockId.F:
        return const [0, 1, 2];
      case BlockId.A:
      case BlockId.B:
      case BlockId.C:
      case BlockId.D:
        return const [-1, 0, 1, 2, 3];
    }
  }

  static BlockId fromString(String value) {
    final normalized = value.trim().toUpperCase();
    return BlockId.values.firstWhere(
      (b) => b.name == normalized,
      orElse: () => throw FormatException('Bilinmeyen blok kodu: $value'),
    );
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
  staffElevator,
  entrance,
  wc,
  canteen,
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
      case NodeType.staffElevator:
        return 'Personel Asansörü';
      case NodeType.entrance:
        return 'Giriş';
      case NodeType.wc:
        return 'WC';
      case NodeType.canteen:
        return 'Kantin';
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

enum EdgeType {
  corridor,
  stairs,
  elevator,
  staffElevator,
  blockTransition,
}

extension EdgeTypeExtension on EdgeType {
  String get displayName {
    switch (this) {
      case EdgeType.corridor:
        return 'Koridor';
      case EdgeType.stairs:
        return 'Merdiven';
      case EdgeType.elevator:
        return 'Asansör';
      case EdgeType.staffElevator:
        return 'Personel Asansörü';
      case EdgeType.blockTransition:
        return 'Blok Geçişi';
    }
  }

  static EdgeType fromString(String value) {
    final normalized = value.trim();
    return EdgeType.values.firstWhere(
      (t) => t.name == normalized,
      orElse: () => EdgeType.corridor,
    );
  }
}

class MapNode {
  const MapNode({
    required this.id,
    required this.name,
    required this.block,
    required this.floor,
    required this.x,
    required this.y,
    required this.type,
    this.keywords = const [],
    this.qrCode,
  });

  final String id;
  final String name;
  final BlockId block;
  final int floor;
  final double x;
  final double y;
  final NodeType type;
  final List<String> keywords;
  final String? qrCode;

  factory MapNode.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'] as List<dynamic>? ?? const [];
    return MapNode(
      id: json['id'] as String,
      name: json['name'] as String,
      block: BlockIdExtension.fromString(json['block'] as String),
      floor: (json['floor'] as num).toInt(),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      type: NodeTypeExtension.fromString(json['type'] as String),
      keywords: rawKeywords.map((e) => e.toString()).toList(growable: false),
      qrCode: json['qrCode'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'block': block.name,
        'floor': floor,
        'x': x,
        'y': y,
        'type': type.name,
        'keywords': keywords,
        'qrCode': qrCode,
      };
}

class MapEdge {
  const MapEdge({
    required this.from,
    required this.to,
    required this.weight,
    required this.type,
  });

  final String from;
  final String to;
  final double weight;
  final EdgeType type;

  factory MapEdge.fromJson(Map<String, dynamic> json) {
    return MapEdge(
      from: json['from'] as String,
      to: json['to'] as String,
      weight: (json['weight'] as num).toDouble(),
      type: EdgeTypeExtension.fromString(json['type'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'weight': weight,
        'type': type.name,
      };
}

class BuildingData {
  BuildingData({
    required List<MapNode> nodes,
    required List<MapEdge> edges,
  })  : nodes = List.unmodifiable(nodes),
        edges = List.unmodifiable(edges),
        _nodeIndex = {for (final node in nodes) node.id: node};

  final List<MapNode> nodes;
  final List<MapEdge> edges;
  final Map<String, MapNode> _nodeIndex;

  factory BuildingData.fromJson(Map<String, dynamic> json) {
    final rawNodes = json['nodes'] as List<dynamic>? ?? const [];
    final rawEdges = json['edges'] as List<dynamic>? ?? const [];

    return BuildingData(
      nodes: rawNodes
          .map((item) => MapNode.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      edges: rawEdges
          .map((item) => MapEdge.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  MapNode? getNodeById(String id) => _nodeIndex[id];

  List<MapNode> nodesFor(BlockId block, int floor) {
    return nodes
        .where((node) => node.block == block && node.floor == floor)
        .toList(growable: false);
  }

  /// Returns edges whose endpoints both belong to the given [block] and [floor].
  List<MapEdge> intraFloorEdgesFor(BlockId block, int floor) {
    return edges.where((edge) {
      final fromNode = _nodeIndex[edge.from];
      final toNode = _nodeIndex[edge.to];
      if (fromNode == null || toNode == null) return false;
      return fromNode.block == block &&
          fromNode.floor == floor &&
          toNode.block == block &&
          toNode.floor == floor;
    }).toList(growable: false);
  }
}

class FloorSegmentKey {
  const FloorSegmentKey(this.block, this.floor);

  final BlockId block;
  final int floor;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FloorSegmentKey &&
        other.block == block &&
        other.floor == floor;
  }

  @override
  int get hashCode => Object.hash(block, floor);

  @override
  String toString() => 'FloorSegmentKey(${block.name}, $floor)';
}

class RouteStep {
  const RouteStep({
    required this.block,
    required this.floor,
    required this.instruction,
    required this.node,
    this.isFloorChange = false,
    this.isBlockChange = false,
  });

  final BlockId block;
  final int floor;
  final String instruction;
  final MapNode node;
  final bool isFloorChange;
  final bool isBlockChange;
}

class NavigationRoute {
  const NavigationRoute({
    required this.path,
    required this.pathBySegment,
    required this.steps,
    required this.totalCost,
  });

  final List<MapNode> path;
  final Map<FloorSegmentKey, List<MapNode>> pathBySegment;
  final List<RouteStep> steps;
  final double totalCost;
}
