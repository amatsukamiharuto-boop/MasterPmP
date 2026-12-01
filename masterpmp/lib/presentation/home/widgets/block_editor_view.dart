import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/debouncer.dart';
import '../../../data/models/prompt_schema.dart';
import '../../common/panel.dart';

/// Modular Block Editor: setiap bagian prompt dapat diedit terpisah.
/// Perubahan dikirim ke atas setelah jeda singkat (debounce).
class BlockEditorView extends StatefulWidget {
  const BlockEditorView({
    super.key,
    required this.blocks,
    required this.onChanged,
  });

  final List<PromptBlock> blocks;
  final void Function(List<PromptBlock> blocks) onChanged;

  @override
  State<BlockEditorView> createState() => _BlockEditorViewState();
}

class _BlockEditorViewState extends State<BlockEditorView> {
  final List<TextEditingController> _controllers = <TextEditingController>[];

  /// Isi terakhir yang kita kirim ke atas; dipakai membedakan perubahan dari
  /// luar (refine/muat ulang) dengan ketikan pengguna sendiri.
  List<String> _emitted = <String>[];

  final Debouncer _debouncer = Debouncer(const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(BlockEditorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncControllers() {
    final blocks = widget.blocks;
    while (_controllers.length > blocks.length) {
      final removed = _controllers.removeLast();
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
    for (var i = 0; i < blocks.length; i++) {
      final content = blocks[i].content;
      if (i >= _controllers.length) {
        _controllers.add(TextEditingController(text: content));
      } else {
        final wasOurs = i < _emitted.length && _emitted[i] == content;
        if (!wasOurs && _controllers[i].text != content) {
          _controllers[i].text = content;
        }
      }
    }
    _emitted = blocks.map((b) => b.content).toList();
  }

  void _scheduleEmit() => _debouncer.run(_emit);

  void _emit() {
    if (!mounted) return;
    final edited = <PromptBlock>[
      for (var i = 0; i < widget.blocks.length; i++)
        widget.blocks[i].copyWith(content: _controllers[i].text),
    ];
    _emitted = edited.map((b) => b.content).toList();
    widget.onChanged(edited);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < widget.blocks.length; i++)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    widget.blocks[i].title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: ValueKey<String>('block-$i'),
                    controller: _controllers[i],
                    minLines: 3,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    style: AppTheme.mono(context),
                    onChanged: (_) => _scheduleEmit(),
                    decoration: AppTheme.fieldDecoration(context),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
