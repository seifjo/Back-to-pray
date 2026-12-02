import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../models/knowledge/source_reference.dart';

/// Copy/share helpers that always append AlNoor + source attribution.
class KnowledgeShare {
  KnowledgeShare._();

  static const attributionLine = '— AlNoor · source-backed knowledge';

  static String withAttribution(
    String body, {
    List<SourceReference> sources = const [],
    bool english = true,
  }) {
    final buffer = StringBuffer(body.trim());
    if (sources.isNotEmpty) {
      buffer.writeln();
      buffer.writeln();
      buffer.writeln(english ? 'Sources:' : 'المصادر:');
      for (final source in sources) {
        final line = [
          source.name(english),
          source.author(english),
          source.work(english),
          if (source.hadithGrade != null &&
              source.hadithGrade!.trim().isNotEmpty)
            'grade: ${source.hadithGrade}',
        ].where((s) => s.trim().isNotEmpty).join(' · ');
        if (line.isNotEmpty) buffer.writeln('• $line');
      }
    }
    buffer.writeln();
    buffer.writeln(attributionLine);
    return buffer.toString();
  }

  static Future<void> copy(
    String body, {
    List<SourceReference> sources = const [],
    bool english = true,
  }) {
    return Clipboard.setData(
      ClipboardData(
        text: withAttribution(body, sources: sources, english: english),
      ),
    );
  }

  static Future<void> share(
    String body, {
    List<SourceReference> sources = const [],
    bool english = true,
    String? subject,
  }) {
    return Share.share(
      withAttribution(body, sources: sources, english: english),
      subject: subject ?? 'AlNoor',
    );
  }
}
