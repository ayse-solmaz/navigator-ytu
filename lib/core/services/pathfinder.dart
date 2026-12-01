import 'dart:math' as math;

import '../models/graph_models.dart';

class Pathfinder {
  Pathfinder(this.buildingData) : _adjacency = _buildAdjacency(buildingData);

  final BuildingData buildingData;
  final Map<String, List<MapEdge>> _adjacency;

  static Map<String, List<MapEdge>> _buildAdjacency(BuildingData data) {
    final map = <String, List<MapEdge>>{
      for (final node in data.nodes) node.id: <MapEdge>[],
    };

    for (final edge in data.edges) {
      if (data.getNodeById(edge.from) == null ||
          data.getNodeById(edge.to) == null) {
        continue;
      }

      map[edge.from]!.add(edge);
      map[edge.to]!.add(
        MapEdge(
          from: edge.to,
          to: edge.from,
          weight: edge.weight,
          type: edge.type,
        ),
      );
    }

    return map;
  }

  NavigationRoute? findRoute({
    required String startId,
    required String endId,
    bool accessibleOnly = false,
  }) {
    final startNode = buildingData.getNodeById(startId);
    final endNode = buildingData.getNodeById(endId);
    if (startNode == null || endNode == null) {
      return null;
    }

    if (startId == endId) {
      final key = FloorSegmentKey(startNode.block, startNode.floor);
      return NavigationRoute(
        path: List.unmodifiable([startNode]),
        pathBySegment: Map.unmodifiable({
          key: List.unmodifiable([startNode]),
        }),
        steps: List.unmodifiable([
          RouteStep(
            block: startNode.block,
            floor: startNode.floor,
            instruction: '${startNode.name} hedefine ulaştınız.',
            node: startNode,
          ),
        ]),
        totalCost: 0.0,
      );
    }

    final openHeap = _MinHeap<_OpenEntry>((a, b) => a.fScore.compareTo(b.fScore));
    final gScore = <String, double>{startId: 0.0};
    final cameFrom = <String, String>{};
    final cameFromEdge = <String, MapEdge>{};
    final closed = <String>{};

    openHeap.push(_OpenEntry(startId, _heuristic(startNode, endNode)));

    while (openHeap.isNotEmpty) {
      final current = openHeap.pop();
      final currentId = current.nodeId;

      if (currentId == endId) {
        return _reconstructRoute(
          startId: startId,
          endId: endId,
          cameFrom: cameFrom,
          cameFromEdge: cameFromEdge,
          totalCost: gScore[endId]!,
        );
      }

      if (!closed.add(currentId)) {
        continue;
      }

      final currentG = gScore[currentId]!;
      final neighbors = _adjacency[currentId] ?? const <MapEdge>[];

      for (final edge in neighbors) {
        // Kritik Kural 1: Personel asansörü öğrencilere her zaman kapalıdır.
        if (edge.type == EdgeType.staffElevator) {
          continue;
        }
        // Kritik Kural 2: Engelsiz modda merdiven kullanılmaz.
        if (accessibleOnly && edge.type == EdgeType.stairs) {
          continue;
        }

        final neighborId = edge.to;
        if (closed.contains(neighborId)) {
          continue;
        }

        final neighborNode = buildingData.getNodeById(neighborId);
        if (neighborNode == null) {
          continue;
        }

        final tentativeG = currentG + edge.weight;
        final existingG = gScore[neighborId];
        if (existingG == null || tentativeG < existingG) {
          cameFrom[neighborId] = currentId;
          cameFromEdge[neighborId] = edge;
          gScore[neighborId] = tentativeG;
          final fScore = tentativeG + _heuristic(neighborNode, endNode);
          openHeap.push(_OpenEntry(neighborId, fScore));
        }
      }
    }

    return null;
  }

  double _heuristic(MapNode a, MapNode b) {
    if (a.block == b.block && a.floor == b.floor) {
      final dx = a.x - b.x;
      final dy = a.y - b.y;
      return math.sqrt(dx * dx + dy * dy);
    }

    double penalty = 0.0;
    final floorDiff = (a.floor - b.floor).abs();
    if (floorDiff > 0) {
      penalty += floorDiff * 0.25;
    }
    if (a.block != b.block) {
      penalty += 0.40;
    }
    return penalty;
  }

