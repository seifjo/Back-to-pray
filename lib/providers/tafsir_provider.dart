import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_progress_store.dart';
import '../core/services/knowledge/tafsir_repository.dart';
import '../models/knowledge/knowledge.dart';

/// Session facade for ayah/word tafsir packs + local bookmarks/progress.
class TafsirProvider extends ChangeNotifier {
  TafsirProvider({
    TafsirRepository? repository,
    KnowledgeProgressStore? progressStore,
  })  : _repository = repository ?? TafsirRepository(),
        _progress = progressStore ?? KnowledgeProgressStore();

  final TafsirRepository _repository;
  final KnowledgeProgressStore _progress;

  bool _loading = false;
  String? _error;
  final Map<String, AyahTafsir> _ayahCache = {};
  final Map<String, WordExplanation> _wordCache = {};
  Set<String> _tafsirBookmarks = {};
  Set<String> _wordBookmarks = {};
  bool _bookmarksLoaded = false;

  bool get loading => _loading;
  String? get error => _error;
  Set<String> get tafsirBookmarks => _tafsirBookmarks;
  Set<String> get wordBookmarks => _wordBookmarks;

  Future<void> ensureReady() async {
    if (_bookmarksLoaded) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.manifest();
      _tafsirBookmarks =
          await _progress.loadBookmarks(KnowledgeProgressKeys.tafsirBookmarks);
      _wordBookmarks =
          await _progress.loadBookmarks(KnowledgeProgressKeys.wordBookmarks);
      _bookmarksLoaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<AyahTafsir> loadAyah(String ayahId) async {
    await ensureReady();
    final cached = _ayahCache[ayahId];
    if (cached != null) return cached;
    final record = await _repository.ayahTafsir(ayahId);
    _ayahCache[ayahId] = record;
    await _progress.saveCursor(KnowledgeProgressKeys.tafsirProgress, ayahId);
    notifyListeners();
    return record;
  }

  Future<WordExplanation> loadWord(String wordId) async {
    await ensureReady();
    final cached = _wordCache[wordId];
    if (cached != null) return cached;
    final record = await _repository.wordExplanation(wordId);
    _wordCache[wordId] = record;
    notifyListeners();
    return record;
  }

  bool isTafsirBookmarked(String ayahId) => _tafsirBookmarks.contains(ayahId);

  bool isWordBookmarked(String wordId) => _wordBookmarks.contains(wordId);

  Future<void> toggleTafsirBookmark(String ayahId) async {
    final added = await _progress.toggleBookmark(
      KnowledgeProgressKeys.tafsirBookmarks,
      ayahId,
    );
    if (added) {
      _tafsirBookmarks.add(ayahId);
    } else {
      _tafsirBookmarks.remove(ayahId);
    }
    notifyListeners();
  }

  Future<void> toggleWordBookmark(String wordId) async {
    final added = await _progress.toggleBookmark(
      KnowledgeProgressKeys.wordBookmarks,
      wordId,
    );
    if (added) {
      _wordBookmarks.add(wordId);
    } else {
      _wordBookmarks.remove(wordId);
    }
    notifyListeners();
  }
}
