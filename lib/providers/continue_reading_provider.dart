import 'package:flutter/foundation.dart';

import '../core/services/knowledge/knowledge_progress_store.dart';
import '../data/prophets_catalog.dart';
import '../data/quran_data.dart';
import '../data/seerah_catalog.dart';
import '../models/knowledge/knowledge.dart';

enum ContinueReadingDomain {
  tafsir,
  surahExplanation,
  prophet,
  seerah,
}

class ContinueReadingEntry {
  final ContinueReadingDomain domain;
  final String cursorId;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final DateTime updatedAt;
  final Map<String, String> routeArgs;

  const ContinueReadingEntry({
    required this.domain,
    required this.cursorId,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.updatedAt,
    this.routeArgs = const {},
  });

  String title(bool english) => english ? titleEn : titleAr;

  String subtitle(bool english) => english ? subtitleEn : subtitleAr;
}

class ContinueReadingProvider extends ChangeNotifier {
  ContinueReadingProvider({
    KnowledgeProgressStore? progressStore,
  }) : _progress = progressStore ?? KnowledgeProgressStore();

  final KnowledgeProgressStore _progress;

  bool _loading = false;
  List<ContinueReadingEntry> _entries = const [];

  bool get loading => _loading;
  List<ContinueReadingEntry> get entries => _entries;

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();
    try {
      final cursors = await Future.wait([
        _progress.loadCursor(KnowledgeProgressKeys.tafsirProgress),
        _progress.loadCursor(KnowledgeProgressKeys.surahExplanationProgress),
        _progress.loadCursor(KnowledgeProgressKeys.prophetProgress),
        _progress.loadCursor(KnowledgeProgressKeys.seerahProgress),
      ]);
      final built = <ContinueReadingEntry>[
        if (cursors[0] != null) _fromTafsir(cursors[0]!),
        if (cursors[1] != null) _fromSurah(cursors[1]!),
        if (cursors[2] != null) _fromProphet(cursors[2]!),
        if (cursors[3] != null) _fromSeerah(cursors[3]!),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _entries = built;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  ContinueReadingEntry _fromTafsir(KnowledgeReadingCursor cursor) {
    final parsed = KnowledgeIds.parseAyahId(cursor.id);
    String titleEn = 'Ayah explanation';
    String titleAr = 'تفسير آية';
    if (parsed != null) {
      final surah = QuranData.surahs.firstWhere(
        (s) => s.number == parsed.surahId,
        orElse: () => QuranData.surahs.first,
      );
      titleEn = '${surah.englishName} · ${parsed.ayahNumber}';
      titleAr = '${surah.name} · ${parsed.ayahNumber}';
    }
    return ContinueReadingEntry(
      domain: ContinueReadingDomain.tafsir,
      cursorId: cursor.id,
      titleEn: titleEn,
      titleAr: titleAr,
      subtitleEn: 'Continue tafsir',
      subtitleAr: 'متابعة التفسير',
      updatedAt: cursor.updatedAt,
      routeArgs: {
        if (parsed != null) 'surahId': '${parsed.surahId}',
        if (parsed != null) 'ayahNumber': '${parsed.ayahNumber}',
      },
    );
  }

  ContinueReadingEntry _fromSurah(KnowledgeReadingCursor cursor) {
    var surahId = 0;
    if (cursor.id.startsWith('surah:')) {
      surahId = int.tryParse(cursor.id.substring(6)) ?? 0;
    } else {
      final parts = cursor.id.split(':');
      surahId = int.tryParse(parts.first) ?? 0;
    }
    final surah = QuranData.surahs.firstWhere(
      (s) => s.number == surahId,
      orElse: () => QuranData.surahs.first,
    );
    return ContinueReadingEntry(
      domain: ContinueReadingDomain.surahExplanation,
      cursorId: cursor.id,
      titleEn: surah.englishName,
      titleAr: surah.name,
      subtitleEn: 'Continue surah explanation',
      subtitleAr: 'متابعة شرح السورة',
      updatedAt: cursor.updatedAt,
      routeArgs: {
        'surahId': '${surah.number}',
        if (cursor.id.contains(':sec:')) 'sectionId': cursor.id,
      },
    );
  }

  ContinueReadingEntry _fromProphet(KnowledgeReadingCursor cursor) {
    var prophetId = cursor.id;
    if (prophetId.startsWith('prophet:')) {
      prophetId = prophetId.substring(8);
    } else if (prophetId.contains(':ch:')) {
      prophetId = prophetId.split(':ch:').first;
    }
    final entry = ProphetsCatalog.byId(prophetId);
    return ContinueReadingEntry(
      domain: ContinueReadingDomain.prophet,
      cursorId: cursor.id,
      titleEn: entry?.nameEn ?? prophetId,
      titleAr: entry?.nameAr ?? prophetId,
      subtitleEn: 'Continue prophet story',
      subtitleAr: 'متابعة قصة النبي',
      updatedAt: cursor.updatedAt,
      routeArgs: {
        'prophetId': prophetId,
        if (cursor.id.contains(':ch:')) 'chapterId': cursor.id,
      },
    );
  }

  ContinueReadingEntry _fromSeerah(KnowledgeReadingCursor cursor) {
    var periodId = cursor.id;
    if (periodId.startsWith('seerah:')) {
      periodId = periodId.substring(7);
    } else if (periodId.contains(':ch:')) {
      periodId = periodId.split(':ch:').first;
    }
    final entry = SeerahCatalog.byId(periodId);
    return ContinueReadingEntry(
      domain: ContinueReadingDomain.seerah,
      cursorId: cursor.id,
      titleEn: entry?.titleEn ?? periodId,
      titleAr: entry?.titleAr ?? periodId,
      subtitleEn: 'Continue Seerah',
      subtitleAr: 'متابعة السيرة',
      updatedAt: cursor.updatedAt,
      routeArgs: {
        'periodId': periodId,
        if (cursor.id.contains(':ch:')) 'chapterId': cursor.id,
      },
    );
  }
}
