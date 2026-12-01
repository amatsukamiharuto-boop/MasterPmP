import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Compiled View: prompt final siap salin dengan font monospace.
class CompiledView extends StatelessWidget {
  const CompiledView({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SelectableText(text, style: AppTheme.mono(context)),
      ),
    );
  }
}
