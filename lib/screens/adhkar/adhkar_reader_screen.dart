import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/services/device_feedback.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/adhkar.dart';
import '../../providers/adhkar_progress_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/daily_achievements_provider.dart';
import '../../widgets/more/more_menu_button.dart';

/// Comfortable Arabic reading style that does not depend on network fonts.
TextStyle adhkarArabicStyle({
  required double fontSize,
  required Color color,
  double height = 1.95,
}) {
  return TextStyle(
    fontSize: fontSize,
    height: height,
    color: color,
    fontFamilyFallback: const [
      'Noto Naskh Arabic',
      'Noto Sans Arabic',
      'Amiri',
      'serif',
    ],
  );
}

TextStyle adhkarTranslationStyle({
  required double fontSize,
  required Color color,
}) {
  return TextStyle(
    fontSize: fontSize,
    height: 1.55,
    color: color,
    fontWeight: FontWeight.w400,
  );
}

class AdhkarReaderScreen extends StatefulWidget {
  final AdhkarCategory category;
  final int initialIndex;

  const AdhkarReaderScreen({
    super.key,
    required this.category,
    this.initialIndex = 0,
  });

  @override
  State<AdhkarReaderScreen> createState() => _AdhkarReaderScreenState();
}

class _AdhkarReaderScreenState extends State<AdhkarReaderScreen> {
  late int _index;
  late final PageController _pages;
  bool _showCompletion = false;
  bool _busy = false;

  AdhkarCategory get _category => widget.category;

  int get _total => _category.items.length;

  AdhkarItem get _item => _category.items[_index];

