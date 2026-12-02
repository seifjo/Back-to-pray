import 'content_status.dart';
import 'knowledge_text.dart';
import 'source_reference.dart';

class ProphetProfile {
  final String prophetId;
  final int orderIndex;
  final String nameAr;
  final String nameEn;
  final String honorific;
  final bool available;
  final DualLayerText introduction;
  final DualLayerText lineageBackground;
  final DualLayerText missionSummary;
  final List<String> quranPassageAyahIds;
  final String chronologyCertaintyNote;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const ProphetProfile({
    required this.prophetId,
    required this.orderIndex,
    required this.nameAr,
    required this.nameEn,
    required this.available,
    this.honorific = '',
    this.introduction = const DualLayerText(),
    this.lineageBackground = const DualLayerText(),
    this.missionSummary = const DualLayerText(),
    this.quranPassageAyahIds = const [],
    this.chronologyCertaintyNote = '',
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  String name(bool english) =>
      english || nameAr.isEmpty ? nameEn : nameAr;

  factory ProphetProfile.unavailable(String prophetId) {
    return ProphetProfile(
      prophetId: prophetId,
      orderIndex: 0,
      nameAr: '',
      nameEn: '',
      available: false,
    );
  }

  factory ProphetProfile.fromJson(Map<String, dynamic> json) {
    return ProphetProfile(
      prophetId:
          json['prophet_id']?.toString() ?? json['prophetId']?.toString() ?? '',
      orderIndex: json['order_index'] as int? ??
          int.tryParse(json['orderIndex']?.toString() ?? '') ??
          0,
      nameAr: json['name_ar']?.toString() ?? json['nameAr']?.toString() ?? '',
      nameEn: json['name_en']?.toString() ?? json['nameEn']?.toString() ?? '',
      honorific: json['honorific']?.toString() ?? '',
      available: json['available'] as bool? ?? true,
      introduction: DualLayerText.fromJson(
        json['introduction'] is Map
            ? Map<String, dynamic>.from(json['introduction'] as Map)
            : null,
      ),
      lineageBackground: DualLayerText.fromJson(
        json['lineage_background'] is Map
            ? Map<String, dynamic>.from(json['lineage_background'] as Map)
            : null,
      ),
      missionSummary: DualLayerText.fromJson(
        json['mission_summary'] is Map
            ? Map<String, dynamic>.from(json['mission_summary'] as Map)
            : null,
      ),
      quranPassageAyahIds: knowledgeStringList(
        json['quran_passage_ayah_ids'] ?? json['quranPassageAyahIds'],
      ),
      chronologyCertaintyNote: json['chronology_certainty_note']?.toString() ??
          json['chronologyCertaintyNote']?.toString() ??
          '',
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}

class ProphetStoryChapter {
  final String chapterId;
  final String prophetId;
  final int order;
  final bool available;
  final String titleAr;
  final String titleEn;
  final DualLayerText narrative;
  final DualLayerText sourceContext;
  final List<String> quranRefs;
  final List<SourceReference> hadithRefs;
  final List<String> lessonsAr;
  final String certaintyNotes;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const ProphetStoryChapter({
    required this.chapterId,
    required this.prophetId,
    required this.order,
    required this.available,
    this.titleAr = '',
    this.titleEn = '',
    this.narrative = const DualLayerText(),
    this.sourceContext = const DualLayerText(),
    this.quranRefs = const [],
    this.hadithRefs = const [],
    this.lessonsAr = const [],
    this.certaintyNotes = '',
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  String title(bool english) =>
      english || titleAr.isEmpty ? titleEn : titleAr;

  factory ProphetStoryChapter.fromJson(Map<String, dynamic> json) {
    return ProphetStoryChapter(
      chapterId: json['chapter_id']?.toString() ??
          json['chapterId']?.toString() ??
          '',
      prophetId:
          json['prophet_id']?.toString() ?? json['prophetId']?.toString() ?? '',
      order: json['order'] as int? ??
          int.tryParse(json['order']?.toString() ?? '') ??
          0,
      available: json['available'] as bool? ?? true,
      titleAr:
          json['title_ar']?.toString() ?? json['titleAr']?.toString() ?? '',
      titleEn:
          json['title_en']?.toString() ?? json['titleEn']?.toString() ?? '',
      narrative: DualLayerText.fromJson(
        json['narrative'] is Map
            ? Map<String, dynamic>.from(json['narrative'] as Map)
            : null,
      ),
      sourceContext: DualLayerText.fromJson(
        json['source_context'] is Map
            ? Map<String, dynamic>.from(json['source_context'] as Map)
            : null,
      ),
      quranRefs: knowledgeStringList(json['quran_refs'] ?? json['quranRefs']),
      hadithRefs: knowledgeSources(json['hadith_refs'] ?? json['hadithRefs']),
      lessonsAr: knowledgeStringList(json['lessons_ar'] ?? json['lessonsAr']),
      certaintyNotes: json['certainty_notes']?.toString() ??
          json['certaintyNotes']?.toString() ??
          '',
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}
