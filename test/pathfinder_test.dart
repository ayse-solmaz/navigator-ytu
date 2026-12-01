import 'dart:convert';
import 'dart:io';

import 'package:faculty_navigation/core/models/graph_models.dart';
import 'package:faculty_navigation/core/services/graph_validator.dart';
import 'package:faculty_navigation/core/services/pathfinder.dart';
import 'package:flutter_test/flutter_test.dart';

BuildingData _createTestBuilding() {
  const nodes = [
    // F Blok Kat 0
    MapNode(
      id: 'f_0_entrance',
      name: 'Fakülte Girişi',
      block: BlockId.F,
      floor: 0,
      x: 0.50,
      y: 0.85,
      type: NodeType.entrance,
    ),
    MapNode(
      id: 'f_0_corridor',
      name: 'Dekanlık Önü Koridor',
      block: BlockId.F,
      floor: 0,
      x: 0.50,
      y: 0.50,
      type: NodeType.corridor,
    ),
    // C Blok Kat 0
    MapNode(
      id: 'c_0_entrance',
      name: 'C Blok Giriş',
      block: BlockId.C,
      floor: 0,
      x: 0.20,
      y: 0.50,
      type: NodeType.entrance,
    ),
    MapNode(
      id: 'c_0_stairs',
      name: 'C Zemin Merdiven',
      block: BlockId.C,
      floor: 0,
      x: 0.40,
      y: 0.30,
      type: NodeType.stairs,
    ),
    MapNode(
      id: 'c_0_elevator',
      name: 'C Zemin Asansör',
      block: BlockId.C,
      floor: 0,
      x: 0.50,
      y: 0.55,
      type: NodeType.elevator,
    ),
    MapNode(
      id: 'c_0_staff_elev',
      name: 'C Zemin Personel Asansörü',
      block: BlockId.C,
      floor: 0,
      x: 0.65,
      y: 0.75,
      type: NodeType.staffElevator,
    ),
    // C Blok Kat 1
    MapNode(
      id: 'c_1_stairs',
      name: 'C 1. Kat Merdiven',
      block: BlockId.C,
      floor: 1,
      x: 0.40,
      y: 0.30,
      type: NodeType.stairs,
    ),
    MapNode(
      id: 'c_1_elevator',
      name: 'C 1. Kat Asansör',
      block: BlockId.C,
      floor: 1,
      x: 0.50,
      y: 0.55,
      type: NodeType.elevator,
    ),
    MapNode(
      id: 'c_1_staff_elev',
      name: 'C 1. Kat Personel Asansörü',
      block: BlockId.C,
      floor: 1,
      x: 0.65,
      y: 0.75,
      type: NodeType.staffElevator,
    ),
    MapNode(
      id: 'c_1_106',
      name: 'C-106',
      block: BlockId.C,
      floor: 1,
      x: 0.80,
      y: 0.45,
      type: NodeType.room,
    ),
    // C Blok Kat 2 (sadece personel asansörü ile bağlı — öğrenci erişememeli)
    MapNode(
      id: 'c_2_staff_elev',
      name: 'C 2. Kat Personel Asansörü',
      block: BlockId.C,
      floor: 2,
      x: 0.65,
      y: 0.75,
      type: NodeType.staffElevator,
    ),
    // İzole düğüm (ulaşılamaz)
    MapNode(
      id: 'a_0_isolated',
      name: 'A Blok İzole Oda',
      block: BlockId.A,
      floor: 0,
      x: 0.50,
      y: 0.50,
      type: NodeType.room,
    ),
  ];

  const edges = [
    // F Blok Kat 0
    MapEdge(
      from: 'f_0_entrance',
      to: 'f_0_corridor',
      weight: 0.20,
      type: EdgeType.corridor,
    ),
    // F -> C blok geçişi
    MapEdge(
      from: 'f_0_corridor',
      to: 'c_0_entrance',
      weight: 0.40,
      type: EdgeType.blockTransition,
    ),
    // C Kat 0 içi
    MapEdge(
      from: 'c_0_entrance',
      to: 'c_0_stairs',
      weight: 0.15,
      type: EdgeType.corridor,
    ),
    MapEdge(
      from: 'c_0_entrance',
      to: 'c_0_elevator',
      weight: 0.20,
      type: EdgeType.corridor,
    ),
    MapEdge(
      from: 'c_0_entrance',
      to: 'c_0_staff_elev',
      weight: 0.05,
      type: EdgeType.corridor,
    ),
    // C Kat 0 -> Kat 1 geçişleri
    // Merdiven en ucuz (0.30), asansör daha pahalı (0.55), personel asansörü çok ucuz (0.01) ama yasak!
    MapEdge(
      from: 'c_0_stairs',
      to: 'c_1_stairs',
      weight: 0.30,
      type: EdgeType.stairs,
    ),
    MapEdge(
      from: 'c_0_elevator',
      to: 'c_1_elevator',
      weight: 0.55,
      type: EdgeType.elevator,
    ),
    MapEdge(
      from: 'c_0_staff_elev',
      to: 'c_1_staff_elev',
      weight: 0.01,
      type: EdgeType.staffElevator,
    ),
    // C Kat 1 içi
    MapEdge(
      from: 'c_1_stairs',
      to: 'c_1_106',
      weight: 0.20,
      type: EdgeType.corridor,
    ),
    MapEdge(
      from: 'c_1_elevator',
      to: 'c_1_106',
      weight: 0.20,
      type: EdgeType.corridor,
    ),
    MapEdge(
      from: 'c_1_staff_elev',
      to: 'c_1_106',
      weight: 0.05,
      type: EdgeType.corridor,
    ),
    // C Kat 1 -> Kat 2 sadece personel asansörü
    MapEdge(
      from: 'c_1_staff_elev',
      to: 'c_2_staff_elev',
      weight: 0.05,
      type: EdgeType.staffElevator,
    ),
  ];

  return BuildingData(nodes: nodes, edges: edges);
}

