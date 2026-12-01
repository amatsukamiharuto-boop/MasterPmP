import 'package:flutter/material.dart';

/// Quality Score 0-100. Selain warna, ada ikon dan label teks.
class QualityScoreChip extends StatelessWidget {
  const QualityScoreChip({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (String label, IconData icon, Color color) = score >= 80
        ? ('Sangat baik', Icons.verified_outlined, scheme.primary)
        : score >= 60
            ? ('Cukup baik', Icons.thumb_up_alt_outlined, scheme.secondary)
            : ('Perlu diperkuat', Icons.build_circle_outlined, scheme.error);

    return Chip(
      avatar: Icon(icon, size: 18, color: color),
      label: Text('Skor $score/100 - $label'),
      side: BorderSide(color: color),
      backgroundColor: color.withAlpha(24),
      visualDensity: VisualDensity.compact,
    );
  }
}
