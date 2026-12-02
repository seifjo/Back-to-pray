import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/knowledge/knowledge_share.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/knowledge/knowledge.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/tafsir_provider.dart';
import '../../widgets/islamic_motif.dart';
import '../../widgets/knowledge/knowledge_reading_text.dart';
import '../../widgets/knowledge/knowledge_unavailable_view.dart';

/// Ayah tafsir with prev/next navigation within the same surah.
class AyahTafsirScreen extends StatefulWidget {
  final int surahNumber;
  final String surahNameAr;
  final String surahNameEn;
  final int initialAyahNumber;
  final List<String> ayahTexts;

  const AyahTafsirScreen({
    super.key,
    required this.surahNumber,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.initialAyahNumber,
    required this.ayahTexts,
  });

  @override
  State<AyahTafsirScreen> createState() => _AyahTafsirScreenState();
}

class _AyahTafsirScreenState extends State<AyahTafsirScreen> {
  late int _ayahNumber;
  AyahTafsir? _tafsir;
  bool _loading = true;

  String get _ayahId => KnowledgeIds.ayahId(widget.surahNumber, _ayahNumber);

  String get _ayahText => widget.ayahTexts[_ayahNumber - 1];

  @override
  void initState() {
    super.initState();
    _ayahNumber = widget.initialAyahNumber.clamp(1, widget.ayahTexts.length);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final record = await context.read<TafsirProvider>().loadAyah(_ayahId);
    if (!mounted) return;
    setState(() {
      _tafsir = record;
      _loading = false;
    });
  }

  Future<void> _shift(int delta) async {
    final next = _ayahNumber + delta;
    if (next < 1 || next > widget.ayahTexts.length) return;
    setState(() => _ayahNumber = next);
    await _load();
  }

  Future<void> _copy(bool english) async {
    final buffer = StringBuffer()
      ..writeln('${widget.surahNameAr} $_ayahNumber')
      ..writeln(_ayahText)
      ..writeln();
    final tafsir = _tafsir;
    if (tafsir != null && tafsir.isPublishedVerified) {
      buffer.writeln(tafsir.body.classicalAr);
      buffer.writeln(tafsir.body.egyptianAr);
    }
    await KnowledgeShare.copy(
      buffer.toString(),
      sources: tafsir?.sources ?? const [],
      english: english,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('tafsirCopied'))),
    );
  }

  Future<void> _share() async {
    final english = !context.isArabic;
    final buffer = StringBuffer()
      ..writeln('${widget.surahNameAr} · $_ayahNumber')
      ..writeln(_ayahText);
    final tafsir = _tafsir;
    if (tafsir != null && tafsir.isPublishedVerified) {
      buffer
        ..writeln()
        ..writeln(tafsir.body.egyptianAr);
    }
    await KnowledgeShare.share(
      buffer.toString(),
      sources: tafsir?.sources ?? const [],
      english: english,
      subject: 'AlNoor tafsir',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TafsirProvider>();
    final settings = context.watch<AppSettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final fontSize = settings.adhkarFontSize;
    final tafsir = _tafsir;
    final bookmarked = provider.isTafsirBookmarked(_ayahId);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tafsirTitle')),
        actions: [
          IconButton(
            tooltip: context.tr('tafsirBookmark'),
            onPressed: () => provider.toggleTafsirBookmark(_ayahId),
            icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
          IconButton(
            tooltip: context.tr('tafsirCopy'),
            onPressed: () => _copy(english),
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: context.tr('tafsirShare'),
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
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
          else
            Positioned.fill(
              child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                Text(
                  english
                      ? '${widget.surahNameEn} · Ayah $_ayahNumber'
                      : '${widget.surahNameAr} · الآية $_ayahNumber',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.accentGold.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    _ayahText,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: KnowledgeReadingMetrics(fontSize).body + 2,
                      height: 1.85,
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (tafsir == null || !tafsir.isPublishedVerified)
                  KnowledgeUnavailableView(
                    title: context.tr('tafsirUnavailableTitle'),
                    message: context.tr('tafsirUnavailableBody'),
                  )
                else ...[
                  _Card(
                    title: context.tr('tafsirEgyptian'),
                    child: KnowledgeReadingText(
                      text: tafsir.body.egyptianAr,
                      style: TextStyle(
                        fontSize: KnowledgeReadingMetrics(fontSize).body,
                        height: KnowledgeReadingMetrics(fontSize).lineHeight,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Card(
                    title: context.tr('tafsirClassical'),
                    child: KnowledgeReadingText(
                      text: tafsir.body.classicalAr,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: KnowledgeReadingMetrics(fontSize).classical,
                        height: KnowledgeReadingMetrics(fontSize).lineHeight,
                      ),
                    ),
                  ),
                  if (tafsir.context.hasClassical ||
                      tafsir.context.hasEgyptian) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirContext'),
                      child: Text(
                        tafsir.context.hasEgyptian
                            ? tafsir.context.egyptianAr
                            : tafsir.context.classicalAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(height: 1.55),
                      ),
                    ),
                  ],
                  if (tafsir.asbabAlNuzul.hasClassical ||
                      tafsir.asbabAlNuzul.hasEgyptian) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirAsbab'),
                      child: Text(
                        tafsir.asbabAlNuzul.hasEgyptian
                            ? tafsir.asbabAlNuzul.egyptianAr
                            : tafsir.asbabAlNuzul.classicalAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(height: 1.55),
                      ),
                    ),
                  ],
                  if (tafsir.vocabulary.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirVocabulary'),
                      child: Column(
                        children: [
                          for (final entry in tafsir.vocabulary)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                entry.term,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                [
                                  entry.classicalAr,
                                  entry.egyptianAr,
                                ].where((s) => s.isNotEmpty).join('\n'),
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (tafsir.lessonsAr.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirLessons'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final lesson in tafsir.lessonsAr)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '• $lesson',
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (tafsir.benefitsAr.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirBenefits'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final benefit in tafsir.benefitsAr)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '• $benefit',
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (tafsir.sources.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Card(
                      title: context.tr('tafsirSources'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final source in tafsir.sources)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                [
                                  source.name(english),
                                  source.author(english),
                                  source.work(english),
                                  source.licenseNote,
                                ].where((s) => s.trim().isNotEmpty).join(' · '),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
            ),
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
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: _ayahNumber > 1 ? () => _shift(-1) : null,
                        icon: const Icon(Icons.chevron_left),
                        label: Text(context.tr('tafsirPrevious')),
                      ),
                      const Spacer(),
                      Text('$_ayahNumber / ${widget.ayahTexts.length}'),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _ayahNumber < widget.ayahTexts.length
                            ? () => _shift(1)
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
