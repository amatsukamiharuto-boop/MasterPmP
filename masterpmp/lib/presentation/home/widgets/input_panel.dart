import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/prompt_builder_notifier.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/prompt_request.dart';

/// Input bebas + Mode Selector + Toggle Bahasa + Ctrl+Enter.
class InputPanel extends ConsumerStatefulWidget {
  const InputPanel({super.key});

  @override
  ConsumerState<InputPanel> createState() => _InputPanelState();
}

class _InputPanelState extends ConsumerState<InputPanel> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final state = ref.read(promptBuilderProvider);
    if (state.isLoading) return;
    unawaited(
      ref.read(promptBuilderProvider.notifier).generate(_controller.text),
    );
  }

  bool get _isDesktop {
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(
      promptBuilderProvider.select((s) => s.inputRevision),
      (previous, next) {
        _controller.text = ref.read(promptBuilderProvider).input;
      },
    );
    final isLoading = ref.watch(promptBuilderProvider.select((s) => s.isLoading));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _ModeSelector(),
        const SizedBox(height: 12),
        CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.enter, control: true):
                _submit,
            const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                _submit,
          },
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            minLines: 6,
            maxLines: 14,
            maxLength: AppConstants.maxInputChars,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            decoration: AppTheme.fieldDecoration(
              context,
              hint: 'Tulis ide, kalimat acak, atau permintaan bebas. '
                  'Contoh: "bikinin bot telegram buat catat pengeluaran"',
            ),
          ),
        ),
        const SizedBox(height: 8),
        const _LanguageToggle(),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: isLoading ? null : _submit,
          icon: const Icon(Icons.auto_awesome),
          label: Text(
            _isDesktop ? 'Buat Prompt  (Ctrl + Enter)' : 'Buat Prompt',
          ),
        ),
      ],
    );
  }
}

class _ModeSelector extends ConsumerWidget {
  const _ModeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(promptBuilderProvider.select((s) => s.mode));
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final option in PromptMode.values)
          ChoiceChip(
            label: Text(option.label),
            selected: option == mode,
            onSelected: (_) {
              ref.read(promptBuilderProvider.notifier).setMode(option);
            },
          ),
      ],
    );
  }
}

class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(promptBuilderProvider.select((s) => s.language));
    return Row(
      children: <Widget>[
        const Icon(Icons.translate, size: 18),
        const SizedBox(width: 8),
        const Text('Bahasa prompt'),
        const Spacer(),
        SegmentedButton<PromptLanguage>(
          showSelectedIcon: false,
          segments: <ButtonSegment<PromptLanguage>>[
            for (final option in PromptLanguage.values)
              ButtonSegment<PromptLanguage>(
                value: option,
                label: Text(option == PromptLanguage.indonesian ? 'ID' : 'EN'),
              ),
          ],
          selected: <PromptLanguage>{language},
          onSelectionChanged: (selection) {
            ref.read(promptBuilderProvider.notifier).setLanguage(selection.first);
          },
        ),
      ],
    );
  }
}
