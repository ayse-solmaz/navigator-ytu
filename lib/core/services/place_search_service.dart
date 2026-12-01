import '../models/graph_models.dart';

class PlaceCategory {
  const PlaceCategory._();

  static const String all = 'Tümü';
  static const String classrooms = 'Derslik & Amfi';
  static const String labs = 'Laboratuvar';
  static const String offices = 'İdari & Ofis';
  static const String entrancesWc = 'Giriş & WC';

  static const List<String> values = [
    all,
    classrooms,
    labs,
    offices,
    entrancesWc,
  ];
}

class PlaceSearchService {
  const PlaceSearchService();

  static final RegExp _separatorPattern = RegExp(r'[\s\-_]+');

  static String normalizeText(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
          buffer.write('i');
          break;
        case 'Ğ':
        case 'ğ':
          buffer.write('g');
          break;
        case 'Ü':
        case 'ü':
          buffer.write('u');
          break;
        case 'Ş':
        case 'ş':
          buffer.write('s');
          break;
        case 'Ö':
        case 'ö':
          buffer.write('o');
          break;
        case 'Ç':
        case 'ç':
          buffer.write('c');
          break;
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer.toString().trim();
  }

  static String compactText(String input) {
    return normalizeText(input).replaceAll(_separatorPattern, '');
  }

  bool _matchesCategory(MapNode node, String? category) {
    if (category == null || category.isEmpty || category == PlaceCategory.all) {
      return true;
    }

    switch (category) {
      case PlaceCategory.classrooms:
        return node.type == NodeType.room || node.type == NodeType.amfi;
      case PlaceCategory.labs:
        return node.type == NodeType.lab;
      case PlaceCategory.offices:
        return node.type == NodeType.office ||
            node.type == NodeType.conference;
      case PlaceCategory.entrancesWc:
        return node.type == NodeType.wc || node.type == NodeType.entrance;
      default:
        return true;
    }
  }

  List<MapNode> search(
    BuildingData data,
    String query, {
    String? category,
  }) {
    final normalizedQuery = normalizeText(query);
    final compactQuery = compactText(query);

    final candidates = data.nodes.where((node) {
      if (node.type == NodeType.corridor) return false;
      if (!_matchesCategory(node, category)) return false;

      if (compactQuery.isEmpty) return true;

      final searchableFields = <String>[
        node.label,
        node.id,
        ...node.keywords,
      ];

      for (final field in searchableFields) {
        if (normalizeText(field).contains(normalizedQuery) ||
            compactText(field).contains(compactQuery)) {
          return true;
        }
      }
      return false;
    }).toList();

    candidates.sort((a, b) {
      if (compactQuery.isNotEmpty) {
        final aStarts = compactText(a.label).startsWith(compactQuery) ||
            compactText(a.id).startsWith(compactQuery);
        final bStarts = compactText(b.label).startsWith(compactQuery) ||
            compactText(b.id).startsWith(compactQuery);
        if (aStarts != bStarts) return aStarts ? -1 : 1;
      }

      final floorCmp = a.floorId.compareTo(b.floorId);
      if (floorCmp != 0) return floorCmp;
      return a.label.compareTo(b.label);
    });

    return List.unmodifiable(candidates);
  }
}
