import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/quran_navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../data/prophets_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/prophet_stories_provider.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/knowledge/knowledge_narrative_chapter.dart';
import '../../widgets/knowledge/knowledge_reading_text.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';

/// Prophet profile + chapter list. Quran refs open the existing reader.
class ProphetDetailScreen extends StatefulWidget {
  final String prophetId;
  final String? initialChapterId;

  const ProphetDetailScreen({
    super.key,
    required this.prophetId,
    this.initialChapterId,
  });

  @override
  State<ProphetDetailScreen> createState() => _ProphetDetailScreenState();
}

class _ProphetDetailScreenState extends State<ProphetDetailScreen> {
  ProphetProfile? _profile;
  List<ProphetStoryChapter> _chapters = const [];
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
      final provider = context.read<ProphetStoriesProvider>();
      await provider.ensureReady();
      final profile = await provider.prophet(widget.prophetId);
      final chapters = await provider.chapters(widget.prophetId);
      var index = 0;
      final initial = widget.initialChapterId;
      if (initial != null && initial.isNotEmpty) {
        final found = chapters.indexWhere((c) => c.chapterId == initial);
        if (found >= 0) index = found;
      }
      await provider.markContinue(
        widget.prophetId,
        chapterId: chapters.isEmpty ? null : chapters[index].chapterId,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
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
    await context.read<ProphetStoriesProvider>().markContinue(
          widget.prophetId,
          chapterId: _chapters[index].chapterId,
        );
  }

  Future<void> _openQuranRef(String ayahId) async {
    await QuranNavigation.openRef(context, ayahId);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProphetStoriesProvider>();
    final settings = context.watch<AppSettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final fontSize = settings.adhkarFontSize;
    final catalog = ProphetsCatalog.byId(widget.prophetId);
    final title = catalog?.name(english) ?? widget.prophetId;
    final honorific = catalog?.honorific(english) ?? '';
    final profile = _profile;
    final hasPublished = (profile?.isPublishedVerified ?? false) ||
        _chapters.isNotEmpty;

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
            Center(child: Text(context.tr('prophetsLoadError')))
          else
            Positioned.fill(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  if (honorific.isNotEmpty)
                    Text(
                      honorific,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  const SizedBox(height: 8),
                  // Symbolic motif only — never figurative prophet art.
                  Center(
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      size: 36,
                      color: AppTheme.accentGold.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!hasPublished)
                    KnowledgeUnavailableView(
                      title: context.tr('prophetsUnavailableTitle'),
                      message: context.tr('prophetsUnavailableBody'),
                      onRetry: _load,
                    )
                  else ...[
                    if (profile != null && profile.isPublishedVerified) ...[
                      _ProfileCard(
                        profile: profile,
                        fontSize: fontSize,
                        english: english,
                        onOpenQuranRef: _openQuranRef,
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_chapters.isEmpty)
                      Text(
                        context.tr('prophetsNoChapters'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      )
                    else ...[
                      Text(
                        context.tr('prophetsChapters'),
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
                        sourceContext: _chapters[_chapterIndex].sourceContext,
                        lessonsAr: _chapters[_chapterIndex].lessonsAr,
                        sources: _chapters[_chapterIndex].sources,
                        hadithRefs: _chapters[_chapterIndex].hadithRefs,
                        quranRefs: _chapters[_chapterIndex].quranRefs,
                        certaintyNotes:
                            _chapters[_chapterIndex].certaintyNotes,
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

class _ProfileCard extends StatelessWidget {
  final ProphetProfile profile;
  final double fontSize;
  final bool english;
  final void Function(String ayahId) onOpenQuranRef;

  const _ProfileCard({
    required this.profile,
    required this.fontSize,
    required this.english,
    required this.onOpenQuranRef,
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
            context.tr('prophetsProfile'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (profile.chronologyCertaintyNote.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              profile.chronologyCertaintyNote,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
          if (profile.introduction.hasRequiredArabicLayers) ...[
            const SizedBox(height: 10),
            Text(
              context.tr('prophetsIntroduction'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final m = KnowledgeReadingMetrics(fontSize);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KnowledgeReadingText(
                      text: profile.introduction.egyptianAr,
                      style: TextStyle(fontSize: m.body, height: m.lineHeight),
                    ),
                    const SizedBox(height: 10),
                    KnowledgeReadingText(
                      text: profile.introduction.classicalAr,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: m.classical,
                        height: m.lineHeight,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
          if (profile.missionSummary.hasRequiredArabicLayers) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('prophetsMission'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            KnowledgeReadingText(
              text: profile.missionSummary.egyptianAr,
              style: TextStyle(
                fontSize: KnowledgeReadingMetrics(fontSize).body,
                height: KnowledgeReadingMetrics(fontSize).lineHeight,
              ),
            ),
          ],
          if (profile.quranPassageAyahIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('prophetsQuranRefs'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ref in profile.quranPassageAyahIds)
                  ActionChip(
                    label: Text(ref),
                    onPressed: () => onOpenQuranRef(ref),
                    backgroundColor:
                        AppTheme.primaryGreen.withValues(alpha: 0.1),
                  ),
              ],
            ),
          ],
          if (profile.sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('tafsirSources'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final source in profile.sources)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  KnowledgeNarrativeChapterView.formatSourceForDisplay(
                    source,
                    english,
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: scheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
