import 'package:flutter/material.dart';

import '../../../data/quran_metadata.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/quran_reference.dart';

/// The way a range is entered in [HifzRangePicker].
enum HifzRangeKind { surah, juz, custom }

/// Canonical, human-readable label for an inclusive Quran range.
String hifzRangeLabel(QuranRange range) {
  if (!range.isValid) return '';
  final start = range.start;
  final end = range.end;
  final startName = QuranMetadata.getSurahName(start.surah);
  if (start.surah == end.surah) {
    final lastAyah = QuranMetadata.ayahsPerSurah[start.surah - 1];
    if (start.ayah == 1 && end.ayah == lastAyah) {
      return '$startName (${start.surah})';
    }
    return '$startName ${start.ayah}–${end.ayah}';
  }
  final endName = QuranMetadata.getSurahName(end.surah);
  return '$startName ${start.ayah} – $endName ${end.ayah}';
}

/// Adds explicit surah, Juz, or custom ayah ranges and rejects invalid,
/// descending, or duplicate selections.
class HifzRangePicker extends StatefulWidget {
  const HifzRangePicker({
    super.key,
    required this.ranges,
    required this.onChanged,
  });

  final List<QuranRange> ranges;
  final ValueChanged<List<QuranRange>> onChanged;

  /// Returns a localization key for an invalid custom range, or null when the
  /// range is a valid inclusive same-surah range.
  static String? validateCustomRange({
    required int surah,
    required int startAyah,
    required int endAyah,
  }) {
    if (surah < 1 || surah > QuranMetadata.ayahsPerSurah.length) {
      return 'hifzRangeInvalid';
    }
    final ayahsInSurah = QuranMetadata.ayahsPerSurah[surah - 1];
    if (startAyah < 1 ||
        startAyah > ayahsInSurah ||
        endAyah < 1 ||
        endAyah > ayahsInSurah) {
      return 'hifzRangeInvalid';
    }
    if (endAyah < startAyah) return 'hifzRangeDescending';
    return null;
  }

  @override
  State<HifzRangePicker> createState() => _HifzRangePickerState();
}

class _HifzRangePickerState extends State<HifzRangePicker> {
  final TextEditingController _startAyah = TextEditingController(text: '1');
  final TextEditingController _endAyah = TextEditingController();

