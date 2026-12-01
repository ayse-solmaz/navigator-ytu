import 'package:faculty_navigation/core/models/graph_models.dart';
import 'package:faculty_navigation/core/services/place_search_service.dart';
import 'package:faculty_navigation/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlaceSearchService normalizes Turkish chars, dashes and spaces', () {
    final data = BuildingData(
      nodes: const [
        MapNode(
          id: 'c_334',
          name: 'C-334 Laboratuvarı',
          block: BlockId.C,
          floor: 3,
          x: 0.5,
          y: 0.5,
          type: NodeType.lab,
          keywords: ['c334', 'elektrik'],
        ),
        MapNode(
          id: 'f_0_canteen',
          name: 'Kantin',
          block: BlockId.F,
          floor: 0,
          x: 0.2,
          y: 0.5,
          type: NodeType.canteen,
          keywords: ['kafeterya', 'çay'],
        ),
        MapNode(
          id: 'f_0_corridor',
          name: 'Dekanlık Önü Koridor',
          block: BlockId.F,
          floor: 0,
          x: 0.5,
          y: 0.5,
          type: NodeType.corridor,
        ),
      ],
      edges: const [],
    );

    const service = PlaceSearchService();

    // Koridorlar arama sonuçlarından hariç tutulmalı
    expect(service.search(data, '').length, 2);

    // Tire ve boşluk bağımsız eşleşme
    expect(service.search(data, 'c334').map((n) => n.id), ['c_334']);
    expect(service.search(data, 'C-334').map((n) => n.id), ['c_334']);
    expect(service.search(data, 'c 334').map((n) => n.id), ['c_334']);

    // Türkçe karakter normalizasyonu
    expect(service.search(data, 'cay').map((n) => n.id), ['f_0_canteen']);

    // Kategori filtresi
    expect(
      service.search(data, '', category: PlaceCategory.labs).map((n) => n.id),
      ['c_334'],
    );
    expect(
      service.search(data, '', category: PlaceCategory.social).map((n) => n.id),
      ['f_0_canteen'],
    );
  });

  testWidgets('NavigationScreen picks start & end and shows step cards',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FacultyNavigationApp());
    await tester.pumpAndSettle();

    expect(find.text('Fakülte Navigasyon'), findsOneWidget);
    expect(find.text('Neredesiniz?'), findsOneWidget);
    expect(find.text('Nereye Gideceksiniz?'), findsOneWidget);

    // Başlangıç seç: Fakülte Girişi
    await tester.tap(find.text('Neredesiniz?'));
    await tester.pumpAndSettle();
    expect(find.text('QR Kod Okutarak Konum Belirle'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'fakulte girisi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fakülte Girişi'));
    await tester.pumpAndSettle();

    // Hedef seç: C-106
    await tester.tap(find.text('Nereye Gideceksiniz?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'c106');
    await tester.pumpAndSettle();
    await tester.tap(find.text('C-106'));
    await tester.pumpAndSettle();

    // Rota adım kartı görünmeli ve Sonraki Adım çalışmalı
    expect(find.textContaining('Fakülte Girişi noktasından başlayın.'), findsOneWidget);
    await tester.tap(find.text('Sonraki Adım'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ana koridordan C bloğuna geçin.'), findsOneWidget);

    // Vaziyet Planı (Kroki) diyaloğunu aç ve kapat
    await tester.tap(find.byIcon(Icons.map_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Fakülte Vaziyet Planı (Kroki)'), findsOneWidget);
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();

    // Üst bardaki QR ikon butonuna tıkla ve simülatör ile konum belirle
    await tester.tap(find.byIcon(Icons.qr_code_scanner));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('QR ile Konum Belirle'), findsOneWidget);
    expect(find.text('QR Kodu Elle Gir / Test Et'), findsOneWidget);

    // Hızlı test çipine tıkla (C Blok Girişi)
    await tester.tap(find.textContaining('QR_C_GIRIS').first);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Konumunuz QR ile belirlendi:'),
      findsOneWidget,
    );
  });
}
