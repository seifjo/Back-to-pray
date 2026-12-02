import '../../../models/knowledge/knowledge.dart';
import 'knowledge_asset_loader.dart';
import 'knowledge_manifest.dart';

class SeerahRepository {
  SeerahRepository({
    KnowledgeAssetLoader? loader,
    KnowledgeManifestLoader? manifestLoader,
  })  : _loader = loader ?? KnowledgeAssetLoader(),
        _manifestLoader = manifestLoader ?? KnowledgeManifestLoader();

  final KnowledgeAssetLoader _loader;
  final KnowledgeManifestLoader _manifestLoader;

  final List<SeerahPeriod> _periods = [];
  final Map<String, List<SeerahChapter>> _chapters = {};
  Future<void>? _loadFuture;

  Future<void> _ensureLoaded() {
    return _loadFuture ??= _load();
  }

  Future<void> _load() async {
    final manifest = await _manifestLoader.load(bundle: _loader.bundle);
    final periodsPack = manifest.packById('seerah_periods');
    final chaptersPack = manifest.packById('seerah_chapters');
    final periodsPath =
        periodsPack?.path ?? 'assets/knowledge/seerah/periods.json';
    final chaptersPath =
        chaptersPack?.path ?? 'assets/knowledge/seerah/chapters.json';

    _periods.clear();
    _chapters.clear();

    for (final item
        in await _loader.loadJsonList(periodsPath, listKey: 'items')) {
      _periods.add(SeerahPeriod.fromJson(item));
    }
    _periods.sort((a, b) => a.order.compareTo(b.order));

    final seen = <String>{};
    for (final item
        in await _loader.loadJsonList(chaptersPath, listKey: 'items')) {
      final chapter = SeerahChapter.fromJson(item);
      if (chapter.periodId.isEmpty || chapter.chapterId.isEmpty) continue;
      if (!seen.add(chapter.chapterId)) continue;
      (_chapters[chapter.periodId] ??= []).add(chapter);
    }
    for (final list in _chapters.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
  }

  Future<List<SeerahPeriod>> publishedPeriods() async {
    await _ensureLoaded();
    return _periods.where((p) => p.isPublishedVerified).toList();
  }

  Future<List<SeerahChapter>> chaptersForPeriod(String periodId) async {
    await _ensureLoaded();
    final seen = <String>{};
    return [
      for (final chapter in _chapters[periodId] ?? const <SeerahChapter>[])
        if (chapter.isPublishedVerified && seen.add(chapter.chapterId)) chapter,
    ];
  }

  Future<SeerahChapter> chapter(String chapterId) async {
    await _ensureLoaded();
    for (final list in _chapters.values) {
      for (final chapter in list) {
        if (chapter.chapterId == chapterId) {
          if (!chapter.isPublishedVerified) {
            return SeerahChapter.unavailable(chapterId);
          }
          return chapter;
        }
      }
    }
    return SeerahChapter.unavailable(chapterId);
  }

  Future<Set<String>> publishedPeriodIds() async {
    await _ensureLoaded();
    final ids = <String>{
      for (final period in _periods)
        if (period.isPublishedVerified) period.periodId,
    };
    for (final entry in _chapters.entries) {
      if (entry.value.any((c) => c.isPublishedVerified)) {
        ids.add(entry.key);
      }
    }
    return ids;
  }

  Future<SeerahPeriod?> period(String periodId) async {
    await _ensureLoaded();
    for (final period in _periods) {
      if (period.periodId == periodId && period.isPublishedVerified) {
        return period;
      }
    }
    return null;
  }

  Future<bool> hasPublishedContent(String periodId) async {
    final hit = await period(periodId);
    if (hit != null) return true;
    return (await chaptersForPeriod(periodId)).isNotEmpty;
  }
}
