import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/quran_data.dart';
import '../../data/quran_metadata.dart';
import '../../l10n/app_localizations.dart';
import '../../models/quran.dart';
import '../../providers/surah_explanation_provider.dart';
import '../../widgets/islamic_motif.dart';
import 'surah_explanation_detail_screen.dart';

/// More → Surah Explanations hub. Same detail route as Quran entry.
class SurahExplanationsLibraryScreen extends StatefulWidget {
  const SurahExplanationsLibraryScreen({super.key});

  @override
  State<SurahExplanationsLibraryScreen> createState() =>
      _SurahExplanationsLibraryScreenState();
}

class _SurahExplanationsLibraryScreenState
    extends State<SurahExplanationsLibraryScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SurahExplanationProvider>().ensureReady();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Surah surah) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahExplanationDetailScreen(surahId: surah.number),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SurahExplanationProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final query = _search.text.trim().toLowerCase();
    final surahs = QuranData.surahs.where((surah) {
      if (query.isEmpty) return true;
      return surah.name.contains(query) ||
          surah.englishName.toLowerCase().contains(query) ||
          '${surah.number}'.contains(query);
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: IslamicPatternPainter(
                color: scheme.onSurface.withValues(alpha: 0.03),
              ),
            ),
          ),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                title: Text(context.tr('surahExplTitle')),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('surahExplSubtitle'),
                        style: TextStyle(
                          height: 1.45,
                          color: scheme.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        onChanged: (value) {
                          provider.setQuery(value);
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: context.tr('surahExplSearchHint'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: scheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context
                            .tr('surahExplPublishedCount')
                            .replaceAll(
                              '{count}',
                              '${provider.publishedSurahIds.length}',
                            ),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (provider.loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: surahs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final surah = surahs[index];
                      final published =
                          provider.publishedSurahIds.contains(surah.number);
                      final ayahCount =
                          QuranMetadata.ayahsPerSurah[surah.number - 1];
                      return Material(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _open(surah),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGreen
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${surah.number}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        english
                                            ? surah.englishName
                                            : surah.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                        textDirection: english
                                            ? TextDirection.ltr
                                            : TextDirection.rtl,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        english
                                            ? '${surah.name} · $ayahCount ayahs'
                                            : '${surah.englishName} · $ayahCount آية',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurface
                                              .withValues(alpha: 0.62),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: published
                                        ? AppTheme.primaryGreen
                                            .withValues(alpha: 0.12)
                                        : scheme.onSurface
                                            .withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    published
                                        ? context.tr('surahExplAvailable')
                                        : context.tr('surahExplPending'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: published
                                          ? AppTheme.primaryGreen
                                          : scheme.onSurface
                                              .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
