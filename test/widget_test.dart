import 'package:faculty_navigation/core/models/graph_models.dart';
import 'package:faculty_navigation/core/services/place_search_service.dart';
import 'package:faculty_navigation/main.dart';
import 'package:faculty_navigation/ui/widgets/route_map_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlaceSearchService normalizes Turkish chars, dashes and spaces', () {
    final data = BuildingData(
      floors: const [
        FloorInfo(
          floorId: -1,
          floorName: 'Bodrum Kat (-1)',
          imageAsset: 'assets/maps/floor_-1.png',
          width: 2400,
          height: 1600,
        ),
        FloorInfo(
          floorId: 3,
          floorName: '3. Kat',
          imageAsset: 'assets/maps/floor_3.png',
          width: 2400,
          height: 1600,
        ),
      ],
      nodes: const [
        MapNode(
          id: 'C_3_C_334',
          floorId: 3,
          x: 0.5,
          y: 0.3,
          type: NodeType.lab,
          label: 'C-334 Laboratuvarı',
          keywords: ['c334', 'elektrik'],
        ),
        MapNode(
          id: 'F_M1_IDARI',
          floorId: -1,
          x: 0.92,
          y: 0.26,
          type: NodeType.office,
          label: 'İdari Birimler',
          keywords: ['idari birimler', 'ogrenci isleri'],
        ),
        MapNode(
          id: 'G_M1_MID',
          floorId: -1,
          x: 0.83,
          y: 0.49,
          type: NodeType.corridor,
          label: 'Ana Galeri Merkez',
        ),
      ],
      edges: const [],
    );

    const service = PlaceSearchService();
    expect(service.search(data, '').length, 2);
    expect(service.search(data, 'c334').map((n) => n.id), ['C_3_C_334']);
    expect(service.search(data, 'C-334').map((n) => n.id), ['C_3_C_334']);
    expect(service.search(data, 'c 334').map((n) => n.id), ['C_3_C_334']);
    expect(service.search(data, 'idari').map((n) => n.id), ['F_M1_IDARI']);
  });

  testWidgets('NavigationScreen picks start & end, opens Kroki and QR simulator',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FacultyNavigationApp());
    await tester.pumpAndSettle();

    expect(find.text('Elektrik-Elektronik Fakültesi'), findsOneWidget);
    expect(find.text('Neredesiniz?'), findsOneWidget);
    expect(find.text('Nereye Gideceksiniz?'), findsOneWidget);

    // Başlangıç seç: Fakülte Ana Girişi (-1. Kat)
    await tester.tap(find.text('Neredesiniz?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ana giris');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fakülte Ana Girişi (-1. Kat)'));
    await tester.pumpAndSettle();

    // Hedef seç: C-334 Laboratuvarı
    await tester.tap(find.text('Nereye Gideceksiniz?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'c334');
    await tester.pumpAndSettle();
    await tester.tap(find.text('C-334 Laboratuvarı'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Fakülte Ana Girişi (-1. Kat) noktasından başlayın.'),
      findsOneWidget,
    );

    // Vaziyet Planı (Kroki)
    await tester.tap(find.byIcon(Icons.map_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text('Elektrik-Elektronik Fakültesi Vaziyet Planı'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();

    // QR Simülatörü
    await tester.tap(find.byIcon(Icons.qr_code_scanner));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('QR ile Konum Belirle'), findsOneWidget);
    await tester.tap(find.textContaining('QR_D_0_GIRIS').first);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Konumunuz QR ile belirlendi:'),
      findsOneWidget,
    );
  });

  test('RouteMapPainter transition badges avoid active route segments and scale with zoom', () {
    const start = MapNode(
      id: 'D_M1_COR_1',
      floorId: -1,
      x: 0.20,
      y: 0.145,
      type: NodeType.corridor,
      label: 'D Koridor',
    );
    const stairsM1 = MapNode(
      id: 'D_M1_M1',
      floorId: -1,
      x: 0.54,
      y: 0.145,
      type: NodeType.stairs,
      label: 'D Blok Merdiven',
    );
    const stairs0 = MapNode(
      id: 'D_0_M1',
      floorId: 0,
      x: 0.54,
      y: 0.145,
      type: NodeType.stairs,
      label: 'D Blok Merdiven',
    );
    final data = BuildingData(
      floors: [
        FloorInfo(
          floorId: -1,
          floorName: 'Bodrum Kat (-1)',
          imageAsset: 'assets/maps/floor_-1.png',
          width: 2400,
          height: 1600,
        ),
        FloorInfo(
          floorId: 0,
          floorName: 'Zemin Kat (0)',
          imageAsset: 'assets/maps/floor_0.png',
          width: 2400,
          height: 1600,
        ),
      ],
      nodes: [start, stairsM1, stairs0],
      edges: [],
    );

    const route = NavigationRoute(
      path: [start, stairsM1, stairs0],
      pathByFloor: {
        -1: [start, stairsM1],
        0: [stairs0],
      },
      steps: [],
      totalCost: 10,
    );

    const canvasSize = Size(390, 320);
    final fittedRect = RouteMapPainter.computeFittedRect(
      canvasSize,
      null,
      floorInfo: data.getFloorInfo(-1),
    );
    final p1 = RouteMapPainter.mapToCanvas(start, fittedRect);
    final p2 = RouteMapPainter.mapToCanvas(stairsM1, fittedRect);

    final badges1x = RouteMapPainter.computeTransitionBadges(
      canvasSize: canvasSize,
      buildingData: data,
      floorId: -1,
      floorImage: null,
      activeRoute: route,
      currentScale: 1.0,
    );
    expect(badges1x, hasLength(1));
    expect(
      RouteMapPainter.segmentIntersectsRect(p1, p2, badges1x.first.badgeRect),
      isFalse,
    );

    final badges2x = RouteMapPainter.computeTransitionBadges(
      canvasSize: canvasSize,
      buildingData: data,
      floorId: -1,
      floorImage: null,
      activeRoute: route,
      currentScale: 2.0,
    );
    expect(badges2x, hasLength(1));
    expect(badges2x.first.fontSize, lessThan(badges1x.first.fontSize));
    expect(
      badges2x.first.badgeRect.width,
      lessThan(badges1x.first.badgeRect.width),
    );
  });
}
