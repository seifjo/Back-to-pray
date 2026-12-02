import '../../../data/quran_metadata.dart';
import '../../../models/knowledge/knowledge.dart';

/// Validation result for knowledge pack records.
class ContentValidationResult {
  final bool ok;
  final List<String> errors;

  const ContentValidationResult({
    required this.ok,
    this.errors = const [],
  });

  factory ContentValidationResult.pass() =>
      const ContentValidationResult(ok: true);

  factory ContentValidationResult.fail(List<String> errors) =>
      ContentValidationResult(ok: false, errors: errors);
}

/// Validates knowledge records against Quran integrity and publish rules.
class KnowledgeContentValidator {
  /// Expected ayah count for [surahId] (1–114), or null if out of range.
  int? expectedAyahCount(int surahId) {
    if (surahId < 1 || surahId > 114) return null;
    return QuranMetadata.ayahsPerSurah[surahId - 1];
  }

  bool ayahExists(int surahId, int ayahNumber) {
    final count = expectedAyahCount(surahId);
    if (count == null) return false;
    return ayahNumber >= 1 && ayahNumber <= count;
  }

  ContentValidationResult validateAyahId(String ayahId) {
    final parsed = KnowledgeIds.parseAyahId(ayahId);
    if (parsed == null) {
      return ContentValidationResult.fail(['Invalid ayah_id: $ayahId']);
    }
    if (!ayahExists(parsed.surahId, parsed.ayahNumber)) {
      return ContentValidationResult.fail([
        'ayah_id out of range for Uthmani counts: $ayahId',
      ]);
    }
    return ContentValidationResult.pass();
  }

  ContentValidationResult validateWordId(String wordId, {int? tokenCount}) {
    final parsed = KnowledgeIds.parseWordId(wordId);
    if (parsed == null) {
      return ContentValidationResult.fail(['Invalid word_id: $wordId']);
    }
    if (!ayahExists(parsed.surahId, parsed.ayahNumber)) {
      return ContentValidationResult.fail([
        'word_id ayah out of range: $wordId',
      ]);
    }
    if (tokenCount != null &&
        (parsed.wordIndex < 0 || parsed.wordIndex >= tokenCount)) {
      return ContentValidationResult.fail([
        'word_index out of range for tokenCount=$tokenCount: $wordId',
      ]);
    }
    return ContentValidationResult.pass();
  }

  /// Published records must include both Arabic layers and ≥1 source.
  ContentValidationResult validatePublishRequirements({
    required ContentStatus status,
    required DualLayerText body,
    required List<SourceReference> sources,
  }) {
    if (status != ContentStatus.published) {
      return ContentValidationResult.pass();
    }
    final errors = <String>[];
    if (!body.hasRequiredArabicLayers) {
      errors.add(
        'published content requires non-empty classical_ar and egyptian_ar',
      );
    }
    if (sources.isEmpty) {
      errors.add('published content requires at least one source reference');
    }
    if (errors.isEmpty) return ContentValidationResult.pass();
    return ContentValidationResult.fail(errors);
  }

  ContentValidationResult validateAyahTafsir(AyahTafsir record) {
    final errors = <String>[];
    final idCheck = validateAyahId(record.ayahId);
    if (!idCheck.ok) errors.addAll(idCheck.errors);
    if (record.surahId != 0 &&
        record.ayahNumber != 0 &&
        !ayahExists(record.surahId, record.ayahNumber)) {
      errors.add(
        'surah/ayah out of range: ${record.surahId}:${record.ayahNumber}',
      );
    }
    final publish = validatePublishRequirements(
      status: record.status,
      body: record.body,
      sources: record.sources,
    );
    if (!publish.ok) errors.addAll(publish.errors);
    return errors.isEmpty
        ? ContentValidationResult.pass()
        : ContentValidationResult.fail(errors);
  }

  ContentValidationResult validateSurahOverview(SurahOverview record) {
    final errors = <String>[];
    final expected = expectedAyahCount(record.surahId);
    if (expected == null) {
      errors.add('invalid surah_id: ${record.surahId}');
    } else if (record.ayahCount != 0 && record.ayahCount != expected) {
      errors.add(
        'ayah_count ${record.ayahCount} != Uthmani $expected for surah ${record.surahId}',
      );
    }
    final publish = validatePublishRequirements(
      status: record.status,
      body: record.mainTheme.hasRequiredArabicLayers
          ? record.mainTheme
          : record.nameExplanation,
      sources: record.sources,
    );
    if (!publish.ok) errors.addAll(publish.errors);
    return errors.isEmpty
        ? ContentValidationResult.pass()
        : ContentValidationResult.fail(errors);
  }

  ContentValidationResult validateSurahSection(SurahSection record) {
    final errors = <String>[];
    final expected = expectedAyahCount(record.surahId);
    if (expected == null) {
      errors.add('invalid surah_id: ${record.surahId}');
    } else {
      if (record.ayahFrom < 1 ||
          record.ayahTo < record.ayahFrom ||
          record.ayahTo > expected) {
        errors.add(
          'invalid ayah range ${record.ayahFrom}-${record.ayahTo} for surah ${record.surahId}',
        );
      }
    }
    final publish = validatePublishRequirements(
      status: record.status,
      body: record.body,
      sources: record.sources,
    );
    if (!publish.ok) errors.addAll(publish.errors);
    return errors.isEmpty
        ? ContentValidationResult.pass()
        : ContentValidationResult.fail(errors);
  }

  /// Tokenize Uthmani ayah text for word_id bounds (whitespace split).
  /// Does not alter Unicode; used only for index validation.
  static List<String> tokenizeAyah(String uthmaniText) {
    return uthmaniText
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }
}
