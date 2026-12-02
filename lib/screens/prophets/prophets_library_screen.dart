import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/prophets_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/prophet_stories_provider.dart';
import '../../widgets/islamic_motif.dart';
import 'prophet_detail_screen.dart';

/// More → Prophets encyclopedia hub (25 names; published packs gated).
class ProphetsLibraryScreen extends StatefulWidget {
  const ProphetsLibraryScreen({super.key});

  @override
  State<ProphetsLibraryScreen> createState() => _ProphetsLibraryScreenState();
}

class _ProphetsLibraryScreenState extends State<ProphetsLibraryScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProphetStoriesProvider>().ensureReady();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(ProphetCatalogEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProphetDetailScreen(prophetId: entry.prophetId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProphetStoriesProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final entries = provider.filteredCatalog();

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
                title: Text(context.tr('prophetsTitle')),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('prophetsSubtitle'),
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('prophetsChronologyNote'),
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: scheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        onChanged: (value) {
                          provider.setQuery(value);
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: context.tr('prophetsSearchHint'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: scheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context
                            .tr('prophetsPublishedCount')
                            .replaceAll(
                              '{count}',
                              '${provider.publishedProphetIds.length}',
                            )
                            .replaceAll(
                              '{total}',
                              '${ProphetsCatalog.expectedCount}',
                            ),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.55),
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
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final published = provider.publishedProphetIds
                          .contains(entry.prophetId);
                      return Material(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _open(entry),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGreen
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${entry.orderIndex}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.name(english),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                        textDirection: english
                                            ? TextDirection.ltr
                                            : TextDirection.rtl,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        english
                                            ? '${entry.nameAr} · ${entry.honorific(english)}'
                                            : '${entry.nameEn} · ${entry.honorific(english)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurface
                                              .withValues(alpha: 0.62),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: published
                                        ? AppTheme.primaryGreen
                                            .withValues(alpha: 0.12)
                                        : scheme.onSurface
                                            .withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    published
                                        ? context.tr('prophetsAvailable')
                                        : context.tr('prophetsPending'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: published
                                          ? AppTheme.primaryGreen
                                          : scheme.onSurface
                                              .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ),
                              ],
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
}