  HifzRangeKind _kind = HifzRangeKind.surah;
  int _surah = 1;
  int _juz = 1;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _endAyah.text = '${QuranMetadata.ayahsPerSurah[_surah - 1]}';
  }

  @override
  void dispose() {
    _startAyah.dispose();
    _endAyah.dispose();
    super.dispose();
  }

  void _selectSurah(int? surah) {
    if (surah == null) return;
    setState(() {
      _surah = surah;
      _startAyah.text = '1';
      _endAyah.text = '${QuranMetadata.ayahsPerSurah[surah - 1]}';
      _errorKey = null;
    });
  }

  void _selectKind(Set<HifzRangeKind> selection) {
    if (selection.isEmpty) return;
    setState(() {
      _kind = selection.first;
      _errorKey = null;
    });
  }

  void _add() {
    final QuranRange candidate;
    if (_kind == HifzRangeKind.surah) {
      candidate = QuranRange.surah(_surah);
    } else if (_kind == HifzRangeKind.juz) {
      candidate = QuranRange.juz(_juz);
    } else {
      final start = int.tryParse(_startAyah.text.trim());
      final end = int.tryParse(_endAyah.text.trim());
      if (start == null || end == null) {
        setState(() => _errorKey = 'hifzRangeInvalid');
        return;
      }
      final errorKey = HifzRangePicker.validateCustomRange(
        surah: _surah,
        startAyah: start,
        endAyah: end,
      );
      if (errorKey != null) {
        setState(() => _errorKey = errorKey);
        return;
      }
      candidate = QuranRange.between(
        surah: _surah,
        startAyah: start,
        endAyah: end,
      );
    }

    if (!candidate.isValid) {
      setState(() => _errorKey = 'hifzRangeInvalid');
      return;
    }
    if (widget.ranges.contains(candidate)) {
      setState(() => _errorKey = 'hifzRangeDuplicate');
      return;
    }

    setState(() {
      _errorKey = null;
      if (_kind == HifzRangeKind.custom) {
        _startAyah.text = '1';
        _endAyah.clear();
      }
    });
    widget.onChanged([...widget.ranges, candidate]);
  }

  void _remove(QuranRange range) {
    widget.onChanged(
      widget.ranges.where((candidate) => candidate != range).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.ranges.isEmpty)
          Text(
            context.tr('hifzRangeEmpty'),
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface.withValues(alpha: 0.55),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final range in widget.ranges)
                InputChip(
                  label: Text(hifzRangeLabel(range)),
                  deleteButtonTooltipMessage: context.tr('hifzRangeRemove'),
                  onDeleted: () => _remove(range),
                ),
            ],
          ),
        const SizedBox(height: 12),
        SegmentedButton<HifzRangeKind>(
          segments: [
            ButtonSegment(
              value: HifzRangeKind.surah,
              label: Text(context.tr('hifzRangeModeSurah')),
              icon: const Icon(Icons.menu_book_rounded, size: 18),
            ),
            ButtonSegment(
              value: HifzRangeKind.juz,
              label: Text(context.tr('hifzRangeModeJuz')),
              icon: const Icon(Icons.grid_view_rounded, size: 18),
            ),
            ButtonSegment(
              value: HifzRangeKind.custom,
              label: Text(context.tr('hifzRangeModeCustom')),
              icon: const Icon(Icons.format_list_numbered_rounded, size: 18),
            ),
          ],
          selected: {_kind},
          onSelectionChanged: _selectKind,
        ),
        const SizedBox(height: 12),
        if (_kind == HifzRangeKind.surah)
          DropdownButtonFormField<int>(
            key: const Key('hifzRangeSurah'),
            initialValue: _surah,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('hifzRangeSurahLabel'),
              border: const OutlineInputBorder(),
            ),
            items: _surahItems(context),
            onChanged: _selectSurah,
          )
        else if (_kind == HifzRangeKind.juz)
          DropdownButtonFormField<int>(
            key: const Key('hifzRangeJuz'),
            initialValue: _juz,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('hifzRangeJuzLabel'),
              border: const OutlineInputBorder(),
            ),
            items: _juzItems(context),
            onChanged: (juz) {
              if (juz == null) return;
              setState(() {
                _juz = juz;
                _errorKey = null;
              });
            },
          )
        else ...[
          DropdownButtonFormField<int>(
            key: const Key('hifzRangeCustomSurah'),
            initialValue: _surah,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('hifzRangeSurahLabel'),
              border: const OutlineInputBorder(),
            ),
            items: _surahItems(context),
            onChanged: _selectSurah,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('hifzRangeCustomStart'),
                  controller: _startAyah,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('hifzRangeStartAyah'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('hifzRangeCustomEnd'),
                  controller: _endAyah,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('hifzRangeEndAyah'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (_errorKey != null) ...[
          const SizedBox(height: 8),
          Text(
            context.tr(_errorKey!),
            style: TextStyle(
              color: scheme.error,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton.tonalIcon(
            key: const Key('hifzRangeAdd'),
            onPressed: _add,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.tr('hifzRangeAdd')),
          ),
        ),
      ],
    );
  }

  List<DropdownMenuItem<int>> _surahItems(BuildContext context) {
    return [
      for (var surah = 1; surah <= QuranMetadata.ayahsPerSurah.length; surah++)
        DropdownMenuItem(
          value: surah,
          child: Text(
            '$surah · ${QuranMetadata.getSurahName(surah)}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
  }

  List<DropdownMenuItem<int>> _juzItems(BuildContext context) {
    return [
      for (var juz = 1; juz <= QuranMetadata.juzBoundaries.length; juz++)
        DropdownMenuItem(
          value: juz,
          child: Text(
            '${context.tr('hifzRangeJuzLabel')} $juz',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
  }
}
