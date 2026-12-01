import 'dart:ui' as ui;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/graph_models.dart';

class FloorPlanProvider {
  FloorPlanProvider({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<FloorSegmentKey, ui.Image?> _cache = {};

  /// `(BlockId, floor)` ikilisine karşılık gelen kat planı görsel yolunu döndürür.
  /// Örn: `assets/floor_plans/c_0.png`, `assets/floor_plans/f_0.png`
  String assetPathFor(BlockId block, int floor) {
    final blockCode = block.name.toLowerCase();
    return 'assets/floor_plans/${blockCode}_$floor.png';
  }

  /// İlgili blok ve kat için görseli güvenli şekilde yükler.
  /// Asset henüz projede yoksa veya çözümlenemezse çökmeden `null` döndürür.
  Future<ui.Image?> loadFloorImage(BlockId block, int floor) async {
    final key = FloorSegmentKey(block, floor);
    if (_cache.containsKey(key)) {
      return _cache[key];
    }

    final path = assetPathFor(block, floor);
    try {
      final byteData = await _bundle.load(path);
      final codec = await ui.instantiateImageCodec(
        byteData.buffer.asUint8List(),
      );
      final frame = await codec.getNextFrame();
      _cache[key] = frame.image;
      return frame.image;
    } catch (_) {
      _cache[key] = null;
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