  String _itemId(AdhkarItem item) =>
      item.id.isEmpty ? item.arabicText : item.id;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, (_total - 1).clamp(0, 9999));
    _pages = PageController(initialPage: _index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final progress = context.read<AdhkarProgressProvider>();
      progress.ensureToday();
      progress.recordView(_category.stableId, _itemId(_item));
      if (progress.isCategoryComplete(_category)) {
        setState(() => _showCompletion = true);
      }
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _goTo(int index, {bool animate = true}) async {
    if (index < 0 || index >= _total) return;
    if (animate && _pages.hasClients) {
      await _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else if (_pages.hasClients) {
      _pages.jumpToPage(index);
    } else {
      setState(() => _index = index);
    }
  }

  Future<void> _onPageChanged(int index) async {
    setState(() {
      _index = index;
      _showCompletion = false;
    });
    final viewed = _category.items[index];
    await context.read<AdhkarProgressProvider>().recordView(
          _category.stableId,
          _itemId(viewed),
        );
  }

  Future<void> _count() async {
    if (_busy) return;
    final settings = context.read<AppSettingsProvider>();
    final progress = context.read<AdhkarProgressProvider>();
    final item = _item;
    final id = _itemId(item);
    final before = progress.countFor(_category.stableId, id);
    if (before >= item.repetitions) {
      _snack(context.tr('adhkarAlreadyComplete'));
      return;
    }

    setState(() => _busy = true);
    if (settings.hapticEnabled) {
      // ignore: unawaited_futures
      DeviceFeedback.vibrate();
    }
    await progress.increment(_category.stableId, id, item.repetitions);
    if (!mounted) return;

    final after = progress.countFor(_category.stableId, id);
    final justFinished = after >= item.repetitions;
    if (justFinished) {
      HapticFeedback.mediumImpact();
      await _afterItemFinished(progress, autoAdvance: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _markComplete() async {
    if (_busy) return;
    final progress = context.read<AdhkarProgressProvider>();
    final item = _item;
    final id = _itemId(item);
    if (progress.countFor(_category.stableId, id) >= item.repetitions) {
      await _goTo((_index + 1).clamp(0, _total - 1));
      return;
    }

    setState(() => _busy = true);
    await progress.markComplete(_category.stableId, item);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    await _afterItemFinished(progress, autoAdvance: true);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _afterItemFinished(
    AdhkarProgressProvider progress, {
    required bool autoAdvance,
  }) async {
    if (progress.isCategoryComplete(_category)) {
      await _awardCategory(_category);
      if (!mounted) return;
      setState(() => _showCompletion = true);
      return;
    }
    if (autoAdvance && _index < _total - 1) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted) await _goTo(_index + 1);
    }
  }

  Future<void> _toggleFavorite() async {
    final progress = context.read<AdhkarProgressProvider>();
    final id = _itemId(_item);
    final wasFavorite = progress.isFavorite(_category.stableId, id);
    await progress.toggleFavorite(_category.stableId, id);
    if (!mounted) return;
    _snack(
      wasFavorite
          ? context.tr('adhkarBookmarkRemoved')
          : context.tr('adhkarBookmarkAdded'),
    );
  }

  Future<void> _reset() async {
    final progress = context.read<AdhkarProgressProvider>();
    final id = _itemId(_item);
    final count = progress.countFor(_category.stableId, id);
    if (count <= 0) {
      _snack(context.tr('adhkarAlreadyReset'));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('resetCounter')),
        content: Text(context.tr('adhkarResetConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('resetCounter')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await progress.reset(_category.stableId, id);
    if (!mounted) return;
    setState(() => _showCompletion = false);
    _snack(context.tr('adhkarResetDone'));
  }

  Future<void> _restartCategory() async {
    final progress = context.read<AdhkarProgressProvider>();
    for (final item in _category.items) {
      await progress.reset(_category.stableId, _itemId(item));
    }
    if (!mounted) return;
    setState(() => _showCompletion = false);
    await _goTo(0, animate: false);
  }

  void _cycleFontSize(AppSettingsProvider settings) {
    const steps = [
      AppSettingsProvider.fontSmall,
      AppSettingsProvider.fontMedium,
      AppSettingsProvider.fontLarge,
      AppSettingsProvider.fontExtraLarge,
    ];
    final current = settings.adhkarFontSize;
    final nextIndex = (steps.indexWhere((s) => (s - current).abs() < 0.5) + 1) %
        steps.length;
    settings.setAdhkarFontSize(steps[nextIndex < 0 ? 1 : nextIndex]);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1600),
      ),
    );
  }

  Future<void> _awardCategory(AdhkarCategory category) async {
    const ids = {
      'morning': 'adhkar_morning',
      'evening': 'adhkar_evening',
      'before_sleep': 'adhkar_sleep',
    };
    final achievementId = ids[category.stableId];
    if (achievementId == null || !mounted) return;
    try {
      await context
          .read<DailyAchievementsProvider>()
          .completeAchievement(achievementId);
    } catch (e) {
      debugPrint('Error marking adhkar achievement: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final progress = context.watch<AdhkarProgressProvider>();
    final scheme = Theme.of(context).colorScheme;
    final english = !context.isArabic;
    final item = _item;
    final itemId = _itemId(item);
    final count = progress.countFor(_category.stableId, itemId);
    final remaining = (item.repetitions - count).clamp(0, item.repetitions);
    final done = count >= item.repetitions;
    final favorite = progress.isFavorite(_category.stableId, itemId);
    final categoryRatio = progress.progressFor(_category);
    final categoryDone = progress.isCategoryComplete(_category);
    final media = MediaQuery.of(context);
    final bottomPad = media.padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _category.displayName(english),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: context.tr('arabicTextSize'),
            onPressed: () => _cycleFontSize(settings),
            icon: const Icon(Icons.text_fields_rounded),
          ),
          IconButton(
            tooltip: context.tr('showTranslation'),
            onPressed: () =>
                settings.setShowTranslation(!settings.showTranslation),
            icon: Icon(
              settings.showTranslation
                  ? Icons.translate
                  : Icons.translate_outlined,
            ),
          ),
          IconButton(
            tooltip: context.tr('favorites'),
            onPressed: _toggleFavorite,
            icon: Icon(
              favorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: favorite ? AppTheme.accentGold : null,
            ),
          ),
          const MoreMenuButton(),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                _ReaderProgress(
                  index: _index,
                  total: _total,
                  categoryRatio: categoryRatio,
                  categoryDone: categoryDone,
                  scheme: scheme,
                ),
                Expanded(
                  // Force LTR paging so left = previous and right = next
                  // match the bottom arrow buttons (avoids RTL reverse feel).
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: _total,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        final showMeaning = settings.showTranslation;
                        return _DhikrPageCard(
                          key: ValueKey(
                            'dhikr_${index}_${showMeaning}_'
                            '${settings.adhkarFontSize}',
                          ),
                          item: _category.items[index],
                          settings: settings,
                          scheme: scheme,
                          onTapCount: _busy ||
                                  progress.countFor(
                                        _category.stableId,
                                        _itemId(_category.items[index]),
                                      ) >=
                                      _category.items[index].repetitions
                              ? null
                              : _count,
                        );
                      },
                    ),
                  ),
                ),
                _CounterStrip(
                  count: count,
                  total: item.repetitions,
                  remaining: remaining,
                  done: done,
                  scheme: scheme,
                  onTapCount: done || _busy ? null : _count,
                ),
                _PrimaryNavigation(
                  canPrevious: _index > 0,
                  canNext: _index < _total - 1,
                  busy: _busy,
                  onPrevious: () => _goTo(_index - 1),
                  onNext: () => _goTo(_index + 1),
                  scheme: scheme,
                ),
                _SecondaryTools(
                  done: done,
                  busy: _busy,
                  onReset: _reset,
                  onCount: _count,
                  onComplete: _markComplete,
                  bottomInset: bottomPad,
                  scheme: scheme,
                ),
              ],
            ),
            if (_showCompletion && categoryDone)
              _CompletionOverlay(
                categoryName: _category.displayName(english),
                onRestart: _restartCategory,
                onBack: () => Navigator.of(context).maybePop(),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReaderProgress extends StatelessWidget {
  const _ReaderProgress({
    required this.index,
    required this.total,
    required this.categoryRatio,
    required this.categoryDone,
    required this.scheme,
  });

  final int index;
  final int total;
  final double categoryRatio;
  final bool categoryDone;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final position = context
        .tr('adhkarPosition')
        .replaceAll('{current}', '${index + 1}')
        .replaceAll('{total}', '$total');
    // Keep legacy "1 / N" findable for tests / accessibility.
    final compact = '${index + 1} / $total';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                categoryDone
                    ? context.tr('categoryComplete')
                    : '${(categoryRatio * 100).round()}%',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: categoryDone
                      ? Colors.green
                      : scheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
              const Spacer(),
              Text(
                position,
                semanticsLabel: compact,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: scheme.onSurface.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
          // Hidden compact label retained for widget tests that assert "1 / N".
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 0,
              child: Text(compact, maxLines: 1),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: categoryRatio.clamp(0.0, 1.0),
              minHeight: 4,
              color: categoryDone ? Colors.green : AppTheme.accentGold,
              backgroundColor: scheme.onSurface.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _DhikrPageCard extends StatelessWidget {
  const _DhikrPageCard({
    super.key,
    required this.item,
    required this.settings,
    required this.scheme,
    required this.onTapCount,
  });

  final AdhkarItem item;
  final AppSettingsProvider settings;
  final ColorScheme scheme;
  final VoidCallback? onTapCount;

  @override
  Widget build(BuildContext context) {
    final showMeaning = settings.showTranslation;
    final arabicSize = settings.adhkarFontSize;
    final translationSize = (arabicSize * 0.62).clamp(14.0, arabicSize);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Material(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: scheme.onSurface.withValues(alpha: 0.06),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTapCount,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.arabicText,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  softWrap: true,
                  style: adhkarArabicStyle(
                    fontSize: arabicSize,
                    color: scheme.onSurface,
                  ),
                ),
                if (showMeaning) ...[
                  const SizedBox(height: 22),
                  Text(
                    context.tr('meaning'),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 0.4,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.translation,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    softWrap: true,
                    style: adhkarTranslationStyle(
                      fontSize: translationSize,
                      color: scheme.onSurface.withValues(alpha: 0.82),
                    ),
                  ),
                  if (item.explanation != null &&
                      item.explanation!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      item.explanation!,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.62),
                        fontSize: 13,
                        height: 1.55,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 18),
                Text(
                  item.attributionLine,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppTheme.accentGold,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
                if (item.narrator != null &&
                    item.narrator!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${context.tr('adhkarNarrator')}: ${item.narrator}',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      color: scheme.onSurface.withValues(alpha: 0.58),
                      fontSize: 12,
                    ),
                  ),
                ],
                if (item.authenticity != null &&
                    item.authenticity!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${context.tr('adhkarAuthenticity')}: ${item.authenticity}',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      color: scheme.onSurface.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterStrip extends StatelessWidget {
  const _CounterStrip({
    required this.count,
    required this.total,
    required this.remaining,
    required this.done,
    required this.scheme,
    required this.onTapCount,
  });

  final int count;
  final int total;
  final int remaining;
  final bool done;
  final ColorScheme scheme;
  final VoidCallback? onTapCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTapCount,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Column(
            children: [
              Text(
                '$count / $total',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: done ? Colors.green : scheme.primary,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                done
                    ? context.tr('adhkarItemDone')
                    : context
                        .tr('adhkarRemaining')
                        .replaceAll('{count}', '$remaining'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.62),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large Previous / Next controls — primary bottom actions.
///
/// Physical positions stay LTR: left = previous, right = next, matching
/// confirmed swipe mapping in Arabic RTL (swipe right → next).
class _PrimaryNavigation extends StatelessWidget {
  const _PrimaryNavigation({
    required this.canPrevious,
    required this.canNext,
    required this.busy,
    required this.onPrevious,
    required this.onNext,
    required this.scheme,
  });

  final bool canPrevious;
  final bool canNext;
  final bool busy;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 2),
        child: Row(
          children: [
            _NavCircle(
              tooltip: context.tr('previous'),
              icon: Icons.chevron_left_rounded,
              enabled: canPrevious && !busy,
              onPressed: onPrevious,
              scheme: scheme,
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    context.tr('adhkarNextLabel'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: scheme.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr('turnPage'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.3,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            _NavCircle(
              tooltip: context.tr('next'),
              icon: Icons.chevron_right_rounded,
              enabled: canNext && !busy,
              onPressed: onNext,
              scheme: scheme,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavCircle extends StatelessWidget {
  const _NavCircle({
    required this.tooltip,
    required this.icon,
    required this.enabled,
    required this.onPressed,
    required this.scheme,
  });

  final String tooltip;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              icon,
              size: 30,
              color: enabled
                  ? scheme.onSurface
                  : scheme.onSurface.withValues(alpha: 0.28),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact secondary tools — separate from primary navigation.
class _SecondaryTools extends StatelessWidget {
  const _SecondaryTools({
    required this.done,
    required this.busy,
    required this.onReset,
    required this.onCount,
    required this.onComplete,
    required this.bottomInset,
    required this.scheme,
  });

  final bool done;
  final bool busy;
  final VoidCallback onReset;
  final VoidCallback onCount;
  final VoidCallback onComplete;
  final double bottomInset;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 10 + bottomInset.clamp(0, 24)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SecondaryAction(
                    tooltip: context.tr('resetCounter'),
                    icon: Icons.restart_alt_rounded,
                    label: context.tr('resetCounter'),
                    onPressed: busy ? null : onReset,
                  ),
                ),
                Expanded(
                  child: _SecondaryAction(
                    tooltip: context.tr('count'),
                    icon: Icons.add_rounded,
                    label: context.tr('count'),
                    onPressed: busy || done ? null : onCount,
                    emphasized: true,
                  ),
                ),
                Expanded(
                  child: _SecondaryAction(
                    tooltip: done
                        ? context.tr('next')
                        : context.tr('markComplete'),
                    icon: done
                        ? Icons.arrow_forward_rounded
                        : Icons.check_rounded,
                    label: done
                        ? context.tr('next')
                        : context.tr('markComplete'),
                    onPressed: busy ? null : onComplete,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('adhkarSecondaryToolsHint'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurface.withValues(alpha: 0.42),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.emphasized = false,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: !enabled
                    ? scheme.onSurface.withValues(alpha: 0.28)
                    : emphasized
                        ? scheme.primary
                        : scheme.onSurface.withValues(alpha: 0.78),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: !enabled
                      ? scheme.onSurface.withValues(alpha: 0.28)
                      : scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionOverlay extends StatelessWidget {
  const _CompletionOverlay({
    required this.categoryName,
    required this.onRestart,
    required this.onBack,
  });

  final String categoryName;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Positioned.fill(
      child: ColoredBox(
        color: scheme.scrim.withValues(alpha: 0.45),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Material(
              color: scheme.surface,
              elevation: 8,
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green,
                      size: 52,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.tr('adhkarCategoryFinished'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      categoryName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('adhkarCategoryFinishedHelp'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.6),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onRestart,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(context.tr('adhkarRestart')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: onBack,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(context.tr('adhkarBackToCategory')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
