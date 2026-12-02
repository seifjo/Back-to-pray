import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/more_feature_navigator.dart';
import '../../core/services/more_quick_access_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/more_features_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/knowledge/continue_reading_strip.dart';
import '../../widgets/more/category_card.dart';
import '../../widgets/more/feature_card.dart';
import '../../widgets/more/more_menu_button.dart';
import 'more_category_screen.dart';

/// Central hub: category dashboard + drawer + search + quick access.
class MoreFeaturesScreen extends StatefulWidget {
  const MoreFeaturesScreen({super.key});

  @override
  State<MoreFeaturesScreen> createState() => _MoreFeaturesScreenState();
}

class _MoreFeaturesScreenState extends State<MoreFeaturesScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MoreQuickAccessStore>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFeature(MoreFeature feature) async {
    await context.read<MoreQuickAccessStore>().recordOpen(feature.id);
    if (!mounted) return;
    await MoreFeatureNavigator.open(context, feature);
  }

  void _openCategory(MoreFeatureCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MoreCategoryScreen(category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = _search.text.trim();
    final searching = query.isNotEmpty;
    final featureHits = MoreFeaturesCatalog.search(query);
    final categoryHits = searching
        ? MoreFeaturesCatalog.searchCategories(query)
        : MoreFeaturesCatalog.categories;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900
        ? 3
        : width >= 600
            ? 3
            : 2;
    final categoryAspect = width >= 720 ? 1.05 : 0.95;
    final featureAspect = width >= 720 ? 0.78 : 0.72;
    final quick = context.watch<MoreQuickAccessStore>().quickAccessFeatures();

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
                floating: true,
                title: Text(context.tr('moreFeaturesTitle')),
                backgroundColor: scheme.surface.withValues(alpha: 0.92),
                leading: const MoreMenuButton(),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('moreFeaturesSubtitle'),
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const ContinueReadingStrip(),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: context.tr('moreFeaturesSearch'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: context.tr('clearSearch'),
                                  onPressed: () {
                                    _search.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: scheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: scheme.onSurface.withValues(alpha: 0.08),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: scheme.onSurface.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!searching) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text(
                      context.tr('moreQuickAccess'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 52,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: quick.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final feature = quick[index];
                        final pinned = context
                            .watch<MoreQuickAccessStore>()
                            .isPinned(feature.id);
                        return ActionChip(
                          avatar: Icon(feature.icon, size: 18, color: feature.accent),
                          label: Text(context.tr(feature.nameKey)),
                          onPressed: () => _openFeature(feature),
                          side: BorderSide(
                            color: pinned
                                ? AppTheme.accentGold.withValues(alpha: 0.45)
                                : scheme.onSurface.withValues(alpha: 0.1),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: Text(
                      context.tr('moreCategoriesTitle'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: categoryAspect,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final info = MoreFeaturesCatalog.categories[index];
                        final count = MoreFeaturesCatalog.featuresIn(
                          info.category,
                        ).length;
                        return CategoryCard(
                          info: info,
                          featureCount: count,
                          onTap: () => _openCategory(info.category),
                        );
                      },
                      childCount: MoreFeaturesCatalog.categories.length,
                    ),
                  ),
                ),
              ] else if (featureHits.isEmpty && categoryHits.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptySearch(
                    onClear: () {
                      _search.clear();
                      setState(() {});
                    },
                  ),
                )
              else ...[
                if (categoryHits.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Text(
                        context.tr('moreCategoriesTitle'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: categoryAspect,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final info = categoryHits[index];
                          final count = MoreFeaturesCatalog.featuresIn(
                            info.category,
                          ).length;
                          return CategoryCard(
                            info: info,
                            featureCount: count,
                            onTap: () => _openCategory(info.category),
                          );
                        },
                        childCount: categoryHits.length,
                      ),
                    ),
                  ),
                ],
                if (featureHits.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Text(
                        context.tr('moreSearchFeaturesTitle'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  ..._featureSearchSlivers(
                    featureHits,
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: featureAspect,
                  ),
                ],
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _featureSearchSlivers(
    List<MoreFeature> features, {
    required int crossAxisCount,
    required double childAspectRatio,
  }) {
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: childAspectRatio,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final feature = features[index];
              return FeatureCard(
                feature: feature,
                onTap: () => _openFeature(feature),
              );
            },
            childCount: features.length,
          ),
        ),
      ),
    ];
  }
}

class _EmptySearch extends StatelessWidget {
  final VoidCallback onClear;

  const _EmptySearch({required this.onClear});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 52,
            color: scheme.onSurface.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('moreFeaturesEmpty'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('moreFeaturesEmptyHelp'),
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.45,
              color: scheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.tonal(
            onPressed: onClear,
            style: FilledButton.styleFrom(
              foregroundColor: AppTheme.primaryGreen,
            ),
            child: Text(context.tr('clearSearch')),
          ),
        ],
      ),
    );
  }
}
