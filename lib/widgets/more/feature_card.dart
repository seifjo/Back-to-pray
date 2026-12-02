import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/more_features_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_settings_provider.dart';

/// Premium image hub card with restrained press animation.
class FeatureCard extends StatefulWidget {
  final MoreFeature feature;
  final VoidCallback onTap;

  const FeatureCard({
    super.key,
    required this.feature,
    required this.onTap,
  });

  @override
  State<FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<FeatureCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final feature = widget.feature;
    final scale = _pressed ? 0.975 : 1.0;
    final title = context.tr(feature.nameKey);
    final description = context.tr(feature.descriptionKey);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: '$title. $description. ${feature.imageSemanticEn}',
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Material(
          color: scheme.surface,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: scheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.07),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (context.read<AppSettingsProvider>().hapticEnabled) {
                HapticFeedback.selectionClick();
              }
              widget.onTap();
            },
            onHighlightChanged: (value) => setState(() => _pressed = value),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 58,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _FeatureImage(feature: feature),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.02),
                                Colors.black.withValues(
                                  alpha: isDark ? 0.45 : 0.28,
                                ),
                              ],
                              stops: const [0.45, 1],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: feature.accent.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Icon(
                              feature.icon,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 42,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            height: 1.2,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: scheme.onSurface.withValues(alpha: 0.64),
                            ),
                          ),
                        ),
                        if (!feature.available) ...[
                          const SizedBox(height: 4),
                          Text(
                            context.tr('featureComingSoon'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentGold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureImage extends StatelessWidget {
  const _FeatureImage({required this.feature});

  final MoreFeature feature;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Premium tiles already include their own framed artwork — contain
    // preserves proportions without stretching into the card.
    final fallback = ColoredBox(
      color: feature.accent.withValues(alpha: 0.16),
      child: Center(
        child: Icon(
          feature.icon,
          size: 36,
          color: feature.accent,
        ),
      ),
    );
    return ColoredBox(
      color: const Color(0xFF0B1C2C),
      child: Image.asset(
        feature.imageAsset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => fallback,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) return child;
          // Static placeholder (no indeterminate spinner) keeps lists smooth
          // and prevents widget-test pumpAndSettle hangs.
          return ColoredBox(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
            child: Center(
              child: Icon(
                feature.icon,
                size: 28,
                color: feature.accent.withValues(alpha: 0.55),
              ),
            ),
          );
        },
      ),
    );
  }
}
