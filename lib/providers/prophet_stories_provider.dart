import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_progress_store.dart';
import '../core/services/knowledge/prophet_story_repository.dart';
import '../data/prophets_catalog.dart';
import '../models/knowledge/knowledge.dart';

class ProphetStoriesProvider extends ChangeNotifier {
  ProphetStoriesProvider({
    ProphetStoryRepository? repository,
    KnowledgeProgressStore? progressStore,
  })  : _repository = repository ?? ProphetStoryRepository(),
        _progress = progressStore ?? KnowledgeProgressStore();

  final ProphetStoryRepository _repository;
  final KnowledgeProgressStore _progress;

  bool _loading = false;
  String? _error;
  Set<String> _publishedIds = {};
  Set<String> _chapterBookmarks = {};
  bool _ready = false;
  String _query = '';

  bool get loading => _loading;
  String? get error => _error;
  String get query => _query;
  Set<String> get publishedProphetIds => _publishedIds;
  Set<String> get chapterBookmarks => _chapterBookmarks;
  List<ProphetCatalogEntry> get catalog => ProphetsCatalog.all;

  Future<void> ensureReady() async {
    if (_ready) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _publishedIds = await _repository.publishedProphetIds();
      _chapterBookmarks = await _progress.loadBookmarks(
        KnowledgeProgressKeys.prophetChapterBookmarks,
      );
      _ready = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  List<ProphetCatalogEntry> filteredCatalog() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return catalog;
    return catalog.where((entry) {
      return entry.prophetId.contains(q) ||
          entry.nameEn.toLowerCase().contains(q) ||
          entry.nameAr.contains(_query.trim()) ||
          '${entry.orderIndex}'.contains(q);
    }).toList();
  }

  Future<ProphetProfile> prophet(String prophetId) =>
      _repository.prophet(prophetId);

  Future<List<ProphetStoryChapter>> chapters(String prophetId) =>
      _repository.chapters(prophetId);

  Future<bool> hasPublishedContent(String prophetId) =>
      _repository.hasPublishedContent(prophetId);

  Future<void> markContinue(String prophetId, {String? chapterId}) async {
    final id = chapterId == null || chapterId.isEmpty
        ? 'prophet:$prophetId'
        : chapterId;
    await _progress.saveCursor(KnowledgeProgressKeys.prophetProgress, id);
  }

  Future<KnowledgeReadingCursor?> continueCursor() =>
      _progress.loadCursor(KnowledgeProgressKeys.prophetProgress);

  bool isChapterBookmarked(String chapterId) =>
      _chapterBookmarks.contains(chapterId);

  Future<void> toggleChapterBookmark(String chapterId) async {
    final added = await _progress.toggleBookmark(
      KnowledgeProgressKeys.prophetChapterBookmarks,
      chapterId,
    );
    if (added) {
      _chapterBookmarks.add(chapterId);
    } else {
      _chapterBookmarks.remove(chapterId);
    }
    notifyListeners();
  }
}
