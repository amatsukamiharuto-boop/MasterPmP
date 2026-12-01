import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/prompt_builder_notifier.dart';
import '../../common/panel.dart';
import 'variable_form.dart';

/// Menampilkan form variabel hanya jika prompt final punya `[VARIABEL]`.
class VariableFormSection extends ConsumerWidget {
  const VariableFormSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(promptBuilderProvider);
    final result = state.result;
    if (result == null ||
        result.needsClarification ||
        result.detectedVariables.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Panel(
        child: VariableForm(
          variables: result.detectedVariables,
          values: state.variableValues,
          onChanged: ref.read(promptBuilderProvider.notifier).setVariable,
        ),
      ),
    );
  }
}
