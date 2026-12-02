import 'package:flutter/material.dart';

import '../../core/services/knowledge/content_validator.dart';
import '../../data/quran_data.dart';
import '../../models/knowledge/knowledge_ids.dart';
import '../../screens/quran/quran_screen.dart';

/// Result of validating a Quran reference before navigation.
class QuranRefValidation {
  const QuranRefValidation._({
    required this.ok,
    this.surahId,
    this.ayahNumber,
    this.ayahTo,
    this.error,
  });

  final bool ok;
  final int? surahId;
  final int? ayahNumber;
  final int? ayahTo;
  final String? error;

  factory QuranRefValidation.valid({
    required int surahId,
    required int ayahNumber,
    int? ayahTo,
  }) =>
      QuranRefValidation._(
        ok: true,
        surahId: surahId,
        ayahNumber: ayahNumber,
        ayahTo: ayahTo,
      );

  factory QuranRefValidation.invalid(String error) =>
      QuranRefValidation._(ok: false, error: error);
}

/// Reusable Quran deep-link helpers used by knowledge screens and search.
class QuranNavigation {
  QuranNavigation._();

  static final KnowledgeContentValidator _validator =
      KnowledgeContentValidator();

  /// Parses `2:255`, `2:255-257`, or bare `2` (surah only → ayah 1).
  static QuranRefValidation validateRef(String raw) {
    final ref = raw.trim();
    if (ref.isEmpty) {
      return QuranRefValidation.invalid('Empty Quran reference');
    }

    // Range: surah:from-to
    final range = RegExp(r'^(\d{1,3}):(\d{1,3})\s*[-–—]\s*(\d{1,3})$')
        .firstMatch(ref);
    if (range != null) {
      final surah = int.parse(range.group(1)!);
      final from = int.parse(range.group(2)!);
      final to = int.parse(range.group(3)!);
      if (!_validator.ayahExists(surah, from) ||
          !_validator.ayahExists(surah, to) ||
          to < from) {
        return QuranRefValidation.invalid('Invalid ayah range: $ref');
      }
      return QuranRefValidation.valid(
        surahId: surah,
        ayahNumber: from,
        ayahTo: to,
      );
    }

    // Single ayah: surah:ayah
    final single = KnowledgeIds.parseAyahId(ref);
    if (single != null) {
      final check = _validator.validateAyahId(ref);
      if (!check.ok) {
        return QuranRefValidation.invalid(check.errors.join('; '));
      }
      return QuranRefValidation.valid(
        surahId: single.surahId,
        ayahNumber: single.ayahNumber,
      );
    }

    // Surah only
    final surahOnly = int.tryParse(ref);
    if (surahOnly != null &&
        surahOnly >= 1 &&
        surahOnly <= 114 &&
        _validator.ayahExists(surahOnly, 1)) {
      return QuranRefValidation.valid(surahId: surahOnly, ayahNumber: 1);
    }

    return QuranRefValidation.invalid('Unrecognized Quran reference: $ref');
  }

  /// Opens the Quran reader at [ref]. Shows a snackbar if invalid.
  ///
  /// Returns `true` when navigation succeeded.
  static Future<bool> openRef(
    BuildContext context,
    String ref, {
    bool openTafsir = false,
    bool highlight = true,
  }) async {
    final result = validateRef(ref);
    if (!result.ok) {
      debugPrint('QuranNavigation invalid ref: ${result.error}');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.error ?? 'Reference unavailable',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
      return false;
    }

    final surah = QuranData.surahs.firstWhere(
      (s) => s.number == result.surahId,
      orElse: () => QuranData.surahs.first,
    );

    if (!context.mounted) return false;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahDetailScreen(
          surah: surah,
          initialAyahNumber: result.ayahNumber,
          highlightAyahNumber: highlight ? result.ayahNumber : null,
          highlightAyahTo: result.ayahTo,
          openTafsirOnArrive: openTafsir,
        ),
      ),
    );
    return true;
  }

  /// Opens a validated surah + ayah without string parsing.
  static Future<void> openAyah(
    BuildContext context, {
    required int surahNumber,
    required int ayahNumber,
    int? ayahTo,
    bool openTafsir = false,
    bool highlight = true,
  }) {
    return openRef(
      context,
      ayahTo == null
          ? KnowledgeIds.ayahId(surahNumber, ayahNumber)
          : '$surahNumber:$ayahNumber-$ayahTo',
      openTafsir: openTafsir,
      highlight: highlight,
    );
  }
}
