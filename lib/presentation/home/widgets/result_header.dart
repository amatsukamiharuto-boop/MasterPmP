import 'package:flutter/material.dart';

import '../../../core/utils/token_estimator.dart';
import '../../../data/models/prompt_schema.dart';
import '../../common/labels.dart';
import 'quality_score_chip.dart';

/// Judul hasil, kategori, Quality Score, dan Token/Word Estimator.
class ResultHeader extends StatelessWidget {
  const ResultHeader({super.key, required this.result, required this.text});

  final PromptResult result;
  final String text;

  @override
  Widget build(BuildContext context) {
    final stats = TokenEstimator.analyze(text);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(result.title, style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Chip(
              avatar: const Icon(Icons.category_outlined, size: 18),
              label: Text(categoryLabel(result.detectedCategory)),
              visualDensity: VisualDensity.compact,
            ),
            QualityScoreChip(score: result.qualityScore),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${stats.words} kata  |  ${stats.characters} karakter  |  '
          '~${stats.estimatedTokens} token (estimasi)',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}
