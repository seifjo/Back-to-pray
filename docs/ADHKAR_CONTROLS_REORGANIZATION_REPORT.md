# Adhkar Controls Reorganization Report

**Date:** 2026-11-17

## Layout structure

1. **AppBar** — Back · Title · Font size · Translation · Favorite  
2. **Progress** — Percent + “Dhikr X of Y” + thin gold bar  
3. **Reading card** — Scrollable Arabic (tap card to count)  
4. **Repetition** — Large `count / total` + completion/remaining label (tappable)  
5. **Primary navigation** — Large circular Previous / Next (physical LTR positions) + center next/swipe hint  
6. **Secondary tools** — Separate compact row: Reset · Count · Mark complete  

## Navigation behavior

| Action | Behavior |
|--------|----------|
| Physical swipe (Arabic RTL PageView) | Swipe right → next; swipe left → previous |
| Previous button (left circle) | `_index - 1` |
| Next button (right circle) | `_index + 1` |
| Tap reading card / Count tool | Increment repetition |

## Changed files

- `lib/screens/adhkar/adhkar_reader_screen.dart`
- `lib/l10n/app_localizations.dart`
- `test/adhkar_reader_controls_test.dart`
- `docs/ADHKAR_CONTROLS_REORGANIZATION_REPORT.md`

## Preserved

Counter, favorite, translation, font size, completion tracking, progress, prev/next, swipe paging, category restart overlay, persistence.
