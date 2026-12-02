import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/seerah_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/seerah_provider.dart';
import '../../widgets/islamic_motif.dart';
import 'seerah_period_detail_screen.dart';

/// More → Seerah hub (chronological periods; published packs gated).
class SeerahLibraryScreen extends StatefulWidget {
  const SeerahLibraryScreen({super.key});

  @override
  State<SeerahLibraryScreen> createState() => _SeerahLibraryScreenState();
}

class _SeerahLibraryScreenState extends State<SeerahLibraryScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SeerahProvider>().ensureReady();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(SeerahPeriodCatalogEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SeerahPeriodDetailScreen(periodId: entry.periodId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SeerahProvider>();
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
                title: Text(context.tr('seerahTitle')),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('seerahSubtitle'),
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('seerahStructureNote'),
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
                          hintText: context.tr('seerahSearchHint'),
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
                            .tr('seerahPublishedCount')
                            .replaceAll(
                              '{count}',
                              '${provider.publishedPeriodIds.length}',
                            )
                            .replaceAll(
                              '{total}',
                              '${SeerahCatalog.expectedPeriodCount}',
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
                      final published = provider.publishedPeriodIds
                          .contains(entry.periodId);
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
                                    '${entry.order}',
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
                                        entry.title(english),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                        textDirection: english
                                            ? TextDirection.ltr
                                            : TextDirection.rtl,
                                      ),
                                      if (entry.subtitle(english).isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          entry.subtitle(english),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurface
                                                .withValues(alpha: 0.62),
                                          ),
                                          textDirection: english
                                              ? TextDirection.ltr
                                              : TextDirection.rtl,
                                        ),
                                      ],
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
                                        ? context.tr('seerahAvailable')
                                        : context.tr('seerahPending'),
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
