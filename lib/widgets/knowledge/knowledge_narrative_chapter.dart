import 'package:flutter/material.dart';

import '../../core/services/knowledge/knowledge_share.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import 'knowledge_reading_text.dart';

/// Shared narrative chapter body for Prophets and Seerah.
///
/// Symbolic / text-only — never used to depict prophets.
class KnowledgeNarrativeChapterView extends StatelessWidget {
  final String title;
  final DualLayerText narrative;
  final DualLayerText sourceContext;
  final List<String> lessonsAr;
  final List<SourceReference> sources;
  final List<SourceReference> hadithRefs;
  final List<String> quranRefs;
  final String certaintyNotes;
  final DualLayerText historicalBackground;
  final List<String> personalities;
  final double fontSize;
  final bool english;
  final void Function(String ayahId)? onOpenQuranRef;

  const KnowledgeNarrativeChapterView({
    super.key,
    required this.title,
    required this.narrative,
    this.sourceContext = const DualLayerText(),
    this.lessonsAr = const [],
    this.sources = const [],
    this.hadithRefs = const [],
    this.quranRefs = const [],
    this.certaintyNotes = '',
    this.historicalBackground = const DualLayerText(),
    this.personalities = const [],
    required this.fontSize,
    required this.english,
    this.onOpenQuranRef,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = KnowledgeReadingMetrics(fontSize);
    final titleStyle = TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: metrics.title,
      height: 1.35,
    );
    final labelStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: metrics.caption + 1,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: titleStyle),
          if (certaintyNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              certaintyNotes,
              style: TextStyle(
                fontSize: metrics.caption,
                height: 1.45,
                color: scheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ],
          if (personalities.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(context.tr('seerahPersonalities'), style: labelStyle),
            const SizedBox(height: 4),
            Text(
              personalities.join(' · '),
              style: TextStyle(fontSize: metrics.body * 0.92, height: 1.45),
            ),
          ],
          if (historicalBackground.hasRequiredArabicLayers) ...[
            const SizedBox(height: 14),
            Text(context.tr('seerahHistoricalBackground'), style: labelStyle),
            const SizedBox(height: 6),
            KnowledgeReadingText(
              text: historicalBackground.egyptianAr.isNotEmpty
                  ? historicalBackground.egyptianAr
                  : historicalBackground.classicalAr,
              style: TextStyle(fontSize: metrics.body, height: metrics.lineHeight),
            ),
          ],
          if (narrative.hasRequiredArabicLayers) ...[
            const SizedBox(height: 14),
            Text(context.tr('tafsirEgyptian'), style: labelStyle),
            const SizedBox(height: 6),
            KnowledgeReadingText(
              text: narrative.egyptianAr,
              style: TextStyle(fontSize: metrics.body, height: metrics.lineHeight),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: scheme.onSurface.withValues(alpha: 0.08)),
            const SizedBox(height: 12),
            Text(context.tr('tafsirClassical'), style: labelStyle),
            const SizedBox(height: 6),
            KnowledgeReadingText(
              text: narrative.classicalAr,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: metrics.classical,
                height: metrics.lineHeight,
              ),
            ),
          ],
          if (sourceContext.hasRequiredArabicLayers) ...[
            const SizedBox(height: 14),
            Text(context.tr('prophetsSourceContext'), style: labelStyle),
            const SizedBox(height: 6),
            KnowledgeReadingText(
              text: sourceContext.egyptianAr.isNotEmpty
                  ? sourceContext.egyptianAr
                  : sourceContext.classicalAr,
              style: TextStyle(
                fontSize: metrics.body * 0.92,
                height: 1.6,
                color: scheme.onSurface.withValues(alpha: 0.82),
              ),
            ),
          ],
          if (quranRefs.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.tr('prophetsQuranRefs'), style: labelStyle),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ref in quranRefs)
                  ActionChip(
                    label: Text(ref),
                    onPressed: onOpenQuranRef == null
                        ? null
                        : () => onOpenQuranRef!(ref),
                    backgroundColor:
                        AppTheme.primaryGreen.withValues(alpha: 0.1),
                  ),
              ],
            ),
          ],
          if (hadithRefs.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.tr('prophetsHadithRefs'), style: labelStyle),
            for (final ref in hadithRefs)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _formatSource(ref, english),
                  style: TextStyle(fontSize: metrics.caption + 1, height: 1.45),
                ),
              ),
          ],
          if (lessonsAr.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.tr('tafsirLessons'), style: labelStyle),
            for (final lesson in lessonsAr)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '• $lesson',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: metrics.body * 0.95, height: 1.55),
                ),
              ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.tr('tafsirSources'), style: labelStyle),
            for (final source in sources)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _formatSource(source, english),
                  style: TextStyle(
                    fontSize: metrics.caption,
                    height: 1.4,
                    color: scheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
          if (narrative.hasRequiredArabicLayers) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () async {
                    final body = StringBuffer()
                      ..writeln(title)
                      ..writeln(narrative.egyptianAr)
                      ..writeln(narrative.classicalAr);
                    await KnowledgeShare.copy(
                      body.toString(),
                      sources: [...sources, ...hadithRefs],
                      english: english,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(context.tr('tafsirCopied'))),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(context.tr('tafsirCopy')),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final body = StringBuffer()
                      ..writeln(title)
                      ..writeln(narrative.egyptianAr);
                    await KnowledgeShare.share(
                      body.toString(),
                      sources: [...sources, ...hadithRefs],
                      english: english,
                    );
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(context.tr('tafsirShare')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _formatSource(SourceReference source, bool english) =>
      formatSourceForDisplay(source, english);

  /// Clear, non-duplicated citation labels for the Sources list.
  static String formatSourceForDisplay(SourceReference source, bool english) {
    final title = _friendlySourceTitle(source, english);
    final extras = <String>[
      if (source.hadithCollection != null &&
          source.hadithCollection!.trim().isNotEmpty)
        source.hadithCollection!.trim(),
      if (source.hadithNumber != null && source.hadithNumber!.trim().isNotEmpty)
        english
            ? 'Hadith #${source.hadithNumber!.trim()}'
            : 'حديث رقم ${source.hadithNumber!.trim()}',
      if (source.hadithGrade != null && source.hadithGrade!.trim().isNotEmpty)
        english
            ? 'Grade: ${source.hadithGrade!.trim()}'
            : 'الدرجة: ${source.hadithGrade!.trim()}',
    ];
    if (extras.isEmpty) return title;
    return '$title · ${extras.join(' · ')}';
  }

  static String _friendlySourceTitle(SourceReference source, bool english) {
    switch (source.sourceId) {
      case 'quran_uthmani_ref':
        return english
            ? 'Uthmani Mushaf — app Quran text'
            : 'المصحف العثماني — نص القرآن في التطبيق';
      case 'ibn_kathir_ar_pd':
        return english
            ? 'Tafsir Ibn Kathir — Tafsir al-Quran al-Azim'
            : 'تفسير ابن كثير — تفسير القرآن العظيم';
      case 'mukhtasar_ar_cc_by':
        return english
            ? 'Al-Mukhtasar fi al-Tafsir — Tafsir Center'
            : 'المختصر في التفسير — مركز تفسير للدراسات القرآنية';
      default:
        break;
    }

    final name = source.name(english).trim();
    final author = source.author(english).trim();
    final work = source.work(english).trim();

    if (work.isNotEmpty && author.isNotEmpty && work != name) {
      return '$work — $author';
    }
    if (name.isNotEmpty && author.isNotEmpty && !name.contains(author)) {
      return '$name — $author';
    }
    if (work.isNotEmpty) return work;
    if (name.isNotEmpty) return name;
    if (author.isNotEmpty) return author;
    return source.sourceId;
  }
}
