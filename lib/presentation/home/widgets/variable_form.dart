import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/prompt_schema.dart';

/// Form mini real-time: setiap ketikan langsung memperbarui hasil prompt.
class VariableForm extends StatefulWidget {
  const VariableForm({
    super.key,
    required this.variables,
    required this.values,
    required this.onChanged,
  });

  final List<DetectedVariable> variables;
  final Map<String, String> values;
  final void Function(String name, String value) onChanged;

  @override
  State<VariableForm> createState() => _VariableFormState();
}

class _VariableFormState extends State<VariableForm> {
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(VariableForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncControllers() {
    final names = widget.variables.map((v) => v.name).toSet();
    final stale = _controllers.keys.where((n) => !names.contains(n)).toList();
    for (final name in stale) {
      final removed = _controllers.remove(name);
      if (removed != null) _disposeAfterFrame(removed);
    }
    for (final variable in widget.variables) {
      final value = widget.values[variable.name] ?? '';
      final controller = _controllers[variable.name];
      if (controller == null) {
        _controllers[variable.name] = TextEditingController(text: value);
      } else if (controller.text != value) {
        controller.text = value;
      }
    }
  }

  /// Controller yang masih terpasang pada TextField lama baru aman di-dispose
  /// setelah frame ini selesai.
  void _disposeAfterFrame(TextEditingController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Isi variabel', style: textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Hasil prompt di kanan/bawah ikut berubah saat kamu mengetik.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        for (final variable in widget.variables)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: TextField(
              controller: _controllers[variable.name],
              minLines: 1,
              maxLines: 4,
              onChanged: (value) => widget.onChanged(variable.name, value),
              decoration: AppTheme.fieldDecoration(
                context,
                label: variable.label,
                hint: variable.placeholder,
                helper: variable.description.isEmpty
                    ? null
                    : variable.description,
              ),
            ),
          ),
      ],
    );
  }
}
