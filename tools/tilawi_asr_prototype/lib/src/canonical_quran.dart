class CanonicalQuran {
  CanonicalQuran(Map<String, dynamic> root) : _root = root;

  final Map<String, dynamic> _root;

  String text(int surah, int ayah) {
    if (surah < 1 || surah > 114 || ayah < 1) {
      throw ArgumentError('Invalid Quran reference $surah:$ayah');
    }
    final verses = _root['$surah'];
    if (verses is! List || ayah > verses.length) {
      throw ArgumentError('Unknown Quran reference $surah:$ayah');
    }
    return verses[ayah - 1] as String;
  }
}
