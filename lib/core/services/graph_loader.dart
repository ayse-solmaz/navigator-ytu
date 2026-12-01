import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/graph_models.dart';

class GraphLoader {
  GraphLoader({
    this.primaryAssetPath = defaultPrimaryAssetPath,
    this.fallbackAssetPath = defaultFallbackAssetPath,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  static const String defaultPrimaryAssetPath = 'assets/graph_data.json';
  static const String defaultFallbackAssetPath = 'assets/mock_graph.json';

  final String primaryAssetPath;
  final String fallbackAssetPath;
  final AssetBundle _bundle;

  String _loadedAssetPath = defaultFallbackAssetPath;
  String get loadedAssetPath => _loadedAssetPath;

  /// Öncelikli olarak [primaryAssetPath] (`assets/graph_data.json`) dosyasını yükler.
  /// Dosya mevcut değilse, boşsa veya geçersizse güvenli biçimde
  /// [fallbackAssetPath] (`assets/mock_graph.json`) dosyasına düşer.
  Future<BuildingData> load() async {
    final primaryData = await _tryLoadAsset(primaryAssetPath);
    if (primaryData != null && primaryData.nodes.isNotEmpty) {
      _loadedAssetPath = primaryAssetPath;
      return primaryData;
    }

    final fallbackData = await _tryLoadAsset(fallbackAssetPath);
    if (fallbackData != null) {
      _loadedAssetPath = fallbackAssetPath;
      return fallbackData;
    }

    return BuildingData(nodes: const [], edges: const []);
  }

  Future<BuildingData?> _tryLoadAsset(String path) async {
    try {
      final byteData = await _bundle.load(path);
      final raw = utf8.decode(byteData.buffer.asUint8List());
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return BuildingData.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}
