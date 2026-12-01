import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/prompt_builder_notifier.dart';
import '../../../core/errors/app_failure.dart';
import '../../settings/settings_screen.dart';
import 'clarifier_card.dart';
import 'result_section.dart';

/// Area hasil: loading, error, klarifikasi, atau prompt final.
class ResultPane extends ConsumerWidget {
  const ResultPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(promptBuilderProvider);
    final notifier = ref.read(promptBuilderProvider.notifier);
    final result = state.result;
    final failure = state.failure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.isLoading) ...const <Widget>[
          LinearProgressIndicator(),
          SizedBox(height: 12),
        ],
        if (failure != null)
          _FailureBanner(failure: failure, onDismiss: notifier.dismissFailure),
        if (result == null && failure == null && !state.isLoading)
          const _EmptyHint(),
        if (result != null && result.needsClarification)
          ClarifierCard(
            key: ValueKey<String>(
              result.clarifyingQuestions.map((q) => q.question).join('|'),
            ),
            questions: result.clarifyingQuestions,
            enabled: !state.isLoading,
            onSubmit: notifier.answerClarifier,
          ),
        if (result != null && !result.needsClarification)
          ResultSection(result: result),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.edit_note,
            size: 48,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            'Hasil prompt akan muncul di sini',
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Tulis ide mentahmu, pilih mode, lalu tekan Buat Prompt.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure, required this.onDismiss});

  final AppFailure failure;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final needsSettings =
        failure is MissingApiKeyFailure || failure is AuthFailure;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.error.withAlpha(28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.error),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.error_outline, color: scheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SelectableText(failure.message),
                    if (needsSettings)
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                        child: const Text('Buka Pengaturan'),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                icon: const Icon(Icons.close),
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
