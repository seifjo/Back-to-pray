import 'content_status.dart';
import 'knowledge_text.dart';
import 'source_reference.dart';

class SeerahPeriod {
  final String periodId;
  final int order;
  final String titleAr;
  final String titleEn;
  final DualLayerText summary;
  final bool available;
  final ContentStatus status;
  final String version;

  const SeerahPeriod({
    required this.periodId,
    required this.order,
    required this.titleAr,
    required this.titleEn,
    required this.available,
    this.summary = const DualLayerText(),
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  String title(bool english) =>
      english || titleAr.isEmpty ? titleEn : titleAr;

  factory SeerahPeriod.fromJson(Map<String, dynamic> json) {
    return SeerahPeriod(
      periodId: json['period_id']?.toString() ??
          json['periodId']?.toString() ??
          '',
      order: json['order'] as int? ??
          int.tryParse(json['order']?.toString() ?? '') ??
          0,
      titleAr:
          json['title_ar']?.toString() ?? json['titleAr']?.toString() ?? '',
      titleEn:
          json['title_en']?.toString() ?? json['titleEn']?.toString() ?? '',
      available: json['available'] as bool? ?? true,
      summary: DualLayerText.fromJson(
        json['summary'] is Map
            ? Map<String, dynamic>.from(json['summary'] as Map)
            : null,
      ),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}

class SeerahChapter {
  final String chapterId;
  final String periodId;
  final int order;
  final bool available;
  final String titleAr;
  final String titleEn;
  final DualLayerText narrative;
  final DualLayerText chronologyNotes;
  final List<String> personalities;
  final List<String> quranRefs;
  final List<SourceReference> hadithRefs;
  final DualLayerText historicalBackground;
  final List<String> lessonsAr;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const SeerahChapter({
    required this.chapterId,
    required this.periodId,
    required this.order,
    required this.available,
    this.titleAr = '',
    this.titleEn = '',
    this.narrative = const DualLayerText(),
    this.chronologyNotes = const DualLayerText(),
    this.personalities = const [],
    this.quranRefs = const [],
    this.hadithRefs = const [],
    this.historicalBackground = const DualLayerText(),
    this.lessonsAr = const [],
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  String title(bool english) =>
      english || titleAr.isEmpty ? titleEn : titleAr;

  factory SeerahChapter.unavailable(String chapterId) {
    return SeerahChapter(
      chapterId: chapterId,
      periodId: '',
      order: 0,
      available: false,
    );
  }

  factory SeerahChapter.fromJson(Map<String, dynamic> json) {
    return SeerahChapter(
      chapterId: json['chapter_id']?.toString() ??
          json['chapterId']?.toString() ??
          '',
      periodId:
          json['period_id']?.toString() ?? json['periodId']?.toString() ?? '',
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
      chronologyNotes: DualLayerText.fromJson(
        json['chronology_notes'] is Map
            ? Map<String, dynamic>.from(json['chronology_notes'] as Map)
            : null,
      ),
      personalities:
          knowledgeStringList(json['personalities']),
      quranRefs: knowledgeStringList(json['quran_refs'] ?? json['quranRefs']),
      hadithRefs: knowledgeSources(json['hadith_refs'] ?? json['hadithRefs']),
      historicalBackground: DualLayerText.fromJson(
        json['historical_background'] is Map
            ? Map<String, dynamic>.from(json['historical_background'] as Map)
            : null,
      ),
      lessonsAr: knowledgeStringList(json['lessons_ar'] ?? json['lessonsAr']),
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}
