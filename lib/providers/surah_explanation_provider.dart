import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_progress_store.dart';
import '../core/services/knowledge/surah_explanation_repository.dart';
import '../models/knowledge/knowledge.dart';

class SurahExplanationProvider extends ChangeNotifier {
  SurahExplanationProvider({
    SurahExplanationRepository? repository,
    KnowledgeProgressStore? progressStore,
  })  : _repository = repository ?? SurahExplanationRepository(),
        _progress = progressStore ?? KnowledgeProgressStore();

  final SurahExplanationRepository _repository;
  final KnowledgeProgressStore _progress;

  bool _loading = false;
  String? _error;
  Set<int> _publishedIds = {};
  Set<String> _sectionBookmarks = {};
  bool _ready = false;
  String _query = '';

  bool get loading => _loading;
  String? get error => _error;
  String get query => _query;
  Set<int> get publishedSurahIds => _publishedIds;
  Set<String> get sectionBookmarks => _sectionBookmarks;

  Future<void> ensureReady() async {
    if (_ready) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _publishedIds = await _repository.publishedSurahIds();
      _sectionBookmarks = await _progress.loadBookmarks(
        KnowledgeProgressKeys.surahSectionBookmarks,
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

  Future<SurahOverview> overview(int surahId) =>
      _repository.overview(surahId);

  Future<List<SurahSection>> sections(int surahId) =>
      _repository.sections(surahId);

  Future<bool> hasPublishedContent(int surahId) =>
      _repository.hasPublishedContent(surahId);

  Future<void> markContinue(int surahId, {String? sectionId}) async {
    final id = sectionId == null || sectionId.isEmpty
        ? 'surah:$surahId'
        : sectionId;
    await _progress.saveCursor(
      KnowledgeProgressKeys.surahExplanationProgress,
      id,
    );
  }

  Future<KnowledgeReadingCursor?> continueCursor() =>
      _progress.loadCursor(KnowledgeProgressKeys.surahExplanationProgress);

  bool isSectionBookmarked(String sectionId) =>
      _sectionBookmarks.contains(sectionId);

  Future<void> toggleSectionBookmark(String sectionId) async {
    final added = await _progress.toggleBookmark(
      KnowledgeProgressKeys.surahSectionBookmarks,
      sectionId,
    );
    if (added) {
      _sectionBookmarks.add(sectionId);
    } else {
      _sectionBookmarks.remove(sectionId);
    }
    notifyListeners();
  }
}
