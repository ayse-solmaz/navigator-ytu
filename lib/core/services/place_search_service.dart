import '../models/graph_models.dart';

class PlaceCategory {
  const PlaceCategory._();

  static const String all = 'Tümü';
  static const String classrooms = 'Derslik & Amfi';
  static const String labs = 'Laboratuvar';
  static const String offices = 'İdari & Ofis';
  static const String social = 'Sosyal & WC';

  static const List<String> values = [
    all,
    classrooms,
    labs,
    offices,
    social,
  ];
}

class PlaceSearchService {
  const PlaceSearchService();

  static final RegExp _separatorPattern = RegExp(r'[\s\-_]+');

  /// Türkçe karakterleri ASCII karşılıklarına dönüştürür ve küçük harfe çevirir.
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

  /// Normalizasyona ek olarak boşluk, tire ve alt çizgileri temizler.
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
      case PlaceCategory.social:
        return node.type == NodeType.canteen ||
            node.type == NodeType.wc ||
            node.type == NodeType.entrance;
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
        node.name,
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
        final aStarts = compactText(a.name).startsWith(compactQuery) ||
            compactText(a.id).startsWith(compactQuery);
        final bStarts = compactText(b.name).startsWith(compactQuery) ||
            compactText(b.id).startsWith(compactQuery);
        if (aStarts != bStarts) return aStarts ? -1 : 1;
      }

      final blockCmp = a.block.index.compareTo(b.block.index);
      if (blockCmp != 0) return blockCmp;
      final floorCmp = a.floor.compareTo(b.floor);
      if (floorCmp != 0) return floorCmp;
      return a.name.compareTo(b.name);
    });

    return List.unmodifiable(candidates);
  }
}
