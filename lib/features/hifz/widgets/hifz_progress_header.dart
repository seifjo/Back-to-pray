import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

class HifzProgressHeader extends StatelessWidget {
  const HifzProgressHeader({
    super.key,
    required this.completed,
    required this.total,
    required this.estimatedSeconds,
  });

  final int completed;
  final int total;
  final int estimatedSeconds;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context
                .tr('hifzTaskProgress')
                .replaceAll('{done}', '$completed')
                .replaceAll('{total}', '$total'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: total == 0 ? 0 : completed / total),
          const SizedBox(height: 10),
          Text(
            context
                .tr('hifzEstimatedMinutes')
                .replaceAll('{count}', '${(estimatedSeconds / 60).ceil()}'),
          ),
        ],
      ),
    ),
  );
}
