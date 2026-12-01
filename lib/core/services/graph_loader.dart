import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/graph_models.dart';

class GraphLoader {
  GraphLoader({
    this.assetPath = defaultAssetPath,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  static const String defaultAssetPath = 'assets/data/graph_data.json';

  final String assetPath;
  final AssetBundle _bundle;

  Future<BuildingData> load() async {
    final byteData = await _bundle.load(assetPath);
    final raw = utf8.decode(byteData.buffer.asUint8List());
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return BuildingData.fromJson(decoded);
  }
}
