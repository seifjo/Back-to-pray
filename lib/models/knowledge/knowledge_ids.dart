/// Stable identifier helpers for knowledge packs.
///
/// Display names are never used as unique keys.
class KnowledgeIds {
  KnowledgeIds._();

  static String ayahId(int surahId, int ayahNumber) => '$surahId:$ayahNumber';

  static String wordId(int surahId, int ayahNumber, int wordIndex) =>
      '$surahId:$ayahNumber:$wordIndex';

  static String sectionId(int surahId, int order) =>
      '$surahId:sec:${order.toString().padLeft(2, '0')}';

  static String prophetChapterId(String prophetId, int order) =>
      '$prophetId:ch:${order.toString().padLeft(2, '0')}';

  static String seerahChapterId(String periodId, int order) =>
      '$periodId:ch:${order.toString().padLeft(2, '0')}';

  /// Parses `surah:ayah`. Returns null if invalid.
  static ({int surahId, int ayahNumber})? parseAyahId(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    return (surahId: surah, ayahNumber: ayah);
  }

  /// Parses `surah:ayah:wordIndex`.
  static ({int surahId, int ayahNumber, int wordIndex})? parseWordId(
    String raw,
  ) {
    final parts = raw.trim().split(':');
    if (parts.length != 3) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    final word = int.tryParse(parts[2]);
    if (surah == null || ayah == null || word == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1 || word < 0) return null;
    return (surahId: surah, ayahNumber: ayah, wordIndex: word);
  }
}
