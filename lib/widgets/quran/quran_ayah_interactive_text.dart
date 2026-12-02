import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/knowledge/content_validator.dart';

typedef QuranWordTap = void Function(int wordIndex, String surface);
typedef QuranAyahTap = void Function();

/// Renders Uthmani ayah text with per-word taps without altering Unicode.
class QuranAyahInteractiveText extends StatefulWidget {
  final String text;
  final double fontSize;
  final Color color;
  final QuranWordTap? onWordTap;
  final QuranAyahTap? onAyahLongPress;

  const QuranAyahInteractiveText({
    super.key,
    required this.text,
    required this.fontSize,
    required this.color,
    this.onWordTap,
    this.onAyahLongPress,
  });

  @override
  State<QuranAyahInteractiveText> createState() =>
      _QuranAyahInteractiveTextState();
}

class _QuranAyahInteractiveTextState extends State<QuranAyahInteractiveText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant QuranAyahInteractiveText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      for (final recognizer in _recognizers) {
        recognizer.dispose();
      }
      _recognizers.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = KnowledgeContentValidator.tokenizeAyah(widget.text);
    if (tokens.isEmpty) {
      return Text(
        widget.text,
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
        style: GoogleFonts.amiri(
          fontSize: widget.fontSize,
          height: 1.9,
          color: widget.color,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    if (_recognizers.length != tokens.length) {
      for (final recognizer in _recognizers) {
        recognizer.dispose();
      }
      _recognizers
        ..clear()
        ..addAll(
          List.generate(tokens.length, (index) {
            return TapGestureRecognizer()
              ..onTap = () => widget.onWordTap?.call(index, tokens[index]);
          }),
        );
    }

    final style = GoogleFonts.amiri(
      fontSize: widget.fontSize,
      height: 1.9,
      color: widget.color,
      fontWeight: FontWeight.w500,
    );

    return GestureDetector(
      onLongPress: widget.onAyahLongPress,
      child: Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < tokens.length; i++) ...[
              TextSpan(
                text: tokens[i],
                style: style,
                recognizer: widget.onWordTap == null ? null : _recognizers[i],
              ),
              if (i < tokens.length - 1) TextSpan(text: ' ', style: style),
            ],
          ],
        ),
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
      ),
    );
  }
}
