import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/prompt_request.dart';
import '../../../data/models/prompt_schema.dart';
import '../../common/panel.dart';

/// Interactive Clarifier: 2-3 pertanyaan singkat dengan saran jawaban.
class ClarifierCard extends StatefulWidget {
  const ClarifierCard({
    super.key,
    required this.questions,
    required this.enabled,
    required this.onSubmit,
  });

  final List<ClarifyingQuestion> questions;
  final bool enabled;

  /// Daftar kosong berarti pengguna melewati klarifikasi.
  final void Function(List<ClarifierAnswer> answers) onSubmit;

  @override
  State<ClarifierCard> createState() => _ClarifierCardState();
}

class _ClarifierCardState extends State<ClarifierCard> {
  late final List<TextEditingController> _controllers = <TextEditingController>[
    for (final _ in widget.questions) TextEditingController(),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final answers = <ClarifierAnswer>[
      for (var i = 0; i < widget.questions.length; i++)
        if (_controllers[i].text.trim().isNotEmpty)
          ClarifierAnswer(
            question: widget.questions[i].question,
            answer: _controllers[i].text.trim(),
          ),
    ];
    widget.onSubmit(answers);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Biar tidak salah sasaran...', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Jawab singkat, atau lewati dan biarkan AI membuat asumsi.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < widget.questions.length; i++)
            _QuestionField(
              question: widget.questions[i],
              controller: _controllers[i],
              enabled: widget.enabled,
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: <Widget>[
              OutlinedButton(
                onPressed: widget.enabled
                    ? () => widget.onSubmit(const <ClarifierAnswer>[])
                    : null,
                child: const Text('Lewati, buat asumsi'),
              ),
              FilledButton(
                onPressed: widget.enabled ? _submit : null,
                child: const Text('Kirim jawaban'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuestionField extends StatelessWidget {
  const _QuestionField({
    required this.question,
    required this.controller,
    required this.enabled,
  });

  final ClarifyingQuestion question;
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            question.question,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (question.suggestedAnswers.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final suggestion in question.suggestedAnswers)
                  ActionChip(
                    label: Text(suggestion),
                    onPressed: enabled
                        ? () => controller.text = suggestion
                        : null,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            enabled: enabled,
            minLines: 1,
            maxLines: 3,
            decoration: AppTheme.fieldDecoration(context, hint: 'Jawabanmu'),
          ),
        ],
      ),
    );
  }
}
