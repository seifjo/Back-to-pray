import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_search_repository.dart';

class KnowledgeSearchProvider extends ChangeNotifier {
  KnowledgeSearchProvider({
    KnowledgeSearchRepository? repository,
  }) : _repository = repository ?? KnowledgeSearchRepository();

  final KnowledgeSearchRepository _repository;

  String _query = '';
  bool _loading = false;
  String? _error;
  List<KnowledgeSearchHit> _hits = const [];
  Timer? _debounce;

  String get query => _query;
  bool get loading => _loading;
  String? get error => _error;
  List<KnowledgeSearchHit> get hits => _hits;

  void setQuery(String value) {
    _query = value;
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      _hits = const [];
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      unawaited(_runSearch(value));
    });
  }

  Future<void> _runSearch(String value) async {
    try {
      final results = await _repository.search(value);
      if (_query != value) return;
      _hits = results;
      _error = null;
    } catch (e) {
      if (_query != value) return;
      _error = e.toString();
      _hits = const [];
    } finally {
      if (_query == value) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
