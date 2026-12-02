import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Prefs key design for knowledge reading progress and bookmarks.
///
/// Actual Saved Library enum extension lands in Phase 6; these keys are stable
/// from Phase 1 so later UI can migrate without breaking data.
class KnowledgeProgressKeys {
  KnowledgeProgressKeys._();

  static const tafsirProgress = 'knowledge_tafsir_progress_v1';
  static const surahExplanationProgress =
      'knowledge_surah_explanation_progress_v1';
  static const prophetProgress = 'knowledge_prophet_progress_v1';
  static const seerahProgress = 'knowledge_seerah_progress_v1';

  static const tafsirBookmarks = 'knowledge_tafsir_bookmarks_v1';
  static const wordBookmarks = 'knowledge_word_bookmarks_v1';
  static const surahSectionBookmarks =
      'knowledge_surah_section_bookmarks_v1';
  static const prophetChapterBookmarks =
      'knowledge_prophet_chapter_bookmarks_v1';
  static const seerahChapterBookmarks =
      'knowledge_seerah_chapter_bookmarks_v1';
}

class KnowledgeReadingCursor {
  final String id;
  final DateTime updatedAt;

  const KnowledgeReadingCursor({
    required this.id,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory KnowledgeReadingCursor.fromJson(Map<String, dynamic> json) {
    return KnowledgeReadingCursor(
      id: json['id']?.toString() ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class KnowledgeProgressStore {
  Future<SharedPreferences> Function() prefsFactory;

  KnowledgeProgressStore({
    Future<SharedPreferences> Function()? prefsFactory,
  }) : prefsFactory = prefsFactory ?? SharedPreferences.getInstance;

  Future<KnowledgeReadingCursor?> loadCursor(String key) async {
    final prefs = await prefsFactory();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return null;
      return KnowledgeReadingCursor.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCursor(String key, String id) async {
    final prefs = await prefsFactory();
    final cursor = KnowledgeReadingCursor(
      id: id,
      updatedAt: DateTime.now().toUtc(),
    );
    await prefs.setString(key, json.encode(cursor.toJson()));
  }

  Future<Set<String>> loadBookmarks(String key) async {
    final prefs = await prefsFactory();
    return prefs.getStringList(key)?.toSet() ?? {};
  }

  Future<void> saveBookmarks(String key, Set<String> ids) async {
    final prefs = await prefsFactory();
    await prefs.setStringList(key, ids.toList()..sort());
  }

  Future<bool> toggleBookmark(String key, String id) async {
    final set = await loadBookmarks(key);
    final added = set.add(id);
    if (!added) set.remove(id);
    await saveBookmarks(key, set);
    return added;
  }
}
