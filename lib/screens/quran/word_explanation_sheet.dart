import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/tafsir_provider.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';
import 'ayah_tafsir_screen.dart';

/// Bottom sheet for a tapped Quranic word.
class WordExplanationSheet extends StatefulWidget {
  final int surahNumber;
  final String surahNameAr;
  final String surahNameEn;
  final int ayahNumber;
  final int wordIndex;
  final String surfaceAr;
  final String ayahText;
  final List<String> ayahTexts;

  const WordExplanationSheet({
    super.key,
    required this.surahNumber,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.ayahNumber,
    required this.wordIndex,
    required this.surfaceAr,
    required this.ayahText,
    required this.ayahTexts,
  });

  static Future<void> show(
    BuildContext context, {
    required int surahNumber,
    required String surahNameAr,
    required String surahNameEn,
    required int ayahNumber,
    required int wordIndex,
    required String surfaceAr,
    required String ayahText,
    required List<String> ayahTexts,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => WordExplanationSheet(
        surahNumber: surahNumber,
        surahNameAr: surahNameAr,
        surahNameEn: surahNameEn,
        ayahNumber: ayahNumber,
        wordIndex: wordIndex,
        surfaceAr: surfaceAr,
        ayahText: ayahText,
        ayahTexts: ayahTexts,
      ),
    );
  }

  @override
  State<WordExplanationSheet> createState() => _WordExplanationSheetState();
}

class _WordExplanationSheetState extends State<WordExplanationSheet> {
  WordExplanation? _word;
  bool _loading = true;

  String get _wordId => KnowledgeIds.wordId(
        widget.surahNumber,
        widget.ayahNumber,
        widget.wordIndex,
      );

  String get _ayahId =>
      KnowledgeIds.ayahId(widget.surahNumber, widget.ayahNumber);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final record = await context.read<TafsirProvider>().loadWord(_wordId);
    if (!mounted) return;
    setState(() {
      _word = record;
      _loading = false;
    });
  }

  void _openAyahTafsir() {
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
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TafsirProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final word = _word;
    final bookmarked = provider.isWordBookmarked(_wordId);
    final height = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('wordExplanationTitle'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('tafsirBookmark'),
                          onPressed: () =>
                              provider.toggleWordBookmark(_wordId),
                          icon: Icon(
                            bookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        widget.surfaceAr,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 28,
                          fontFamily: 'serif',
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      english
                          ? '${widget.surahNameEn} · Ayah ${widget.ayahNumber}'
                          : '${widget.surahNameAr} · الآية ${widget.ayahNumber}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (word == null || !word.isPublishedVerified) ...[
                      Text(
                        context.tr('wordFallbackHelp'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 12),
                      KnowledgeUnavailableView(
                        title: context.tr('wordUnavailableTitle'),
                        message: context.tr('wordUnavailableBody'),
                      ),
                    ] else ...[
                      Text(
                        context.tr('wordMeaningInContext'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        word.meaningInContextAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(height: 1.55, fontSize: 16),
                      ),
                      if (word.egyptianAr.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          context.tr('tafsirEgyptian'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          word.egyptianAr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(height: 1.55, fontSize: 16),
                        ),
                      ],
                      if (word.linguisticNoteAr.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          context.tr('wordLinguisticNote'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          word.linguisticNoteAr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(height: 1.5),
                        ),
                      ],
                      if (word.sources.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          context.tr('tafsirSources'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        for (final source in word.sources)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              [
                                source.name(english),
                                source.author(english),
                                source.work(english),
                              ].where((s) => s.trim().isNotEmpty).join(' · '),
                            ),
                          ),
                      ],
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openAyahTafsir,
                      icon: const Icon(Icons.menu_book_rounded),
                      label: Text(context.tr('wordOpenAyahTafsir')),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_ayahId · $_wordId',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
