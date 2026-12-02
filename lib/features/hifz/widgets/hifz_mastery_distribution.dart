import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/hifz_enums.dart';

class HifzMasteryDistribution extends StatelessWidget {
  const HifzMasteryDistribution({
    super.key,
    required this.distribution,
    required this.labels,
    required this.summary,
  });

  final Map<HifzMasteryLevel, int> distribution;
  final Map<HifzMasteryLevel, String> labels;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const levels = HifzMasteryLevel.values;
    final total = levels.fold<int>(
      0,
      (sum, level) => sum + (distribution[level] ?? 0),
    );
    return Semantics(
      container: true,
      image: true,
      label: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: 18,
              child: CustomPaint(
                painter: _MasteryBarPainter(
                  distribution: distribution,
                  levels: levels,
                  total: total,
                  colors: _levelColors(colors),
                  trackColor: colors.outlineVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final level in levels)
                _Legend(
                  color: _levelColors(colors)[level]!,
                  shape: level == HifzMasteryLevel.needsRevision
                      ? Icons.diamond_outlined
                      : level == HifzMasteryLevel.mastered
                      ? Icons.star_rounded
                      : Icons.circle,
                  label: '${labels[level]}: ${distribution[level] ?? 0}',
                ),
            ],
          ),
        ],
      ),
    );
  }

  static Map<HifzMasteryLevel, Color> _levelColors(ColorScheme colors) => {
    HifzMasteryLevel.notAssessed: colors.outlineVariant,
    HifzMasteryLevel.practiced: colors.tertiary,
    HifzMasteryLevel.memorized: colors.primary,
    HifzMasteryLevel.mastered: colors.secondary,
    HifzMasteryLevel.needsRevision: colors.error,
  };
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.shape,
    required this.label,
  });

  final Color color;
  final IconData shape;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(shape, size: 14, color: color),
      const SizedBox(width: 5),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.labelSmall),
      ),
    ],
  );
}

class _MasteryBarPainter extends CustomPainter {
  const _MasteryBarPainter({
    required this.distribution,
    required this.levels,
    required this.total,
    required this.colors,
    required this.trackColor,
  });

  final Map<HifzMasteryLevel, int> distribution;
  final List<HifzMasteryLevel> levels;
  final int total;
  final Map<HifzMasteryLevel, Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = trackColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(9)),
      background,
    );
    if (total <= 0) return;
    var cursor = 0.0;
    for (final level in levels) {
      final count = distribution[level] ?? 0;
      if (count <= 0) continue;
      final width = size.width * count / total;
      final right = cursor + width;
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(9)),
      );
      canvas.drawRect(
        Rect.fromLTWH(cursor, 0, math.max(width, 1), size.height),
        Paint()..color = colors[level]!,
      );
      if (cursor > 0) {
        canvas.drawRect(
          Rect.fromLTWH(cursor, 0, 2, size.height),
          Paint()..color = Colors.white,
        );
      }
      canvas.restore();
      cursor = right;
    }
  }

  @override
  bool shouldRepaint(_MasteryBarPainter oldDelegate) =>
      oldDelegate.total != total ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.distribution != distribution ||
      oldDelegate.colors != colors;
}
