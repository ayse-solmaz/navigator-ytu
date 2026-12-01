import '../models/graph_models.dart';

class GraphValidator {
  const GraphValidator();

  List<String> validate(BuildingData data) {
    final warnings = <String>[];
    final nodeIds = <String>{};
    final floorIds = {for (final f in data.floors) f.floorId};

    for (final node in data.nodes) {
      if (!nodeIds.add(node.id)) {
        warnings.add('Tekrarlanan düğüm ID: "${node.id}".');
      }
      if (floorIds.isNotEmpty && !floorIds.contains(node.floorId)) {
        warnings.add(
          'Tanımsız kat (${node.floorId}) kullanan düğüm: "${node.id}".',
        );
      }
      if (node.x < 0.0 || node.x > 1.0 || node.y < 0.0 || node.y > 1.0) {
        warnings.add(
          'Koordinat aralığı dışında düğüm "${node.id}" '
          '(x: ${node.x}, y: ${node.y}). Değerler 0.0 - 1.0 aralığında olmalıdır.',
        );
      }
    }

    final connectedNodeIds = <String>{};
    for (final edge in data.edges) {
      final hasFrom = nodeIds.contains(edge.from);
      final hasTo = nodeIds.contains(edge.to);

      if (!hasFrom) {
        warnings.add(
          'Kenar başlangıç düğümü bulunamadı: from="${edge.from}" (to="${edge.to}").',
        );
      }
      if (!hasTo) {
        warnings.add(
          'Kenar hedef düğümü bulunamadı: to="${edge.to}" (from="${edge.from}").',
        );
      }
      if (edge.transitionType == TransitionType.stairs && edge.isAccessible) {
        warnings.add(
          'Merdiven kenarı engelsiz olarak işaretlenemez: ${edge.from} -> ${edge.to}.',
        );
      }

      if (hasFrom && hasTo) {
        connectedNodeIds.add(edge.from);
        connectedNodeIds.add(edge.to);
      }
    }

    for (final node in data.nodes) {
      if (!connectedNodeIds.contains(node.id)) {
        warnings.add(
          'İzole (hiçbir kenara bağlı olmayan) düğüm: "${node.id}" (${node.label}).',
        );
      }
    }

    return List.unmodifiable(warnings);
  }
}
