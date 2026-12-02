import '../../../models/knowledge/knowledge.dart';
import 'content_validator.dart';
import 'knowledge_asset_loader.dart';
import 'knowledge_manifest.dart';

/// Loads ayah/word tafsir packs. Only [ContentStatus.published] is returned
/// as verified content; everything else surfaces as unavailable.
///
/// Ayah bodies are loaded lazily per surah from
/// `assets/knowledge/tafsir/ayah_by_surah/{NNN}.json` when present.
/// [ayah_index.json] may be a thin id list or a legacy full items pack.
class TafsirRepository {
  TafsirRepository({
    KnowledgeAssetLoader? loader,
    KnowledgeContentValidator? validator,
    KnowledgeManifestLoader? manifestLoader,
  })  : _loader = loader ?? KnowledgeAssetLoader(),
        _validator = validator ?? KnowledgeContentValidator(),
        _manifestLoader = manifestLoader ?? KnowledgeManifestLoader();

  final KnowledgeAssetLoader _loader;
  final KnowledgeContentValidator _validator;
  final KnowledgeManifestLoader _manifestLoader;

  KnowledgeManifest? _manifest;
  final Map<String, AyahTafsir> _ayahCache = {};
  final Map<String, WordExplanation> _wordCache = {};
  final Set<int> _loadedSurahs = {};
  List<String>? _publishedIdIndex;
  bool _ayahIndexLoaded = false;
  bool _wordIndexLoaded = false;
  bool _usePerSurahPacks = false;

  Future<KnowledgeManifest> manifest() async {
    return _manifest ??= await _manifestLoader.load(bundle: _loader.bundle);
  }

  Future<AyahTafsir> ayahTafsir(String ayahId) async {
    await _ensureAyahIndex();
    final parsed = KnowledgeIds.parseAyahId(ayahId);
    if (parsed != null && _usePerSurahPacks) {
      await _ensureSurahPack(parsed.surahId);
    }
    final hit = _ayahCache[ayahId];
    if (hit == null) return AyahTafsir.unavailable(ayahId);
    if (!hit.isPublishedVerified) return AyahTafsir.unavailable(ayahId);
    final check = _validator.validateAyahTafsir(hit);
    if (!check.ok) return AyahTafsir.unavailable(ayahId);
    return hit;
  }

  Future<WordExplanation> wordExplanation(String wordId) async {
    await _ensureWordIndex();
    final hit = _wordCache[wordId];
    if (hit == null) {
      final parsed = KnowledgeIds.parseWordId(wordId);
      return WordExplanation.unavailable(
        wordId: wordId,
        ayahId: parsed == null
            ? ''
            : KnowledgeIds.ayahId(parsed.surahId, parsed.ayahNumber),
      );
    }
    if (!hit.isPublishedVerified) {
      return WordExplanation.unavailable(
        wordId: wordId,
        ayahId: hit.ayahId,
        surfaceAr: hit.surfaceAr,
      );
    }
    return hit;
  }

  /// Published ayah ids currently available in packs (may be empty).
  Future<List<String>> publishedAyahIds() async {
    await _ensureAyahIndex();
    if (_publishedIdIndex != null) {
      return List<String>.from(_publishedIdIndex!)..sort();
    }
    return _ayahCache.values
        .where((t) => t.isPublishedVerified)
        .map((t) => t.ayahId)
        .toList()
      ..sort();
  }

  Future<void> _ensureAyahIndex() async {
    if (_ayahIndexLoaded) return;
    final manifest = await this.manifest();
    final pack = manifest.packById('tafsir_ayah');
    final path = pack?.path ?? 'assets/knowledge/tafsir/ayah_index.json';
    final map = await _loader.loadJsonMap(path);
    if (map == null) {
      _ayahIndexLoaded = true;
      return;
    }

    final meta = map['_meta'];
    if (meta is Map && meta['storage'] == 'per_surah') {
      _usePerSurahPacks = true;
      final ids = map['published_ids'];
      if (ids is List) {
        _publishedIdIndex = [
          for (final id in ids)
            if (id is String && id.contains(':')) id,
        ];
      }
      _ayahIndexLoaded = true;
      return;
    }

    final items = map['items'];
    if (items is List) {
      for (final item in items) {
        if (item is! Map) continue;
        final record = AyahTafsir.fromJson(Map<String, dynamic>.from(item));
        if (record.ayahId.isEmpty) continue;
        _ayahCache[record.ayahId] = record;
      }
    }
    _ayahIndexLoaded = true;
  }

  Future<void> _ensureSurahPack(int surahId) async {
    if (_loadedSurahs.contains(surahId)) return;
    final path =
        'assets/knowledge/tafsir/ayah_by_surah/${surahId.toString().padLeft(3, '0')}.json';
    final items = await _loader.loadJsonList(path, listKey: 'items');
    for (final item in items) {
      final record = AyahTafsir.fromJson(item);
      if (record.ayahId.isEmpty) continue;
      _ayahCache[record.ayahId] = record;
    }
    _loadedSurahs.add(surahId);
  }

  Future<void> _ensureWordIndex() async {
    if (_wordIndexLoaded) return;
    final manifest = await this.manifest();
    final pack = manifest.packById('tafsir_words');
    final path = pack?.path ?? 'assets/knowledge/tafsir/words_index.json';
    final items = await _loader.loadJsonList(path, listKey: 'items');
    for (final item in items) {
      final record = WordExplanation.fromJson(item);
      if (record.wordId.isEmpty) continue;
      _wordCache[record.wordId] = record;
    }
    _wordIndexLoaded = true;
  }
}
