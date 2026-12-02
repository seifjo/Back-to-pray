import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/quran_navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../data/seerah_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/seerah_provider.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/knowledge/knowledge_narrative_chapter.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';

/// One Seerah period: published summary + chapters with continue/bookmarks.
class SeerahPeriodDetailScreen extends StatefulWidget {
  final String periodId;
  final String? initialChapterId;

  const SeerahPeriodDetailScreen({
    super.key,
    required this.periodId,
    this.initialChapterId,
  });

  @override
  State<SeerahPeriodDetailScreen> createState() =>
      _SeerahPeriodDetailScreenState();
}

class _SeerahPeriodDetailScreenState extends State<SeerahPeriodDetailScreen> {
  SeerahPeriod? _period;
  List<SeerahChapter> _chapters = const [];
  bool _loading = true;
  String? _error;
  int _chapterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final provider = context.read<SeerahProvider>();
      await provider.ensureReady();
      final period = await provider.period(widget.periodId);
      final chapters = await provider.chaptersForPeriod(widget.periodId);
      var index = 0;
      final initial = widget.initialChapterId;
      if (initial != null && initial.isNotEmpty) {
        final found = chapters.indexWhere((c) => c.chapterId == initial);
        if (found >= 0) index = found;
      }
      await provider.markContinue(
        widget.periodId,
        chapterId: chapters.isEmpty ? null : chapters[index].chapterId,
      );
      if (!mounted) return;
      setState(() {
        _period = period;
        _chapters = chapters;
        _chapterIndex = index;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _goChapter(int index) async {
    if (index < 0 || index >= _chapters.length) return;
    setState(() => _chapterIndex = index);
    await context.read<SeerahProvider>().markContinue(
          widget.periodId,
          chapterId: _chapters[index].chapterId,
        );
  }

  Future<void> _openQuranRef(String ayahId) async {
    await QuranNavigation.openRef(context, ayahId);
  }

  String _chronologyText(SeerahChapter chapter, bool english) {
    final notes = chapter.chronologyNotes;
    if (english) {
      if (notes.egyptianAr.isNotEmpty) return notes.egyptianAr;
      return notes.classicalAr;
    }
    if (notes.classicalAr.isNotEmpty) return notes.classicalAr;
    return notes.egyptianAr;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SeerahProvider>();
    final settings = context.watch<AppSettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final fontSize = settings.adhkarFontSize;
    final catalog = SeerahCatalog.byId(widget.periodId);
    final title = catalog?.title(english) ?? widget.periodId;
    final period = _period;
    final hasPublished =
        (period?.isPublishedVerified ?? false) || _chapters.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          textDirection: english ? TextDirection.ltr : TextDirection.rtl,
        ),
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
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Center(child: Text(context.tr('seerahLoadError')))
          else
            Positioned.fill(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  if (catalog != null &&
                      catalog.subtitle(english).isNotEmpty) ...[
                    Text(
                      catalog.subtitle(english),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                      textDirection:
                          english ? TextDirection.ltr : TextDirection.rtl,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!hasPublished)
                    KnowledgeUnavailableView(
                      title: context.tr('seerahUnavailableTitle'),
                      message: context.tr('seerahUnavailableBody'),
                      onRetry: _load,
                    )
                  else ...[
                    if (period != null && period.isPublishedVerified) ...[
                      _PeriodSummaryCard(
                        period: period,
                        fontSize: fontSize,
                        english: english,
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_chapters.isEmpty)
                      Text(
                        context.tr('seerahNoChapters'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      )
                    else ...[
                      Text(
                        context.tr('seerahChapters'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < _chapters.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            selected: i == _chapterIndex,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            tileColor: scheme.surface,
                            selectedTileColor:
                                AppTheme.primaryGreen.withValues(alpha: 0.1),
                            title: Text(
                              _chapters[i].title(english),
                              textDirection: english
                                  ? TextDirection.ltr
                                  : TextDirection.rtl,
                            ),
                            trailing: IconButton(
                              tooltip: context.tr('tafsirBookmark'),
                              onPressed: () => provider.toggleChapterBookmark(
                                _chapters[i].chapterId,
                              ),
                              icon: Icon(
                                provider.isChapterBookmarked(
                                  _chapters[i].chapterId,
                                )
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                              ),
                            ),
                            onTap: () => _goChapter(i),
                          ),
                        ),
                      const SizedBox(height: 8),
                      KnowledgeNarrativeChapterView(
                        title: _chapters[_chapterIndex].title(english),
                        narrative: _chapters[_chapterIndex].narrative,
                        lessonsAr: _chapters[_chapterIndex].lessonsAr,
                        sources: _chapters[_chapterIndex].sources,
                        hadithRefs: _chapters[_chapterIndex].hadithRefs,
                        quranRefs: _chapters[_chapterIndex].quranRefs,
                        certaintyNotes: _chronologyText(
                          _chapters[_chapterIndex],
                          english,
                        ),
                        historicalBackground:
                            _chapters[_chapterIndex].historicalBackground,
                        personalities: _chapters[_chapterIndex].personalities,
                        fontSize: fontSize,
                        english: english,
                        onOpenQuranRef: _openQuranRef,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          if (!_loading && _chapters.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: Material(
                  elevation: 6,
                  color: scheme.surface,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        children: [
                          TextButton.icon(
                            onPressed: _chapterIndex > 0
                                ? () => _goChapter(_chapterIndex - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                            label: Text(context.tr('tafsirPrevious')),
                          ),
                          const Spacer(),
                          Text('${_chapterIndex + 1} / ${_chapters.length}'),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _chapterIndex < _chapters.length - 1
                                ? () => _goChapter(_chapterIndex + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                            label: Text(context.tr('tafsirNext')),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodSummaryCard extends StatelessWidget {
  final SeerahPeriod period;
  final double fontSize;
  final bool english;

  const _PeriodSummaryCard({
    required this.period,
    required this.fontSize,
    required this.english,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('seerahPeriodSummary'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (period.summary.hasRequiredArabicLayers) ...[
            const SizedBox(height: 10),
            Text(
              context.tr('tafsirClassical'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              period.summary.classicalAr,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: fontSize * 0.95,
                height: 1.65,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('tafsirEgyptian'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              period.summary.egyptianAr,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: fontSize * 0.9, height: 1.6),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                period.title(english),
                textDirection:
                    english ? TextDirection.ltr : TextDirection.rtl,
              ),
            ),
        ],
      ),
    );
  }
}
