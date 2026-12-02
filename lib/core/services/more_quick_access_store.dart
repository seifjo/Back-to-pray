import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/more_features_catalog.dart';

/// Persists pinned More-hub features for Quick Access.
class MoreQuickAccessStore extends ChangeNotifier {
  static const _pinsKey = 'more_quick_access_pins_v1';
  static const _recentKey = 'more_quick_access_recent_v1';
  static const _maxRecent = 8;
  static const _maxPins = 12;

  List<String> _pinnedIds = const [];
  List<String> _recentIds = const [];
  bool _loaded = false;

  List<String> get pinnedIds => List.unmodifiable(_pinnedIds);
  List<String> get recentIds => List.unmodifiable(_recentIds);
  bool get isLoaded => _loaded;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _pinnedIds = prefs.getStringList(_pinsKey) ?? const [];
    _recentIds = prefs.getStringList(_recentKey) ?? const [];
    _loaded = true;
    notifyListeners();
  }

  bool isPinned(String featureId) => _pinnedIds.contains(featureId);

  Future<void> togglePin(String featureId) async {
    await ensureLoaded();
    final next = List<String>.from(_pinnedIds);
    if (next.contains(featureId)) {
      next.remove(featureId);
    } else {
      next.insert(0, featureId);
      if (next.length > _maxPins) {
        next.removeRange(_maxPins, next.length);
      }
    }
    _pinnedIds = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_pinsKey, _pinnedIds);
    notifyListeners();
  }

  Future<void> recordOpen(String featureId) async {
    await ensureLoaded();
    final next = List<String>.from(_recentIds)
      ..remove(featureId)
      ..insert(0, featureId);
    if (next.length > _maxRecent) {
      next.removeRange(_maxRecent, next.length);
    }
    _recentIds = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recentIds);
    notifyListeners();
  }

  List<MoreFeature> quickAccessFeatures() {
    final byId = {
      for (final f in MoreFeaturesCatalog.features) f.id: f,
    };
    final pinned = [
      for (final id in _pinnedIds)
        if (byId[id] != null) byId[id]!,
    ];
    if (pinned.isNotEmpty) return pinned;

    // Fallback: recent opens, then curated defaults.
    final recent = [
      for (final id in _recentIds)
        if (byId[id] != null) byId[id]!,
    ];
    if (recent.isNotEmpty) return recent.take(6).toList();

    const defaults = [
      'adhkar',
      'tasbeeh',
      'qibla',
      'saved_library',
      'journeys',
      'quiz',
    ];
    return [
      for (final id in defaults)
        if (byId[id] != null) byId[id]!,
    ];
  }
}
