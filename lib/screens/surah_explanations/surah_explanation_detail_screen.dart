import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/quran_data.dart';
import '../../data/quran_metadata.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/surah_explanation_provider.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/knowledge/knowledge_reading_text.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';

/// Shared detail for More and Quran entry points — keyed only by [surahId].
class SurahExplanationDetailScreen extends StatefulWidget {
  final int surahId;
  final String? initialSectionId;

  const SurahExplanationDetailScreen({
    super.key,
    required this.surahId,
    this.initialSectionId,
  });

  @override
  State<SurahExplanationDetailScreen> createState() =>
      _SurahExplanationDetailScreenState();
}

class _SurahExplanationDetailScreenState
    extends State<SurahExplanationDetailScreen> {
  SurahOverview? _overview;
  List<SurahSection> _sections = const [];
  bool _loading = true;
  String? _error;
  int _sectionIndex = 0;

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
      final provider = context.read<SurahExplanationProvider>();
      await provider.ensureReady();
      final overview = await provider.overview(widget.surahId);
      final sections = await provider.sections(widget.surahId);
      var index = 0;
      final initial = widget.initialSectionId;
      if (initial != null && initial.isNotEmpty) {
        final found = sections.indexWhere((s) => s.sectionId == initial);
        if (found >= 0) index = found;
      }
      await provider.markContinue(
        widget.surahId,
        sectionId: sections.isEmpty ? null : sections[index].sectionId,
      );
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _sections = sections;
        _sectionIndex = index;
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

  Future<void> _goSection(int index) async {
    if (index < 0 || index >= _sections.length) return;
    setState(() => _sectionIndex = index);
    final section = _sections[index];
    await context.read<SurahExplanationProvider>().markContinue(
          widget.surahId,
          sectionId: section.sectionId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SurahExplanationProvider>();
    final settings = context.watch<AppSettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final fontSize = settings.adhkarFontSize;
    final meta = QuranData.surahs.firstWhere(
      (s) => s.number == widget.surahId,
      orElse: () => QuranData.surahs.first,
    );
    final ayahCount = QuranMetadata.ayahsPerSurah[widget.surahId - 1];
    final overview = _overview;
    final hasPublished = (overview?.isPublishedVerified ?? false) ||
        _sections.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          english ? meta.englishName : meta.name,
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
            Center(child: Text(context.tr('surahExplLoadError')))
          else
            Positioned.fill(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  Text(
                    english
                        ? 'Surah ${widget.surahId} · $ayahCount ayahs'
                        : 'سورة ${widget.surahId} · $ayahCount آية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!hasPublished)
                    KnowledgeUnavailableView(
                      title: context.tr('surahExplUnavailableTitle'),
                      message: context.tr('surahExplUnavailableBody'),
                      onRetry: _load,
                    )
                  else ...[
                    if (overview != null && overview.isPublishedVerified) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          context.tr('knowledgeEduDisclaimer'),
                          style: TextStyle(
                            height: 1.45,
                            fontSize: 12.5,
                            color: scheme.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                      _Card(
                        title: context.tr('surahExplOverview'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (overview.revelationType !=
                                RevelationType.unknown)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  overview.revelationType ==
                                          RevelationType.meccan
                                      ? context.tr('surahExplMeccan')
                                      : context.tr('surahExplMedinan'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryGreen,
                                  ),
                                ),
                              ),
                            if (overview.mainTheme.hasRequiredArabicLayers) ...[
                              Text(
                                context.tr('surahExplTheme'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Builder(
                                builder: (context) {
                                  final m = KnowledgeReadingMetrics(fontSize);
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      KnowledgeReadingText(
                                        text: overview.mainTheme.egyptianAr,
                                        style: TextStyle(
                                          fontSize: m.body,
                                          height: m.lineHeight,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      KnowledgeReadingText(
                                        text: overview.mainTheme.classicalAr,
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
                            if (overview.nameExplanation
                                .hasRequiredArabicLayers) ...[
                              const SizedBox(height: 12),
                              Text(
                                context.tr('surahExplNameMeaning'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              KnowledgeReadingText(
                                text: overview.nameExplanation.egyptianAr,
                                style: TextStyle(
                                  fontSize:
                                      KnowledgeReadingMetrics(fontSize).body,
                                  height: KnowledgeReadingMetrics(fontSize)
                                      .lineHeight,
                                ),
                              ),
                            ],
                            if (overview.sources.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                context.tr('tafsirSources'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              for (final source in overview.sources)
                                Text(
                                  [
                                    source.name(english),
                                    source.author(english),
                                    source.work(english),
                                  ]
                                      .where((s) => s.trim().isNotEmpty)
                                      .join(' · '),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_sections.isEmpty)
                      Text(
                        context.tr('surahExplNoSections'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      )
                    else ...[
                      Text(
                        context.tr('surahExplSections'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < _sections.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            selected: i == _sectionIndex,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            tileColor: scheme.surface,
                            selectedTileColor:
                                AppTheme.primaryGreen.withValues(alpha: 0.1),
                            title: Text(
                              _sections[i].title(english),
                              textDirection: english
                                  ? TextDirection.ltr
                                  : TextDirection.rtl,
                            ),
                            subtitle: Text(
                              english
                                  ? 'Ayat ${_sections[i].ayahFrom}–${_sections[i].ayahTo}'
                                  : 'الآيات ${_sections[i].ayahFrom}–${_sections[i].ayahTo}',
                            ),
                            trailing: IconButton(
                              tooltip: context.tr('tafsirBookmark'),
                              onPressed: () => provider.toggleSectionBookmark(
                                _sections[i].sectionId,
                              ),
                              icon: Icon(
                                provider.isSectionBookmarked(
                                  _sections[i].sectionId,
                                )
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                              ),
                            ),
                            onTap: () => _goSection(i),
                          ),
                        ),
                      const SizedBox(height: 8),
                      _SectionBody(
                        section: _sections[_sectionIndex],
                        fontSize: fontSize,
                        english: english,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          if (!_loading && _sections.length > 1)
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
                            onPressed: _sectionIndex > 0
                                ? () => _goSection(_sectionIndex - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                            label: Text(context.tr('tafsirPrevious')),
                          ),
                          const Spacer(),
                          Text(
                            '${_sectionIndex + 1} / ${_sections.length}',
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _sectionIndex < _sections.length - 1
                                ? () => _goSection(_sectionIndex + 1)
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

class _SectionBody extends StatelessWidget {
  final SurahSection section;
  final double fontSize;
  final bool english;

  const _SectionBody({
    required this.section,
    required this.fontSize,
    required this.english,
  });

  @override
  Widget build(BuildContext context) {
    final m = KnowledgeReadingMetrics(fontSize);
    return _Card(
      title: section.title(english),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            english
                ? 'Ayat ${section.ayahFrom}–${section.ayahTo}'
                : 'الآيات ${section.ayahFrom}–${section.ayahTo}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.accentGold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('tafsirEgyptian'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          KnowledgeReadingText(
            text: section.body.egyptianAr,
            style: TextStyle(fontSize: m.body, height: m.lineHeight),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Text(
            context.tr('tafsirClassical'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          KnowledgeReadingText(
            text: section.body.classicalAr,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: m.classical,
              height: m.lineHeight,
            ),
          ),
          if (section.lessonsAr.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('tafsirLessons'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final lesson in section.lessonsAr)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '• $lesson',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: m.body * 0.95, height: 1.55),
                ),
              ),
          ],
          if (section.sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('tafsirSources'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final source in section.sources)
              Padding(
                padding: const EdgeInsets.only(top: 4),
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
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;

  const _Card({required this.title, required this.child});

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
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
