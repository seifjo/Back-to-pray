import '../../../models/knowledge/knowledge.dart';
import 'knowledge_asset_loader.dart';
import 'knowledge_manifest.dart';

class ProphetStoryRepository {
  ProphetStoryRepository({
    KnowledgeAssetLoader? loader,
    KnowledgeManifestLoader? manifestLoader,
  })  : _loader = loader ?? KnowledgeAssetLoader(),
        _manifestLoader = manifestLoader ?? KnowledgeManifestLoader();

  final KnowledgeAssetLoader _loader;
  final KnowledgeManifestLoader _manifestLoader;

  final Map<String, ProphetProfile> _profiles = {};
  final Map<String, List<ProphetStoryChapter>> _chapters = {};
  Future<void>? _loadFuture;

  Future<void> _ensureLoaded() {
    return _loadFuture ??= _load();
  }

  Future<void> _load() async {
    final manifest = await _manifestLoader.load(bundle: _loader.bundle);
    final indexPack = manifest.packById('prophets_index');
    final chaptersPack = manifest.packById('prophets_chapters');
    final indexPath =
        indexPack?.path ?? 'assets/knowledge/prophets/index.json';
    final chaptersPath =
        chaptersPack?.path ?? 'assets/knowledge/prophets/chapters.json';

    _profiles.clear();
    _chapters.clear();

    for (final item
        in await _loader.loadJsonList(indexPath, listKey: 'items')) {
      final profile = ProphetProfile.fromJson(item);
      if (profile.prophetId.isEmpty) continue;
      _profiles[profile.prophetId] = profile;
    }

    // Deduplicate by chapter_id in case of pack merge glitches.
    final seen = <String>{};
    for (final item
        in await _loader.loadJsonList(chaptersPath, listKey: 'items')) {
      final chapter = ProphetStoryChapter.fromJson(item);
      if (chapter.prophetId.isEmpty || chapter.chapterId.isEmpty) continue;
      if (!seen.add(chapter.chapterId)) continue;
      (_chapters[chapter.prophetId] ??= []).add(chapter);
    }
    for (final list in _chapters.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
  }

  Future<List<ProphetProfile>> publishedProphets() async {
    await _ensureLoaded();
    final list = _profiles.values
        .where((p) => p.isPublishedVerified)
        .toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return list;
  }

  Future<ProphetProfile> prophet(String prophetId) async {
    await _ensureLoaded();
    final hit = _profiles[prophetId];
    if (hit == null || !hit.isPublishedVerified) {
      return ProphetProfile.unavailable(prophetId);
    }
    return hit;
  }

  Future<List<ProphetStoryChapter>> chapters(String prophetId) async {
    await _ensureLoaded();
    final seen = <String>{};
    return [
      for (final chapter in _chapters[prophetId] ?? const <ProphetStoryChapter>[])
        if (chapter.isPublishedVerified && seen.add(chapter.chapterId)) chapter,
    ];
  }

  Future<Set<String>> publishedProphetIds() async {
    await _ensureLoaded();
    return {
      for (final profile in _profiles.values)
        if (profile.isPublishedVerified) profile.prophetId,
    };
  }

  Future<bool> hasPublishedContent(String prophetId) async {
    final profile = await prophet(prophetId);
    if (profile.isPublishedVerified) return true;
    return (await chapters(prophetId)).isNotEmpty;
  }

  Future<ProphetStoryChapter?> chapter(
    String prophetId,
    String chapterId,
  ) async {
    final list = await chapters(prophetId);
    for (final item in list) {
      if (item.chapterId == chapterId) return item;
    }
    return null;
  }
}
