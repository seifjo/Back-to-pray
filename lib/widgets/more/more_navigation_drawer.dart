import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/more_feature_navigator.dart';
import '../../core/services/more_quick_access_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/more_features_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../screens/more/more_category_screen.dart';

/// Side drawer for More hub — categories (expandable) + settings.
///
/// When [asSheet] is true (modal fallback on pushed routes), the widget
/// is not wrapped in [Drawer] so it can sit inside a bottom sheet.
class MoreNavigationDrawer extends StatefulWidget {
  const MoreNavigationDrawer({super.key, this.asSheet = false});

  final bool asSheet;

  @override
  State<MoreNavigationDrawer> createState() => _MoreNavigationDrawerState();
}

class _MoreNavigationDrawerState extends State<MoreNavigationDrawer> {
  final Set<MoreFeatureCategory> _expanded = {
    MoreFeatureCategory.worship,
  };

  Future<void> _openFeature(MoreFeature feature) async {
    Navigator.of(context).pop(); // close drawer / sheet
    await context.read<MoreQuickAccessStore>().recordOpen(feature.id);
    if (!mounted) return;
    await MoreFeatureNavigator.open(context, feature);
  }

  void _openCategory(MoreFeatureCategory category) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MoreCategoryScreen(category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final quick = context.watch<MoreQuickAccessStore>().quickAccessFeatures();

    final content = SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Text(
              context.tr('moreDrawerTitle'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Text(
              context.tr('moreDrawerSubtitle'),
              style: TextStyle(
                height: 1.4,
                color: scheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ),
          if (quick.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
              child: Text(
                context.tr('moreQuickAccess'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryGreen.withValues(alpha: 0.95),
                ),
              ),
            ),
            for (final feature in quick.take(5))
              ListTile(
                leading: Icon(feature.icon, color: feature.accent),
                title: Text(context.tr(feature.nameKey)),
                onTap: () => _openFeature(feature),
              ),
            const Divider(height: 20),
          ],
          for (final info in MoreFeaturesCatalog.categories) ...[
            _CategoryTile(
              info: info,
              expanded: _expanded.contains(info.category),
              onToggle: () {
                setState(() {
                  if (_expanded.contains(info.category)) {
                    _expanded.remove(info.category);
                  } else {
                    _expanded.add(info.category);
                  }
                });
              },
              onOpenCategory: () => _openCategory(info.category),
              onOpenFeature: _openFeature,
            ),
          ],
          const Divider(height: 20),
          ListTile(
            leading: const Icon(Icons.settings_rounded),
            title: Text(context.tr('moreDrawerSettings')),
            onTap: () async {
              Navigator.of(context).pop();
              await MoreFeatureNavigator.openSettings(context);
            },
          ),
        ],
      ),
    );

    if (widget.asSheet) return content;
    return Drawer(child: content);
  }
}

class _CategoryTile extends StatelessWidget {
  final MoreCategoryInfo info;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onOpenCategory;
  final Future<void> Function(MoreFeature feature) onOpenFeature;

  const _CategoryTile({
    required this.info,
    required this.expanded,
    required this.onToggle,
    required this.onOpenCategory,
    required this.onOpenFeature,
  });

  @override
  Widget build(BuildContext context) {
    final features = MoreFeaturesCatalog.featuresIn(info.category);
    return Column(
      children: [
        ListTile(
          leading: Icon(info.icon, color: info.accent),
          title: Text(
            context.tr(info.titleKey),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            context
                .tr('moreCategoryFeatureCount')
                .replaceAll('{count}', '${features.length}'),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: context.tr('moreOpenCategory'),
                onPressed: onOpenCategory,
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ),
              IconButton(
                tooltip: expanded
                    ? context.tr('moreCollapseCategory')
                    : context.tr('moreExpandCategory'),
                onPressed: onToggle,
                icon: Icon(
                  expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                ),
              ),
            ],
          ),
          onTap: onToggle,
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, bottom: 6),
            child: Column(
              children: [
                for (final feature in features)
                  ListTile(
                    dense: true,
                    leading: Icon(feature.icon, size: 22, color: feature.accent),
                    title: Text(context.tr(feature.nameKey)),
                    onTap: () => onOpenFeature(feature),
                  ),
              ],
            ),
          ),
          crossFadeState:
              expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}
