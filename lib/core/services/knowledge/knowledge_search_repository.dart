import '../../../data/prophets_catalog.dart';
import '../../../data/quran_data.dart';
import '../../../data/seerah_catalog.dart';
import '../../../models/knowledge/knowledge.dart';
import 'prophet_story_repository.dart';
import 'seerah_repository.dart';
import 'surah_explanation_repository.dart';
import 'tafsir_repository.dart';

enum KnowledgeSearchKind {
  surah,
  prophet,
  seerahPeriod,
  ayahTafsir,
  surahSection,
  prophetChapter,
  seerahChapter,
}

class KnowledgeSearchHit {
  final KnowledgeSearchKind kind;
  final String id;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final bool published;
  final Map<String, String> routeArgs;

  const KnowledgeSearchHit({
    required this.kind,
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.published,
    this.routeArgs = const {},
  });

  String title(bool english) => english ? titleEn : titleAr;

  String subtitle(bool english) => english ? subtitleEn : subtitleAr;
}

/// Offline catalog + published-pack search across knowledge modules.
class KnowledgeSearchRepository {
  KnowledgeSearchRepository({
    TafsirRepository? tafsirRepository,
    SurahExplanationRepository? surahRepository,
    ProphetStoryRepository? prophetRepository,
    SeerahRepository? seerahRepository,
  })  : _tafsir = tafsirRepository ?? TafsirRepository(),
        _surah = surahRepository ?? SurahExplanationRepository(),
        _prophets = prophetRepository ?? ProphetStoryRepository(),
        _seerah = seerahRepository ?? SeerahRepository();

  final TafsirRepository _tafsir;
  final SurahExplanationRepository _surah;
  final ProphetStoryRepository _prophets;
  final SeerahRepository _seerah;

  Future<List<KnowledgeSearchHit>> search(String rawQuery) async {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];

    final hits = <KnowledgeSearchHit>[];

    for (final surah in QuranData.surahs) {
      final hay = [
        '${surah.number}',
        surah.name,
        surah.englishName.toLowerCase(),
      ].join(' ');
      if (!hay.toLowerCase().contains(query) && !surah.name.contains(rawQuery.trim())) {
        continue;
      }
      final published = await _surah.hasPublishedContent(surah.number);
      hits.add(
        KnowledgeSearchHit(
          kind: KnowledgeSearchKind.surah,
          id: '${surah.number}',
          titleEn: surah.englishName,
          titleAr: surah.name,
          subtitleEn: 'Surah ${surah.number}',
          subtitleAr: 'سورة ${surah.number}',
          published: published,
          routeArgs: {'surahId': '${surah.number}'},
        ),
      );
    }

    final publishedProphets = await _prophets.publishedProphetIds();
    for (final entry in ProphetsCatalog.all) {
      final hay = [
        entry.prophetId,
        entry.nameEn.toLowerCase(),
        entry.nameAr,
        '${entry.orderIndex}',
      ].join(' ');
      if (!hay.contains(query) && !entry.nameAr.contains(rawQuery.trim())) {
        continue;
      }
      hits.add(
        KnowledgeSearchHit(
          kind: KnowledgeSearchKind.prophet,
          id: entry.prophetId,
          titleEn: entry.nameEn,
          titleAr: entry.nameAr,
          subtitleEn: 'Prophet · #${entry.orderIndex}',
          subtitleAr: 'نبي · #${entry.orderIndex}',
          published: publishedProphets.contains(entry.prophetId),
          routeArgs: {'prophetId': entry.prophetId},
        ),
      );
    }

    final publishedPeriods = await _seerah.publishedPeriodIds();
    for (final entry in SeerahCatalog.periods) {
      final hay = [
        entry.periodId,
        entry.titleEn.toLowerCase(),
        entry.titleAr,
        entry.subtitleEn.toLowerCase(),
        entry.subtitleAr,
        '${entry.order}',
      ].join(' ');
      if (!hay.contains(query) && !entry.titleAr.contains(rawQuery.trim())) {
        continue;
      }
      hits.add(
        KnowledgeSearchHit(
          kind: KnowledgeSearchKind.seerahPeriod,
          id: entry.periodId,
          titleEn: entry.titleEn,
          titleAr: entry.titleAr,
          subtitleEn: 'Seerah · period ${entry.order}',
          subtitleAr: 'سيرة · فترة ${entry.order}',
          published: publishedPeriods.contains(entry.periodId),
          routeArgs: {'periodId': entry.periodId},
        ),
      );
    }

    // Ayah id direct lookup (e.g. 2:255) — never invents tafsir text.
    final ayah = KnowledgeIds.parseAyahId(rawQuery.trim());
    if (ayah != null) {
      final tafsir = await _tafsir.ayahTafsir(rawQuery.trim());
      hits.insert(
        0,
        KnowledgeSearchHit(
          kind: KnowledgeSearchKind.ayahTafsir,
          id: rawQuery.trim(),
          titleEn: 'Ayah ${ayah.surahId}:${ayah.ayahNumber}',
          titleAr: 'آية ${ayah.surahId}:${ayah.ayahNumber}',
          subtitleEn: 'Ayah explanation',
          subtitleAr: 'تفسير الآية',
          published: tafsir.isPublishedVerified,
          routeArgs: {
            'surahId': '${ayah.surahId}',
            'ayahNumber': '${ayah.ayahNumber}',
          },
        ),
      );
    }

    return hits;
  }
}
