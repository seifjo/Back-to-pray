import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Honest empty state when verified knowledge content is not published yet.
class KnowledgeUnavailableView extends StatelessWidget {
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  const KnowledgeUnavailableView({
    super.key,
    this.title,
    this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 42,
              color: AppTheme.accentGold.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 14),
            Text(
              title ?? context.tr('knowledgeUnavailableTitle'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message ?? context.tr('knowledgeUnavailableBody'),
              textAlign: TextAlign.center,
              style: TextStyle(
                height: 1.45,
                color: scheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: onRetry,
                child: Text(context.tr('knowledgeRetry')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
