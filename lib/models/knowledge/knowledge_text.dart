import 'content_status.dart';
import 'source_reference.dart';

/// Dual-layer Arabic explanation (classical + Egyptian) with optional English.
class DualLayerText {
  final String classicalAr;
  final String egyptianAr;
  final String en;

  const DualLayerText({
    this.classicalAr = '',
    this.egyptianAr = '',
    this.en = '',
  });

  bool get hasClassical => classicalAr.trim().isNotEmpty;
  bool get hasEgyptian => egyptianAr.trim().isNotEmpty;
  bool get hasEnglish => en.trim().isNotEmpty;

  /// Both Arabic layers required for published religious content.
  bool get hasRequiredArabicLayers => hasClassical && hasEgyptian;

  factory DualLayerText.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DualLayerText();
    return DualLayerText(
      classicalAr: json['classical_ar']?.toString() ??
          json['classicalAr']?.toString() ??
          '',
      egyptianAr: json['egyptian_ar']?.toString() ??
          json['egyptianAr']?.toString() ??
          '',
      en: json['en']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'classical_ar': classicalAr,
        'egyptian_ar': egyptianAr,
        if (en.isNotEmpty) 'en': en,
      };
}

class KnowledgeVocabularyEntry {
  final String term;
  final String classicalAr;
  final String egyptianAr;

  const KnowledgeVocabularyEntry({
    required this.term,
    this.classicalAr = '',
    this.egyptianAr = '',
  });

  factory KnowledgeVocabularyEntry.fromJson(Map<String, dynamic> json) {
    return KnowledgeVocabularyEntry(
      term: json['term']?.toString() ?? '',
      classicalAr: json['classical_ar']?.toString() ??
          json['classicalAr']?.toString() ??
          json['definition']?.toString() ??
          '',
      egyptianAr: json['egyptian_ar']?.toString() ??
          json['egyptianAr']?.toString() ??
          '',
    );
  }
}

List<String> knowledgeStringList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) => item.toString())
      .where((s) => s.trim().isNotEmpty)
      .toList();
}

List<SourceReference> knowledgeSources(dynamic value) {
  if (value is! List) return const [];
  final out = <SourceReference>[];
  for (final item in value) {
    if (item is Map) {
      out.add(SourceReference.fromJson(Map<String, dynamic>.from(item)));
    }
  }
  return out;
}

List<KnowledgeVocabularyEntry> knowledgeVocabulary(dynamic value) {
  if (value is! List) return const [];
  final out = <KnowledgeVocabularyEntry>[];
  for (final item in value) {
    if (item is Map) {
      out.add(
        KnowledgeVocabularyEntry.fromJson(Map<String, dynamic>.from(item)),
      );
    }
  }
  return out;
}

ContentStatus knowledgeStatus(dynamic value) =>
    ContentStatusX.parse(value?.toString());
