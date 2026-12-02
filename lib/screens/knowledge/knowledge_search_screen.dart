import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/knowledge/knowledge_search_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../data/quran_data.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/knowledge_search_provider.dart';
import '../../widgets/islamic_motif.dart';
import '../prophets/prophet_detail_screen.dart';
import '../quran/quran_screen.dart';
import '../seerah/seerah_period_detail_screen.dart';
import '../surah_explanations/surah_explanation_detail_screen.dart';

/// Offline knowledge search across surahs, prophets, seerah, and ayah ids.
class KnowledgeSearchScreen extends StatefulWidget {
  const KnowledgeSearchScreen({super.key});

  @override
  State<KnowledgeSearchScreen> createState() => _KnowledgeSearchScreenState();
}

class _KnowledgeSearchScreenState extends State<KnowledgeSearchScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(KnowledgeSearchHit hit) async {
    final Widget page;
    switch (hit.kind) {
      case KnowledgeSearchKind.surah:
      case KnowledgeSearchKind.surahSection:
        final surahId = int.tryParse(hit.routeArgs['surahId'] ?? hit.id) ?? 1;
        page = SurahExplanationDetailScreen(
          surahId: surahId,
          initialSectionId: hit.routeArgs['sectionId'],
        );
      case KnowledgeSearchKind.prophet:
      case KnowledgeSearchKind.prophetChapter:
        page = ProphetDetailScreen(
          prophetId: hit.routeArgs['prophetId'] ?? hit.id,
          initialChapterId: hit.routeArgs['chapterId'],
        );
      case KnowledgeSearchKind.seerahPeriod:
      case KnowledgeSearchKind.seerahChapter:
        page = SeerahPeriodDetailScreen(
          periodId: hit.routeArgs['periodId'] ?? hit.id,
          initialChapterId: hit.routeArgs['chapterId'],
        );
      case KnowledgeSearchKind.ayahTafsir:
        final surahId = int.tryParse(hit.routeArgs['surahId'] ?? '') ?? 1;
        final ayah = int.tryParse(hit.routeArgs['ayahNumber'] ?? '') ?? 1;
        final surah = QuranData.surahs.firstWhere(
          (s) => s.number == surahId,
          orElse: () => QuranData.surahs.first,
        );
        page = SurahDetailScreen(
          surah: surah,
          initialAyahNumber: ayah,
          highlightAyahNumber: ayah,
          openTafsirOnArrive: true,
        );
        if (!hit.published && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context
                    .tr('knowledgeSearchUnpublishedHint')
                    .replaceAll('{ref}', '$surahId:$ayah'),
              ),
            ),
          );
        }
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KnowledgeSearchProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: IslamicPatternPainter(
                color: scheme.onSurface.withValues(alpha: 0.03),
              ),
            ),
          ),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                title: Text(context.tr('knowledgeSearchTitle')),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('knowledgeSearchSubtitle'),
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label: context.tr('knowledgeSearchHint'),
                        textField: true,
                        child: TextField(
                          controller: _search,
                          onChanged: provider.setQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: context.tr('knowledgeSearchHint'),
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: provider.query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: context.tr('clearSearch'),
                                    onPressed: () {
                                      _search.clear();
                                      provider.setQuery('');
                                    },
                                    icon: const Icon(Icons.clear_rounded),
                                  ),
                            filled: true,
                            fillColor: scheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (provider.loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.query.trim().isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        context.tr('knowledgeSearchEmptyPrompt'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.62),
                        ),
                      ),
                    ),
                  ),
                )
              else if (provider.hits.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      context.tr('knowledgeSearchNoResults'),
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: provider.hits.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final hit = provider.hits[index];
                      return Semantics(
                        button: true,
                        label: '${hit.title(english)}. ${hit.subtitle(english)}',
                        child: Material(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _open(hit),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Icon(
                                    _iconFor(hit.kind),
                                    color: AppTheme.primaryGreen,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _kindLabel(context, hit.kind),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryGreen,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          hit.title(english),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          hit.subtitle(english),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurface
                                                .withValues(alpha: 0.62),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    hit.published
                                        ? context.tr('knowledgeSearchPublished')
                                        : context.tr('knowledgeSearchCatalog'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: hit.published
                                          ? AppTheme.primaryGreen
                                          : scheme.onSurface
                                              .withValues(alpha: 0.55),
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
            ],
          ),
        ],
      ),
    );
  }

  IconData _iconFor(KnowledgeSearchKind kind) {
    return switch (kind) {
      KnowledgeSearchKind.surah ||
      KnowledgeSearchKind.surahSection =>
        Icons.auto_stories_outlined,
      KnowledgeSearchKind.prophet ||
      KnowledgeSearchKind.prophetChapter =>
        Icons.auto_awesome_outlined,
      KnowledgeSearchKind.seerahPeriod ||
      KnowledgeSearchKind.seerahChapter =>
        Icons.timeline_rounded,
      KnowledgeSearchKind.ayahTafsir => Icons.menu_book_outlined,
    };
  }

  String _kindLabel(BuildContext context, KnowledgeSearchKind kind) {
    return switch (kind) {
      KnowledgeSearchKind.surah ||
      KnowledgeSearchKind.surahSection =>
        context.tr('featureSurahExplanations'),
      KnowledgeSearchKind.prophet ||
      KnowledgeSearchKind.prophetChapter =>
        context.tr('featureProphets'),
      KnowledgeSearchKind.seerahPeriod ||
      KnowledgeSearchKind.seerahChapter =>
        context.tr('featureSeerah'),
      KnowledgeSearchKind.ayahTafsir => context.tr('tafsirTitle'),
    };
  }
}
