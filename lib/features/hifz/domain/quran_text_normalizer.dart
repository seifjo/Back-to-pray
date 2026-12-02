/// Conservative, display-safe normalization for Quran word comparison.
///
/// The canonical Quran string is never changed. Callers apply this function
/// only to a separate comparison copy and retain the original for presentation.
final RegExp _bidiAndFormatControls = RegExp(
  r'[\u061C\u200B-\u200F\u202A-\u202E\u2066-\u2069]',
);

final RegExp _recognitionPunctuation = RegExp(
  r"""[.,!?;:،؛؟…\-—–_()\[\]{}"'«»﴿﴾]""",
);

final RegExp _arabicDiacriticsAndQuranMarks = RegExp(
  r'[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED]',
);

final RegExp _whitespace = RegExp(r'\s+');

/// Removes comparison-only marks and standardizes documented hamza variants.
///
/// Standalone hamza (`ء`) and ta-marbuta (`ة`) are intentionally preserved.
String normalizeQuranForComparison(String input) {
  final withoutPunctuation = input
      .replaceAll(_bidiAndFormatControls, ' ')
      .replaceAll(_recognitionPunctuation, ' ')
      .replaceAll(_arabicDiacriticsAndQuranMarks, '');

  return withoutPunctuation
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(_whitespace, ' ')
      .trim();
}

/// Splits an already normalized comparison string on collapsed whitespace.
List<String> tokenizeNormalizedQuran(String normalized) {
  final trimmed = normalized.trim();
  if (trimmed.isEmpty) return const [];
  return trimmed.split(_whitespace);
}
