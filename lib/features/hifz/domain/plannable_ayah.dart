import 'package:back_to_prayer/features/hifz/domain/quran_reference.dart';

/// A single canonical ayah together with deterministic planning estimates.
///
/// The text is always the untouched Uthmani string from `QuranService`; the
/// estimates are derived values and never modify it.
class PlannableAyah {
  const PlannableAyah({
    required this.ref,
    required this.canonicalText,
    required this.newSeconds,
    required this.revisionSeconds,
  });

  final QuranRef ref;
  final String canonicalText;
  final int newSeconds;
  final int revisionSeconds;

  @override
  bool operator ==(Object other) =>
      other is PlannableAyah &&
      other.ref == ref &&
      other.canonicalText == canonicalText &&
      other.newSeconds == newSeconds &&
      other.revisionSeconds == revisionSeconds;

  @override
  int get hashCode =>
      Object.hash(ref, canonicalText, newSeconds, revisionSeconds);
}
