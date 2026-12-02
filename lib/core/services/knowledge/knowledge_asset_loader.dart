import 'dart:convert';

import 'package:flutter/services.dart';

/// Thin JSON asset loader with graceful missing-file handling.
class KnowledgeAssetLoader {
  final AssetBundle bundle;

  KnowledgeAssetLoader({AssetBundle? bundle})
      : bundle = bundle ?? rootBundle;

  Future<Map<String, dynamic>?> loadJsonMap(String assetPath) async {
    try {
      final raw = await bundle.loadString(assetPath);
      final decoded = json.decode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> loadJsonList(
    String assetPath, {
    String listKey = 'items',
  }) async {
    final map = await loadJsonMap(assetPath);
    if (map == null) return const [];
    final raw = map[listKey] ?? map['explanations'] ?? map['chapters'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
