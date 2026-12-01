import 'dart:ui' as ui;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/graph_models.dart';

class FloorPlanProvider {
  FloorPlanProvider({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<int, ui.Image?> _cache = {};

  /// `floorId` için kat planı görsel yolunu döndürür (`assets/maps/floor_-1.png` .. `floor_3.png`).
  String assetPathFor(int floorId, {FloorInfo? floorInfo}) {
    return floorInfo?.imageAsset ?? 'assets/maps/floor_$floorId.png';
  }

  /// İlgili katın görselini güvenli şekilde yükler; henüz eklenmemişse `null` döndürür.
  Future<ui.Image?> loadFloorImage(int floorId, {FloorInfo? floorInfo}) async {
    if (_cache.containsKey(floorId)) {
      return _cache[floorId];
    }

    final path = assetPathFor(floorId, floorInfo: floorInfo);
    try {
      final byteData = await _bundle.load(path);
      final codec = await ui.instantiateImageCodec(
        byteData.buffer.asUint8List(),
      );
      final frame = await codec.getNextFrame();
      _cache[floorId] = frame.image;
      return frame.image;
    } catch (_) {
      _cache[floorId] = null;
      return null;
    }
  }

  void dispose() {
    for (final image in _cache.values) {
      image?.dispose();
    }
    _cache.clear();
  }
}
