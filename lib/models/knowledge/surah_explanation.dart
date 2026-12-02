import 'content_status.dart';
import 'knowledge_text.dart';
import 'source_reference.dart';

enum RevelationType {
  meccan,
  medinan,
  unknown,
}

extension RevelationTypeX on RevelationType {
  String get wireName => switch (this) {
        RevelationType.meccan => 'meccan',
        RevelationType.medinan => 'medinan',
        RevelationType.unknown => 'unknown',
      };

  static RevelationType parse(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'meccan':
      case 'makki':
      case 'makkah':
        return RevelationType.meccan;
      case 'medinan':
      case 'madani':
      case 'madinah':
        return RevelationType.medinan;
      default:
        return RevelationType.unknown;
    }
  }
}

class SurahOverview {
  final int surahId;
  final String nameAr;
  final String nameEn;
  final bool available;
  final RevelationType revelationType;
  final String revelationSource;
  final int ayahCount;
  final DualLayerText nameExplanation;
  final DualLayerText historicalContext;
  final DualLayerText asbab;
  final DualLayerText mainTheme;
  final DualLayerText objectives;
  final DualLayerText adjacentSurahNotes;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const SurahOverview({
    required this.surahId,
    required this.nameAr,
    required this.nameEn,
    required this.available,
    this.revelationType = RevelationType.unknown,
    this.revelationSource = '',
    this.ayahCount = 0,
    this.nameExplanation = const DualLayerText(),
    this.historicalContext = const DualLayerText(),
    this.asbab = const DualLayerText(),
    this.mainTheme = const DualLayerText(),
    this.objectives = const DualLayerText(),
    this.adjacentSurahNotes = const DualLayerText(),
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  factory SurahOverview.unavailable(int surahId) {
    return SurahOverview(
      surahId: surahId,
      nameAr: '',
      nameEn: '',
      available: false,
    );
  }

  factory SurahOverview.fromJson(Map<String, dynamic> json) {
    return SurahOverview(
      surahId: json['surah_id'] as int? ??
          int.tryParse(json['surahId']?.toString() ?? '') ??
          0,
      nameAr: json['name_ar']?.toString() ?? json['nameAr']?.toString() ?? '',
      nameEn: json['name_en']?.toString() ?? json['nameEn']?.toString() ?? '',
      available: json['available'] as bool? ?? true,
      revelationType: RevelationTypeX.parse(
        json['revelation_type']?.toString() ?? json['revelationType']?.toString(),
      ),
      revelationSource: json['revelation_source']?.toString() ??
          json['revelationSource']?.toString() ??
          '',
      ayahCount: json['ayah_count'] as int? ??
          int.tryParse(json['ayahCount']?.toString() ?? '') ??
          0,
      nameExplanation: DualLayerText.fromJson(
        json['name_explanation'] is Map
            ? Map<String, dynamic>.from(json['name_explanation'] as Map)
            : null,
      ),
      historicalContext: DualLayerText.fromJson(
        json['historical_context'] is Map
            ? Map<String, dynamic>.from(json['historical_context'] as Map)
            : null,
      ),
      asbab: DualLayerText.fromJson(
        json['asbab'] is Map
            ? Map<String, dynamic>.from(json['asbab'] as Map)
            : null,
      ),
      mainTheme: DualLayerText.fromJson(
        json['main_theme'] is Map
            ? Map<String, dynamic>.from(json['main_theme'] as Map)
            : null,
      ),
      objectives: DualLayerText.fromJson(
        json['objectives'] is Map
            ? Map<String, dynamic>.from(json['objectives'] as Map)
            : null,
      ),
      adjacentSurahNotes: DualLayerText.fromJson(
        json['adjacent_surah_notes'] is Map
            ? Map<String, dynamic>.from(json['adjacent_surah_notes'] as Map)
            : null,
      ),
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}

class SurahSection {
  final String sectionId;
  final int surahId;
  final int order;
  final bool available;
  final String titleAr;
  final String titleEn;
  final int ayahFrom;
  final int ayahTo;
  final DualLayerText body;
  final List<KnowledgeVocabularyEntry> vocabulary;
  final DualLayerText verseConnections;
  final DualLayerText historicalContext;
  final List<String> lessonsAr;
  final List<String> applicationsAr;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const SurahSection({
    required this.sectionId,
    required this.surahId,
    required this.order,
    required this.available,
    this.titleAr = '',
    this.titleEn = '',
    this.ayahFrom = 0,
    this.ayahTo = 0,
    this.body = const DualLayerText(),
    this.vocabulary = const [],
    this.verseConnections = const DualLayerText(),
    this.historicalContext = const DualLayerText(),
    this.lessonsAr = const [],
    this.applicationsAr = const [],
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  String title(bool english) =>
      english || titleAr.isEmpty ? titleEn : titleAr;

  factory SurahSection.fromJson(Map<String, dynamic> json) {
    return SurahSection(
      sectionId: json['section_id']?.toString() ??
          json['sectionId']?.toString() ??
          '',
      surahId: json['surah_id'] as int? ??
          int.tryParse(json['surahId']?.toString() ?? '') ??
          0,
      order: json['order'] as int? ??
          int.tryParse(json['order']?.toString() ?? '') ??
          0,
      available: json['available'] as bool? ?? true,
      titleAr:
          json['title_ar']?.toString() ?? json['titleAr']?.toString() ?? '',
      titleEn:
          json['title_en']?.toString() ?? json['titleEn']?.toString() ?? '',
      ayahFrom: json['ayah_from'] as int? ??
          int.tryParse(json['ayahFrom']?.toString() ?? '') ??
          0,
      ayahTo: json['ayah_to'] as int? ??
          int.tryParse(json['ayahTo']?.toString() ?? '') ??
          0,
      body: DualLayerText.fromJson(
        json['body'] is Map
            ? Map<String, dynamic>.from(json['body'] as Map)
            : null,
      ),
      vocabulary: knowledgeVocabulary(json['vocabulary']),
      verseConnections: DualLayerText.fromJson(
        json['verse_connections'] is Map
            ? Map<String, dynamic>.from(json['verse_connections'] as Map)
            : null,
      ),
      historicalContext: DualLayerText.fromJson(
        json['historical_context'] is Map
            ? Map<String, dynamic>.from(json['historical_context'] as Map)
            : null,
      ),
      lessonsAr: knowledgeStringList(json['lessons_ar'] ?? json['lessonsAr']),
      applicationsAr: knowledgeStringList(
        json['applications_ar'] ?? json['applicationsAr'],
      ),
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}
