import 'content_status.dart';
import 'knowledge_ids.dart';
import 'knowledge_text.dart';
import 'source_reference.dart';

/// Ayah-level tafsir record. Quran text itself always comes from QuranService.
class AyahTafsir {
  final String ayahId;
  final int surahId;
  final int ayahNumber;
  final bool available;
  final DualLayerText body;
  final List<KnowledgeVocabularyEntry> vocabulary;
  final DualLayerText context;
  final DualLayerText asbabAlNuzul;
  final List<String> lessonsAr;
  final List<String> benefitsAr;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const AyahTafsir({
    required this.ayahId,
    required this.surahId,
    required this.ayahNumber,
    required this.available,
    this.body = const DualLayerText(),
    this.vocabulary = const [],
    this.context = const DualLayerText(),
    this.asbabAlNuzul = const DualLayerText(),
    this.lessonsAr = const [],
    this.benefitsAr = const [],
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  factory AyahTafsir.unavailable(String ayahId) {
    final parsed = KnowledgeIds.parseAyahId(ayahId);
    return AyahTafsir(
      ayahId: ayahId,
      surahId: parsed?.surahId ?? 0,
      ayahNumber: parsed?.ayahNumber ?? 0,
      available: false,
    );
  }

  factory AyahTafsir.fromJson(Map<String, dynamic> json) {
    final ayahId = json['ayah_id']?.toString() ??
        json['ayahId']?.toString() ??
        '';
    final parsed = KnowledgeIds.parseAyahId(ayahId);
    final surahId = json['surah_id'] as int? ??
        int.tryParse(json['surahId']?.toString() ?? '') ??
        parsed?.surahId ??
        0;
    final ayahNumber = json['ayah_number'] as int? ??
        int.tryParse(json['ayahNumber']?.toString() ?? '') ??
        parsed?.ayahNumber ??
        0;
    return AyahTafsir(
      ayahId: ayahId.isEmpty
          ? KnowledgeIds.ayahId(surahId, ayahNumber)
          : ayahId,
      surahId: surahId,
      ayahNumber: ayahNumber,
      available: json['available'] as bool? ?? true,
      body: DualLayerText.fromJson(
        json['body'] is Map
            ? Map<String, dynamic>.from(json['body'] as Map)
            : {
                'classical_ar': json['classical_ar'] ?? json['classicalAr'],
                'egyptian_ar': json['egyptian_ar'] ?? json['egyptianAr'],
                'en': json['en'],
              },
      ),
      vocabulary: knowledgeVocabulary(json['vocabulary']),
      context: DualLayerText.fromJson(
        json['context'] is Map
            ? Map<String, dynamic>.from(json['context'] as Map)
            : null,
      ),
      asbabAlNuzul: DualLayerText.fromJson(
        json['asbab_al_nuzul'] is Map
            ? Map<String, dynamic>.from(json['asbab_al_nuzul'] as Map)
            : json['asbabAlNuzul'] is Map
                ? Map<String, dynamic>.from(json['asbabAlNuzul'] as Map)
                : null,
      ),
      lessonsAr: knowledgeStringList(json['lessons_ar'] ?? json['lessonsAr']),
      benefitsAr:
          knowledgeStringList(json['benefits_ar'] ?? json['benefitsAr']),
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}

/// Word-level explanation. Missing entries must fall back to ayah context.
class WordExplanation {
  final String wordId;
  final String ayahId;
  final String surfaceAr;
  final bool available;
  final String meaningInContextAr;
  final String egyptianAr;
  final String linguisticNoteAr;
  final List<SourceReference> sources;
  final ContentStatus status;
  final String version;

  const WordExplanation({
    required this.wordId,
    required this.ayahId,
    required this.surfaceAr,
    required this.available,
    this.meaningInContextAr = '',
    this.egyptianAr = '',
    this.linguisticNoteAr = '',
    this.sources = const [],
    this.status = ContentStatus.draft,
    this.version = '0.0.0',
  });

  bool get isPublishedVerified =>
      available && status.isVisibleAsVerified;

  factory WordExplanation.unavailable({
    required String wordId,
    required String ayahId,
    String surfaceAr = '',
  }) {
    return WordExplanation(
      wordId: wordId,
      ayahId: ayahId,
      surfaceAr: surfaceAr,
      available: false,
    );
  }

  factory WordExplanation.fromJson(Map<String, dynamic> json) {
    return WordExplanation(
      wordId: json['word_id']?.toString() ?? json['wordId']?.toString() ?? '',
      ayahId: json['ayah_id']?.toString() ?? json['ayahId']?.toString() ?? '',
      surfaceAr:
          json['surface_ar']?.toString() ?? json['surfaceAr']?.toString() ?? '',
      available: json['available'] as bool? ?? true,
      meaningInContextAr: json['meaning_in_context_ar']?.toString() ??
          json['meaningInContextAr']?.toString() ??
          '',
      egyptianAr: json['egyptian_ar']?.toString() ??
          json['egyptianAr']?.toString() ??
          '',
      linguisticNoteAr: json['linguistic_note_ar']?.toString() ??
          json['linguisticNoteAr']?.toString() ??
          '',
      sources: knowledgeSources(json['sources']),
      status: knowledgeStatus(json['status']),
      version: json['version']?.toString() ?? '0.0.0',
    );
  }
}
