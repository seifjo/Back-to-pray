import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/tafsir_provider.dart';
import '../../widgets/knowledge/knowledge_reading_text.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';
import 'ayah_tafsir_screen.dart';

/// In-reader tafsir bottom sheet — same [TafsirProvider] records as full screen.
class AyahTafsirSheet extends StatefulWidget {
  final int surahNumber;
  final String surahNameAr;
  final String surahNameEn;
  final int ayahNumber;
  final String ayahText;
  final List<String> ayahTexts;

  const AyahTafsirSheet({
    super.key,
    required this.surahNumber,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.ayahNumber,
    required this.ayahText,
    required this.ayahTexts,
  });

  static Future<void> show(
    BuildContext context, {
    required int surahNumber,
    required String surahNameAr,
    required String surahNameEn,
    required int ayahNumber,
    required String ayahText,
    required List<String> ayahTexts,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AyahTafsirSheet(
        surahNumber: surahNumber,
        surahNameAr: surahNameAr,
        surahNameEn: surahNameEn,
        ayahNumber: ayahNumber,
        ayahText: ayahText,
        ayahTexts: ayahTexts,
      ),
    );
  }

  @override
  State<AyahTafsirSheet> createState() => _AyahTafsirSheetState();
}

class _AyahTafsirSheetState extends State<AyahTafsirSheet> {
  AyahTafsir? _tafsir;
  bool _loading = true;

  String get _ayahId =>
      KnowledgeIds.ayahId(widget.surahNumber, widget.ayahNumber);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final provider = context.read<TafsirProvider>();
    await provider.ensureReady();
    final hit = await provider.loadAyah(_ayahId);
    if (!mounted) return;
    setState(() {
      _tafsir = hit;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fontSize = context.watch<AppSettingsProvider>().adhkarFontSize;
    final metrics = KnowledgeReadingMetrics(fontSize);
    final height = MediaQuery.sizeOf(context).height * 0.78;
    final tafsir = _tafsir;
    final published = tafsir != null && tafsir.isPublishedVerified;

    return SafeArea(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.isArabic
                    ? '${widget.surahNameAr} · الآية ${widget.ayahNumber}'
                    : '${widget.surahNameEn} · Ayah ${widget.ayahNumber}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.accentGold.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  widget.ayahText,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: metrics.body + 1,
                    height: 1.8,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : !published
                        ? KnowledgeUnavailableView(
                            title: context.tr('tafsirUnavailableTitle'),
                            message: context.tr('tafsirUnavailableBody'),
                          )
                        : ListView(
                            children: [
                              Text(
                                context.tr('tafsirEgyptian'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              KnowledgeReadingText(
                                text: tafsir.body.egyptianAr,
                                style: TextStyle(
                                  fontSize: metrics.body,
                                  height: metrics.lineHeight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 12),
                              Text(
                                context.tr('tafsirClassical'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              KnowledgeReadingText(
                                text: tafsir.body.classicalAr,
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: metrics.classical,
                                  height: metrics.lineHeight,
                                ),
                              ),
                              if (tafsir.vocabulary.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  context.tr('tafsirVocabulary'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                for (final entry in tafsir.vocabulary)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '${entry.term}: ${entry.egyptianAr.isNotEmpty ? entry.egyptianAr : entry.classicalAr}',
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ),
                              ],
                              if (tafsir.lessonsAr.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  context.tr('tafsirLessons'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                for (final lesson in tafsir.lessonsAr)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '• $lesson',
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ),
                              ],
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  context.tr('knowledgeEduDisclaimer'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: scheme.onSurface
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                              ),
                            ],
                          ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AyahTafsirScreen(
                        surahNumber: widget.surahNumber,
                        surahNameAr: widget.surahNameAr,
                        surahNameEn: widget.surahNameEn,
                        initialAyahNumber: widget.ayahNumber,
                        ayahTexts: widget.ayahTexts,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_full_rounded, size: 18),
                label: Text(context.tr('tafsirOpen')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
