import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/prompt_builder_notifier.dart';
import '../../../application/vault_notifier.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/prompt_schema.dart';
import '../../common/clipboard_helper.dart';
import 'block_editor_view.dart';
import 'compiled_view.dart';
import 'quick_actions_bar.dart';
import 'result_header.dart';

enum _ResultView { compiled, blocks }

/// Prompt final: Dual View Mode, salin, simpan ke Vault, dan Refiner.
class ResultSection extends ConsumerStatefulWidget {
  const ResultSection({super.key, required this.result});

  final PromptResult result;

  @override
  ConsumerState<ResultSection> createState() => _ResultSectionState();
}

class _ResultSectionState extends ConsumerState<ResultSection> {
  _ResultView _view = _ResultView.compiled;

  Future<void> _copy(String text) async {
    await copyText(context, text, 'Prompt disalin ke clipboard.');
  }

  Future<void> _saveToVault() async {
    final entry = ref.read(promptBuilderProvider.notifier).buildEntry();
    if (entry == null) return;
    String message;
    try {
      await ref.read(vaultProvider.notifier).save(entry);
      message = 'Tersimpan ke Prompt Vault.';
    } on AppFailure catch (failure) {
      message = failure.message;
    }
    if (!mounted) return;
    showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(promptBuilderProvider);
    final notifier = ref.read(promptBuilderProvider.notifier);
    final result = widget.result;
    final compiled = state.compiledText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ResultHeader(result: result, text: compiled),
        const SizedBox(height: 14),
        SegmentedButton<_ResultView>(
          showSelectedIcon: false,
          segments: const <ButtonSegment<_ResultView>>[
            ButtonSegment<_ResultView>(
              value: _ResultView.compiled,
              icon: Icon(Icons.description_outlined),
              label: Text('Compiled'),
            ),
            ButtonSegment<_ResultView>(
              value: _ResultView.blocks,
              icon: Icon(Icons.view_agenda_outlined),
              label: Text('Blok'),
            ),
          ],
          selected: <_ResultView>{_view},
          onSelectionChanged: (selection) {
            setState(() => _view = selection.first);
          },
        ),
        const SizedBox(height: 12),
        if (_view == _ResultView.compiled)
          CompiledView(text: compiled)
        else
          BlockEditorView(
            blocks: result.structuredBlocks,
            onChanged: notifier.applyEditedBlocks,
          ),
        const SizedBox(height: 12),
        _ActionRow(
          onCopy: () => unawaited(_copy(compiled)),
          onSave: () => unawaited(_saveToVault()),
          onReset: notifier.reset,
        ),
        const SizedBox(height: 16),
        QuickActionsBar(
          enabled: !state.isLoading,
          onAction: (action) => unawaited(notifier.refine(action: action)),
          onCustom: (text) =>
              unawaited(notifier.refine(customInstruction: text)),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.onCopy,
    required this.onSave,
    required this.onReset,
  });

  final VoidCallback onCopy;
  final VoidCallback onSave;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        FilledButton.icon(
          onPressed: onCopy,
          icon: const Icon(Icons.copy),
          label: const Text('Salin Prompt'),
        ),
        OutlinedButton.icon(
          onPressed: onSave,
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Simpan ke Vault'),
        ),
        TextButton.icon(
          onPressed: onReset,
          icon: const Icon(Icons.restart_alt),
          label: const Text('Mulai Baru'),
        ),
      ],
    );
  }
}
