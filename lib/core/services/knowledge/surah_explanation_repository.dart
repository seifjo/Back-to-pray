import '../../../models/knowledge/knowledge.dart';
import 'content_validator.dart';
import 'knowledge_asset_loader.dart';
import 'knowledge_manifest.dart';

/// Single repository for More + Quran surah-explanation entry points.
class SurahExplanationRepository {
  SurahExplanationRepository({
    KnowledgeAssetLoader? loader,
    KnowledgeContentValidator? validator,
    KnowledgeManifestLoader? manifestLoader,
  })  : _loader = loader ?? KnowledgeAssetLoader(),
        _validator = validator ?? KnowledgeContentValidator(),
        _manifestLoader = manifestLoader ?? KnowledgeManifestLoader();

  final KnowledgeAssetLoader _loader;
  final KnowledgeContentValidator _validator;
  final KnowledgeManifestLoader _manifestLoader;

  final Map<int, SurahOverview> _overviews = {};
  final Map<int, List<SurahSection>> _sections = {};
  Future<void>? _loadFuture;

  Future<void> _ensureLoaded() {
    return _loadFuture ??= _load();
  }

  Future<void> _load() async {
    final manifest = await _manifestLoader.load(bundle: _loader.bundle);
    final overviewPack = manifest.packById('surah_overviews');
    final sectionPack = manifest.packById('surah_sections');
    final overviewPath =
        overviewPack?.path ?? 'assets/knowledge/surah/overviews.json';
    final sectionPath =
        sectionPack?.path ?? 'assets/knowledge/surah/sections.json';

    _overviews.clear();
    _sections.clear();

    for (final item
        in await _loader.loadJsonList(overviewPath, listKey: 'items')) {
      final record = SurahOverview.fromJson(item);
      if (record.surahId < 1) continue;
      _overviews[record.surahId] = record;
    }

    final seen = <String>{};
    for (final item
        in await _loader.loadJsonList(sectionPath, listKey: 'items')) {
      final record = SurahSection.fromJson(item);
      if (record.surahId < 1 || record.sectionId.isEmpty) continue;
      if (!seen.add(record.sectionId)) continue;
      (_sections[record.surahId] ??= []).add(record);
    }
    for (final list in _sections.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
  }

  Future<SurahOverview> overview(int surahId) async {
    await _ensureLoaded();
    final hit = _overviews[surahId];
    if (hit == null || !hit.isPublishedVerified) {
      return SurahOverview.unavailable(surahId);
    }
    final check = _validator.validateSurahOverview(hit);
    if (!check.ok) return SurahOverview.unavailable(surahId);
    return hit;
  }

  Future<List<SurahSection>> sections(int surahId) async {
    await _ensureLoaded();
    final list = _sections[surahId] ?? const <SurahSection>[];
    final seen = <String>{};
    return [
      for (final section in list)
        if (section.isPublishedVerified &&
            seen.add(section.sectionId) &&
            _validator.validateSurahSection(section).ok)
          section,
    ];
  }

  /// Surah IDs that currently have any published overview or section.
  Future<Set<int>> publishedSurahIds() async {
    await _ensureLoaded();
    final ids = <int>{};
    for (final entry in _overviews.entries) {
      if (entry.value.isPublishedVerified &&
          _validator.validateSurahOverview(entry.value).ok) {
        ids.add(entry.key);
      }
    }
    for (final entry in _sections.entries) {
      if (entry.value.any(
        (s) =>
            s.isPublishedVerified && _validator.validateSurahSection(s).ok,
      )) {
        ids.add(entry.key);
      }
    }
    return ids;
  }

  Future<bool> hasPublishedContent(int surahId) async {
    final overview = await this.overview(surahId);
    if (overview.isPublishedVerified) return true;
    final sections = await this.sections(surahId);
    return sections.isNotEmpty;
  }
}
