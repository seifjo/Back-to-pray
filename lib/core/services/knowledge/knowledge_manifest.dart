import 'dart:convert';

import 'package:flutter/services.dart';

/// Top-level knowledge pack descriptor loaded from assets/knowledge/manifest.json.
class KnowledgeManifest {
  final String version;
  final String licenseNote;
  final List<KnowledgePackInfo> packs;

  const KnowledgeManifest({
    required this.version,
    required this.licenseNote,
    required this.packs,
  });

  factory KnowledgeManifest.empty() => const KnowledgeManifest(
        version: '0.0.0',
        licenseNote: '',
        packs: [],
      );

  factory KnowledgeManifest.fromJson(Map<String, dynamic> json) {
    final packs = <KnowledgePackInfo>[];
    final raw = json['packs'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          packs.add(
            KnowledgePackInfo.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return KnowledgeManifest(
      version: json['version']?.toString() ?? '0.0.0',
      licenseNote: json['license_note']?.toString() ??
          json['licenseNote']?.toString() ??
          '',
      packs: packs,
    );
  }

  KnowledgePackInfo? packById(String id) {
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }
}

class KnowledgePackInfo {
  final String id;
  final String kind;
  final String path;
  final String version;
  final int publishedCount;
  final String statusNote;

  const KnowledgePackInfo({
    required this.id,
    required this.kind,
    required this.path,
    required this.version,
    this.publishedCount = 0,
    this.statusNote = '',
  });

  factory KnowledgePackInfo.fromJson(Map<String, dynamic> json) {
    return KnowledgePackInfo(
      id: json['id']?.toString() ?? '',
      kind: json['kind']?.toString() ?? '',
      path: json['path']?.toString() ?? '',
      version: json['version']?.toString() ?? '0.0.0',
      publishedCount: json['published_count'] as int? ??
          int.tryParse(json['publishedCount']?.toString() ?? '') ??
          0,
      statusNote: json['status_note']?.toString() ??
          json['statusNote']?.toString() ??
          '',
    );
  }
}

class KnowledgeManifestLoader {
  static const assetPath = 'assets/knowledge/manifest.json';

  Future<KnowledgeManifest> load({AssetBundle? bundle}) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(assetPath);
      final decoded = json.decode(raw);
      if (decoded is! Map) return KnowledgeManifest.empty();
      return KnowledgeManifest.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return KnowledgeManifest.empty();
    }
  }
}