  NavigationRoute _reconstructRoute({
    required String startId,
    required String endId,
    required Map<String, String> cameFrom,
    required Map<String, MapEdge> cameFromEdge,
    required double totalCost,
  }) {
    final reversedNodes = <MapNode>[];
    final reversedEdges = <MapEdge>[];

    String? cursor = endId;
    while (cursor != null) {
      final node = buildingData.getNodeById(cursor);
      if (node != null) {
        reversedNodes.add(node);
      }
      final edge = cameFromEdge[cursor];
      if (edge != null) {
        reversedEdges.add(edge);
      }
      cursor = cameFrom[cursor];
    }

    final path = reversedNodes.reversed.toList(growable: false);
    final usedEdges = reversedEdges.reversed.toList(growable: false);

    final pathBySegment = <FloorSegmentKey, List<MapNode>>{};
    for (final node in path) {
      final key = FloorSegmentKey(node.block, node.floor);
      pathBySegment.putIfAbsent(key, () => <MapNode>[]).add(node);
    }
    final unmodifiableSegments = <FloorSegmentKey, List<MapNode>>{
      for (final entry in pathBySegment.entries)
        entry.key: List.unmodifiable(entry.value),
    };

    final steps = _buildSteps(path, usedEdges);

    return NavigationRoute(
      path: List.unmodifiable(path),
      pathBySegment: Map.unmodifiable(unmodifiableSegments),
      steps: List.unmodifiable(steps),
      totalCost: totalCost,
    );
  }

  List<RouteStep> _buildSteps(List<MapNode> path, List<MapEdge> usedEdges) {
    if (path.isEmpty) return const [];

    final steps = <RouteStep>[];
    final first = path.first;
    steps.add(
      RouteStep(
        block: first.block,
        floor: first.floor,
        instruction: '${first.name} noktasından başlayın.',
        node: first,
      ),
    );

    for (var i = 1; i < path.length; i++) {
      final prev = path[i - 1];
      final curr = path[i];
      final edge = usedEdges[i - 1];

      if (prev.block != curr.block) {
        steps.add(
          RouteStep(
            block: curr.block,
            floor: curr.floor,
            instruction: 'Ana koridordan ${curr.block.name} bloğuna geçin.',
            node: curr,
            isBlockChange: true,
          ),
        );
      } else if (prev.floor != curr.floor) {
        final direction = curr.floor > prev.floor ? 'çıkın' : 'inin';
        final String instruction;
        if (edge.type == EdgeType.elevator) {
          instruction = 'Asansör ile ${curr.floor}. kata $direction.';
        } else if (edge.type == EdgeType.stairs) {
          instruction = 'Merdiven ile ${curr.floor}. kata $direction.';
        } else {
          instruction = '${curr.floor}. kata $direction.';
        }
        steps.add(
          RouteStep(
            block: curr.block,
            floor: curr.floor,
            instruction: instruction,
            node: curr,
            isFloorChange: true,
          ),
        );
      }
    }

    final last = path.last;
    steps.add(
      RouteStep(
        block: last.block,
        floor: last.floor,
        instruction: '${last.name} hedefine ulaştınız.',
        node: last,
      ),
    );

    return steps;
  }
}

class _OpenEntry {
  const _OpenEntry(this.nodeId, this.fScore);

  final String nodeId;
  final double fScore;
}

class _MinHeap<T> {
  _MinHeap(this._compare);

  final int Function(T a, T b) _compare;
  final List<T> _items = <T>[];

  bool get isNotEmpty => _items.isNotEmpty;

  void push(T value) {
    _items.add(value);
    _siftUp(_items.length - 1);
  }

  T pop() {
    final top = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      _siftDown(0);
    }
    return top;
  }

  void _siftUp(int index) {
    while (index > 0) {
      final parent = (index - 1) >> 1;
      if (_compare(_items[index], _items[parent]) < 0) {
        _swap(index, parent);
        index = parent;
      } else {
        break;
      }
    }
  }

  void _siftDown(int index) {
    final length = _items.length;
    while (true) {
      final left = (index << 1) + 1;
      final right = left + 1;
      var smallest = index;

      if (left < length && _compare(_items[left], _items[smallest]) < 0) {
        smallest = left;
      }
      if (right < length && _compare(_items[right], _items[smallest]) < 0) {
        smallest = right;
      }
      if (smallest != index) {
        _swap(index, smallest);
        index = smallest;
      } else {
        break;
      }
    }
  }

  void _swap(int i, int j) {
    final tmp = _items[i];
    _items[i] = _items[j];
    _items[j] = tmp;
  }
}
