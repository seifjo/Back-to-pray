import 'package:flutter/material.dart';

/// Comfortable reading sizes for long knowledge prose.
///
/// Adhkar uses a large display size (default 26). Long educational chapters
/// need a calmer body size while still respecting the user's size preference.
class KnowledgeReadingMetrics {
  const KnowledgeReadingMetrics(this.adhkarFontSize);

  final double adhkarFontSize;

  /// Body Egyptian / teaching layer.
  double get body => (adhkarFontSize * 0.62).clamp(15.0, 20.0);

  /// Classical Arabic layer (slightly smaller than body when stacked).
  double get classical => (body * 0.96).clamp(14.5, 19.0);

  /// Chapter / section titles.
  double get title => (body * 1.12).clamp(16.5, 21.0);

  /// Secondary labels and captions.
  double get caption => (body * 0.78).clamp(12.0, 14.0);

  double get lineHeight => 1.72;
}

/// Renders RTL knowledge prose as short paragraph blocks.
class KnowledgeReadingText extends StatelessWidget {
  const KnowledgeReadingText({
    super.key,
    required this.text,
    required this.style,
    this.textDirection = TextDirection.rtl,
    this.paragraphGap = 10,
  });

  final String text;
  final TextStyle style;
  final TextDirection textDirection;
  final double paragraphGap;

  @override
  Widget build(BuildContext context) {
    final parts = text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return const SizedBox.shrink();
    if (parts.length == 1) {
      return Text(
        parts.first,
        textDirection: textDirection,
        style: style,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) SizedBox(height: paragraphGap),
          Text(
            parts[i],
            textDirection: textDirection,
            style: style,
          ),
        ],
      ],
    );
  }
}
