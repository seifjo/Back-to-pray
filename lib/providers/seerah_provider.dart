import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_progress_store.dart';
import '../core/services/knowledge/seerah_repository.dart';
import '../data/seerah_catalog.dart';
import '../models/knowledge/knowledge.dart';

class SeerahProvider extends ChangeNotifier {
  SeerahProvider({
    SeerahRepository? repository,
    KnowledgeProgressStore? progressStore,
  })  : _repository = repository ?? SeerahRepository(),
        _progress = progressStore ?? KnowledgeProgressStore();

  final SeerahRepository _repository;
  final KnowledgeProgressStore _progress;

  bool _loading = false;
  String? _error;
  Set<String> _publishedPeriodIds = {};
  Set<String> _chapterBookmarks = {};
  bool _ready = false;
  String _query = '';

  bool get loading => _loading;
  String? get error => _error;
  String get query => _query;
  Set<String> get publishedPeriodIds => _publishedPeriodIds;
  Set<String> get chapterBookmarks => _chapterBookmarks;
  List<SeerahPeriodCatalogEntry> get catalog => SeerahCatalog.periods;

  Future<void> ensureReady() async {
    if (_ready) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _publishedPeriodIds = await _repository.publishedPeriodIds();
      _chapterBookmarks = await _progress.loadBookmarks(
        KnowledgeProgressKeys.seerahChapterBookmarks,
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

  List<SeerahPeriodCatalogEntry> filteredCatalog() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return catalog;
    return catalog.where((entry) {
      return entry.periodId.contains(q) ||
          entry.titleEn.toLowerCase().contains(q) ||
          entry.titleAr.contains(_query.trim()) ||
          entry.subtitleEn.toLowerCase().contains(q) ||
          entry.subtitleAr.contains(_query.trim()) ||
          '${entry.order}'.contains(q);
    }).toList();
  }

  Future<SeerahPeriod?> period(String periodId) =>
      _repository.period(periodId);

  Future<List<SeerahChapter>> chaptersForPeriod(String periodId) =>
      _repository.chaptersForPeriod(periodId);

  Future<SeerahChapter> chapter(String chapterId) =>
      _repository.chapter(chapterId);

  Future<bool> hasPublishedContent(String periodId) =>
      _repository.hasPublishedContent(periodId);

  Future<void> markContinue(String periodId, {String? chapterId}) async {
    final id = chapterId == null || chapterId.isEmpty
        ? 'seerah:$periodId'
        : chapterId;
    await _progress.saveCursor(KnowledgeProgressKeys.seerahProgress, id);
  }

  Future<KnowledgeReadingCursor?> continueCursor() =>
      _progress.loadCursor(KnowledgeProgressKeys.seerahProgress);

  bool isChapterBookmarked(String chapterId) =>
      _chapterBookmarks.contains(chapterId);

  Future<void> toggleChapterBookmark(String chapterId) async {
    final added = await _progress.toggleBookmark(
      KnowledgeProgressKeys.seerahChapterBookmarks,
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
