import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/more_feature_navigator.dart';
import '../../core/services/more_quick_access_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/more_features_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/more/feature_card.dart';
import '../../widgets/more/more_menu_button.dart';

/// Lists features for one More hub category.
class MoreCategoryScreen extends StatefulWidget {
  final MoreFeatureCategory category;

  const MoreCategoryScreen({super.key, required this.category});

  @override
  State<MoreCategoryScreen> createState() => _MoreCategoryScreenState();
}

class _MoreCategoryScreenState extends State<MoreCategoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MoreQuickAccessStore>().ensureLoaded();
    });
  }

  Future<void> _open(MoreFeature feature) async {
    await context.read<MoreQuickAccessStore>().recordOpen(feature.id);
    if (!mounted) return;
    await MoreFeatureNavigator.open(context, feature);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final info = MoreFeaturesCatalog.infoFor(widget.category);
    final features = MoreFeaturesCatalog.featuresIn(widget.category);
    final pins = context.watch<MoreQuickAccessStore>();
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900
        ? 3
        : width >= 600
            ? 3
            : 2;
    final childAspectRatio = width >= 720 ? 0.78 : 0.72;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(info.titleKey)),
        actions: const [
          MoreMenuButton(),
        ],
      ),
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: info.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(info.icon, color: info.accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.tr(info.descriptionKey),
                              style: TextStyle(
                                height: 1.45,
                                color: scheme.onSurface.withValues(alpha: 0.68),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context
                            .tr('moreCategoryFeatureCount')
                            .replaceAll('{count}', '${features.length}'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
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
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: FeatureCard(
                              feature: feature,
                              onTap: () => _open(feature),
                            ),
                          ),
                          PositionedDirectional(
                            top: 6,
                            end: 6,
                            child: Material(
                              color: scheme.surface.withValues(alpha: 0.88),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: pins.isPinned(feature.id)
                                    ? context.tr('moreUnpinFeature')
                                    : context.tr('morePinFeature'),
                                visualDensity: VisualDensity.compact,
                                iconSize: 20,
                                onPressed: () =>
                                    pins.togglePin(feature.id),
                                icon: Icon(
                                  pins.isPinned(feature.id)
                                      ? Icons.push_pin_rounded
                                      : Icons.push_pin_outlined,
                                  color: pins.isPinned(feature.id)
                                      ? AppTheme.accentGold
                                      : scheme.onSurface.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                    childCount: features.length,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
