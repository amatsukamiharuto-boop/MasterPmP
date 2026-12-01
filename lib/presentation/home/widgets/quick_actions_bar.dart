import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/prompt_request.dart';
import '../../common/panel.dart';

/// Prompt Refiner: Quick Actions + kolom instruksi revisi lanjutan.
class QuickActionsBar extends StatefulWidget {
  const QuickActionsBar({
    super.key,
    required this.enabled,
    required this.onAction,
    required this.onCustom,
  });

  final bool enabled;
  final void Function(RefineAction action) onAction;
  final void Function(String instruction) onCustom;

  @override
  State<QuickActionsBar> createState() => _QuickActionsBarState();
}

class _QuickActionsBarState extends State<QuickActionsBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sendCustom() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onCustom(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final onAction = widget.enabled ? widget.onAction : null;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Refine prompt', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _ActionButton(
                icon: Icons.gavel_outlined,
                label: 'Pertegas Aturan',
                onPressed: onAction == null
                    ? null
                    : () => onAction(RefineAction.sharpenRules),
              ),
              _ActionButton(
                icon: Icons.compress,
                label: 'Buat Lebih Ringkas',
                onPressed: onAction == null
                    ? null
                    : () => onAction(RefineAction.shorten),
              ),
              _ActionButton(
                icon: Icons.format_list_numbered,
                label: 'Tambahkan Contoh (Few-Shot)',
                onPressed: onAction == null
                    ? null
                    : () => onAction(RefineAction.addFewShot),
              ),
              _ActionButton(
                icon: Icons.translate,
                label: 'Terjemahkan EN/ID',
                onPressed: onAction == null
                    ? null
                    : () => onAction(RefineAction.translate),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: widget.enabled,
            minLines: 1,
            maxLines: 3,
            maxLength: AppConstants.maxRefineChars,
            onSubmitted: (_) => _sendCustom(),
            decoration: AppTheme.fieldDecoration(
              context,
              hint: 'Instruksi revisi lanjutan, mis. "tambahkan batasan keamanan"',
              suffixIcon: IconButton(
                tooltip: 'Kirim revisi',
                icon: const Icon(Icons.send),
                onPressed: widget.enabled ? _sendCustom : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
