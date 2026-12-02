import 'package:flutter/material.dart';

import '../domain/hifz_statistics_calculator.dart';

class HifzActivityChart extends StatelessWidget {
  const HifzActivityChart({
    super.key,
    required this.days,
    required this.tasksLabel,
    required this.practiceLabel,
    required this.summary,
  });

  final List<HifzActivityDay> days;
  final String tasksLabel;
  final String practiceLabel;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      image: true,
      label: summary,
      child: RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ChartBlock(
              label: tasksLabel,
              color: colors.primary,
              days: days,
              value: (day) => day.completedTasks.toDouble(),
            ),
            const SizedBox(height: 12),
            _ChartBlock(
              label: practiceLabel,
              color: colors.secondary,
              days: days,
              value: (day) => day.practiceSeconds / 60,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartBlock extends StatelessWidget {
  const _ChartBlock({
    required this.label,
    required this.color,
    required this.days,
    required this.value,
  });

  final String label;
  final Color color;
  final List<HifzActivityDay> days;
  final double Function(HifzActivityDay) value;

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 10, height: 10, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 86,
          child: LayoutBuilder(
            builder: (context, constraints) => ExcludeSemantics(
              child: CustomPaint(
                painter: _ActivityPainter(
                  days: days,
                  value: value,
                  color: color,
                  track: Theme.of(context).colorScheme.outlineVariant,
                  width: constraints.maxWidth,
                ),
              ),
            ),
          ),
        ),
        if (days.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text(
                dates.formatShortDate(days.first.date),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              if (days.length > 2)
                Text(
                  dates.formatShortDate(days[days.length ~/ 2].date),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              Text(
                dates.formatShortDate(days.last.date),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
      ],
    );
  }
}

class _ActivityPainter extends CustomPainter {
  _ActivityPainter({
    required this.days,
    required this.value,
    required this.color,
    required this.track,
    required this.width,
  });

  final List<HifzActivityDay> days;
  final double Function(HifzActivityDay) value;
  final Color color;
  final Color track;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || width <= 0) return;
    final maximum = days
        .map(value)
        .fold<double>(0, (max, item) => item > max ? item : max);
    final slot = width / days.length;
    final barWidth = (slot * 0.62).clamp(1.0, 9.0);
    for (var index = 0; index < days.length; index++) {
      final x = slot * index + (slot - barWidth) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 0, barWidth, size.height),
          const Radius.circular(3),
        ),
        Paint()..color = track,
      );
      final amount = value(days[index]);
      if (amount <= 0 || maximum <= 0) continue;
      final height = size.height * (amount / maximum).clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - height, barWidth, height),
          const Radius.circular(3),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ActivityPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.color != color ||
      oldDelegate.track != track ||
      oldDelegate.width != width;
}