void main() {
  late BuildingData building;
  late Pathfinder pathfinder;

  setUp(() {
    building = _createTestBuilding();
    pathfinder = Pathfinder(building);
  });

  group('Pathfinder A* algoritması', () {
    test('Normal modda merdiven kullanan en kısa rotayı bulur', () {
      final route = pathfinder.findRoute(
        startId: 'c_0_entrance',
        endId: 'c_1_106',
        accessibleOnly: false,
      );

      expect(route, isNotNull);
      final ids = route!.path.map((n) => n.id).toList();
      expect(ids, ['c_0_entrance', 'c_0_stairs', 'c_1_stairs', 'c_1_106']);
      expect(route.totalCost, closeTo(0.65, 1e-6));

      expect(
        route.steps.any(
          (s) => s.isFloorChange && s.instruction.contains('Merdiven ile 1. kata çıkın'),
        ),
        isTrue,
      );
    });

    test('Engelsiz modda (accessibleOnly: true) merdiveni atlayıp asansör kullanır', () {
      final route = pathfinder.findRoute(
        startId: 'c_0_entrance',
        endId: 'c_1_106',
        accessibleOnly: true,
      );

      expect(route, isNotNull);
      final ids = route!.path.map((n) => n.id).toList();
      expect(ids, ['c_0_entrance', 'c_0_elevator', 'c_1_elevator', 'c_1_106']);
      expect(ids.contains('c_0_stairs'), isFalse);
      expect(ids.contains('c_1_stairs'), isFalse);
      expect(route.totalCost, closeTo(0.95, 1e-6));

      expect(
        route.steps.any(
          (s) => s.isFloorChange && s.instruction.contains('Asansör ile 1. kata çıkın'),
        ),
        isTrue,
      );
    });

    test('Hiçbir modda staffElevator kenarı seçilmez', () {
      // Personel asansörü çok düşük ağırlığa (0.01) sahip olsa bile asla seçilmemeli
      final normalRoute = pathfinder.findRoute(
        startId: 'c_0_entrance',
        endId: 'c_1_106',
        accessibleOnly: false,
      );
      final accessibleRoute = pathfinder.findRoute(
        startId: 'c_0_entrance',
        endId: 'c_1_106',
        accessibleOnly: true,
      );

      expect(normalRoute, isNotNull);
      expect(accessibleRoute, isNotNull);
      expect(
        normalRoute!.path.any((n) => n.type == NodeType.staffElevator),
        isFalse,
      );
      expect(
        accessibleRoute!.path.any((n) => n.type == NodeType.staffElevator),
        isFalse,
      );

      // Sadece personel asansörü ile ulaşılabilen kata hiçbir modda rota bulunamamalı
      expect(
        pathfinder.findRoute(
          startId: 'c_0_entrance',
          endId: 'c_2_staff_elev',
          accessibleOnly: false,
        ),
        isNull,
      );
      expect(
        pathfinder.findRoute(
          startId: 'c_0_entrance',
          endId: 'c_2_staff_elev',
          accessibleOnly: true,
        ),
        isNull,
      );
    });

    test('Bloklar arası (F -> C) geçişi ve segment gruplamasını doğru üretir', () {
      final route = pathfinder.findRoute(
        startId: 'f_0_entrance',
        endId: 'c_1_106',
        accessibleOnly: false,
      );

      expect(route, isNotNull);
      expect(
        route!.pathBySegment.keys,
        containsAll([
          const FloorSegmentKey(BlockId.F, 0),
          const FloorSegmentKey(BlockId.C, 0),
          const FloorSegmentKey(BlockId.C, 1),
        ]),
      );

      expect(
        route.steps.first.instruction,
        'Fakülte Girişi noktasından başlayın.',
      );
      expect(
        route.steps.any(
          (s) =>
              s.isBlockChange &&
              s.instruction == 'Ana koridordan C bloğuna geçin.',
        ),
        isTrue,
      );
      expect(
        route.steps.last.instruction,
        'C-106 hedefine ulaştınız.',
      );
    });

    test('Ulaşılamayan düğümde null döndürür', () {
      final route = pathfinder.findRoute(
        startId: 'f_0_entrance',
        endId: 'a_0_isolated',
      );
      expect(route, isNull);
    });
  });

  group('GraphValidator', () {
    test('Kopuk düğüm, eksik kenar ucu ve aralık dışı koordinatları tespit eder', () {
      final invalidData = BuildingData(
        nodes: const [
          MapNode(
            id: 'n1',
            name: 'Geçerli',
            block: BlockId.C,
            floor: 0,
            x: 0.5,
            y: 0.5,
            type: NodeType.room,
          ),
          MapNode(
            id: 'n2',
            name: 'Aralık Dışı',
            block: BlockId.C,
            floor: 0,
            x: 1.25,
            y: -0.1,
            type: NodeType.room,
          ),
        ],
        edges: const [
          MapEdge(
            from: 'n1',
            to: 'ghost_node',
            weight: 0.2,
            type: EdgeType.corridor,
          ),
        ],
      );

      final warnings = const GraphValidator().validate(invalidData);
      expect(warnings.any((w) => w.contains('ghost_node')), isTrue);
      expect(warnings.any((w) => w.contains('Koordinat aralığı dışında')), isTrue);
      expect(warnings.any((w) => w.contains('İzole')), isTrue);
    });

    test('Gerçek assets/graph_data.json sıfır uyarı ile doğrulanır ve rotalanır', () {
      final raw = File('assets/graph_data.json').readAsStringSync();
      final data = BuildingData.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );

      expect(data.nodes.length, greaterThan(400));
      expect(const GraphValidator().validate(data), isEmpty);

      final finder = Pathfinder(data);
      final routeNormal = finder.findRoute(
        startId: 'f_0_entrance',
        endId: 'c_3_c_334',
        accessibleOnly: false,
      );
      final routeAccessible = finder.findRoute(
        startId: 'f_0_entrance',
        endId: 'c_3_c_334',
        accessibleOnly: true,
      );

      expect(routeNormal, isNotNull);
      expect(routeAccessible, isNotNull);
      expect(
        routeAccessible!.path.any((n) => n.type == NodeType.stairs),
        isFalse,
      );
      expect(
        routeNormal!.path.any((n) => n.type == NodeType.staffElevator),
        isFalse,
      );
      expect(
        routeAccessible.path.any((n) => n.type == NodeType.staffElevator),
        isFalse,
      );
    });
  });
}
