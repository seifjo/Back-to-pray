import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/continue_reading_provider.dart';
import '../../screens/prophets/prophet_detail_screen.dart';
import '../../screens/quran/quran_screen.dart';
import '../../screens/seerah/seerah_period_detail_screen.dart';
import '../../screens/surah_explanations/surah_explanation_detail_screen.dart';
import '../../data/quran_data.dart';

/// Cross-module continue-reading cards for More (and reusable elsewhere).
class ContinueReadingStrip extends StatefulWidget {
  const ContinueReadingStrip({super.key});

  @override
  State<ContinueReadingStrip> createState() => _ContinueReadingStripState();
}

class _ContinueReadingStripState extends State<ContinueReadingStrip> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContinueReadingProvider>().refresh();
    });
  }

  Future<void> _open(ContinueReadingEntry entry) async {
    final Widget page;
    switch (entry.domain) {
      case ContinueReadingDomain.tafsir:
        final surahId = int.tryParse(entry.routeArgs['surahId'] ?? '') ?? 1;
        final ayah = int.tryParse(entry.routeArgs['ayahNumber'] ?? '');
        final surah = QuranData.surahs.firstWhere(
          (s) => s.number == surahId,
          orElse: () => QuranData.surahs.first,
        );
        page = SurahDetailScreen(
          surah: surah,
          initialAyahNumber: ayah,
          highlightAyahNumber: ayah,
          openTafsirOnArrive: entry.domain == ContinueReadingDomain.tafsir,
        );
      case ContinueReadingDomain.surahExplanation:
        page = SurahExplanationDetailScreen(
          surahId: int.tryParse(entry.routeArgs['surahId'] ?? '') ?? 1,
          initialSectionId: entry.routeArgs['sectionId'],
        );
      case ContinueReadingDomain.prophet:
        page = ProphetDetailScreen(
          prophetId: entry.routeArgs['prophetId'] ?? '',
          initialChapterId: entry.routeArgs['chapterId'],
        );
      case ContinueReadingDomain.seerah:
        page = SeerahPeriodDetailScreen(
          periodId: entry.routeArgs['periodId'] ?? '',
          initialChapterId: entry.routeArgs['chapterId'],
        );
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) {
      await context.read<ContinueReadingProvider>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContinueReadingProvider>();
    final english = !context.isArabic;
    final scheme = Theme.of(context).colorScheme;
    if (provider.loading && provider.entries.isEmpty) {
      return const SizedBox.shrink();
    }
    if (provider.entries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('continueReadingTitle'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('continueReadingSubtitle'),
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: provider.entries.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final entry = provider.entries[index];
              return Semantics(
                button: true,
                label: '${entry.title(english)}. ${entry.subtitle(english)}',
                child: Material(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _open(entry),
                    child: Container(
                      width: 200,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.outline.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.subtitle(english),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.title(english),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
