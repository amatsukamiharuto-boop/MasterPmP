import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/settings_notifier.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/prompt_request.dart';
import '../common/clipboard_helper.dart';
import '../common/panel.dart';

/// Pengaturan: BYOK (API Key), model, tema, dan bahasa bawaan.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String successMessage) async {
    String message;
    try {
      await action();
      message = successMessage;
    } on AppFailure catch (failure) {
      message = failure.message;
    }
    if (!mounted) return;
    showMessage(context, message);
  }

  Future<void> _saveKey() async {
    final text = _keyController.text;
    await _run(
      () => ref.read(settingsProvider.notifier).saveApiKey(text),
      'API Key tersimpan dengan aman di perangkat ini.',
    );
    if (mounted && ref.read(settingsProvider).value?.hasApiKey == true) {
      _keyController.clear();
    }
  }

  Future<void> _clearKey() async {
    await _run(
      () => ref.read(settingsProvider.notifier).clearApiKey(),
      'API Key dihapus.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Gagal memuat: $error')),
          data: (state) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  _apiKeySection(context, state),
                  const SizedBox(height: 16),
                  _ModelSection(
                    useComplex: state.settings.useComplexModel,
                    onChanged: (v) =>
                        unawaited(notifier.setUseComplexModel(v)),
                  ),
                  const SizedBox(height: 16),
                  _AppearanceSection(
                    themeMode: state.settings.themeMode,
                    language: state.settings.defaultLanguage,
                    onTheme: (m) => unawaited(notifier.setThemeMode(m)),
                    onLanguage: (l) =>
                        unawaited(notifier.setDefaultLanguage(l)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _apiKeySection(BuildContext context, SettingsState state) {
    final textTheme = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('API Key Gemini (BYOK)', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            state.hasApiKey
                ? 'Status: tersimpan. Masukkan key baru untuk menggantinya.'
                : 'Status: belum diisi. Buat key di Google AI Studio '
                    '(aistudio.google.com/apikey).',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => unawaited(_saveKey()),
            decoration: AppTheme.fieldDecoration(
              context,
              label: 'API Key',
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Tampilkan' : 'Sembunyikan',
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                onPressed: () => unawaited(_saveKey()),
                icon: const Icon(Icons.lock_outline),
                label: const Text('Simpan Key'),
              ),
              if (state.hasApiKey)
                OutlinedButton.icon(
                  onPressed: () => unawaited(_clearKey()),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus Key'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Key disimpan terenkripsi di perangkat dan hanya dikirim ke '
            'server Google Gemini.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ModelSection extends StatelessWidget {
  const _ModelSection({required this.useComplex, required this.onChanged});

  final bool useComplex;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: SwitchListTile(
        value: useComplex,
        onChanged: onChanged,
        title: const Text('Mode kompleks'),
        subtitle: Text(
          useComplex
              ? 'Memakai ${AppConstants.modelComplex} (lebih teliti, lebih lambat).'
              : 'Memakai ${AppConstants.modelFlashLite} (cepat dan hemat).',
        ),
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({
    required this.themeMode,
    required this.language,
    required this.onTheme,
    required this.onLanguage,
  });

  final ThemeMode themeMode;
  final PromptLanguage language;
  final ValueChanged<ThemeMode> onTheme;
  final ValueChanged<PromptLanguage> onLanguage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Tampilan', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto),
                label: Text('Sistem'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined),
                label: Text('Terang'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined),
                label: Text('Gelap'),
              ),
            ],
            selected: <ThemeMode>{themeMode},
            onSelectionChanged: (s) => onTheme(s.first),
          ),
          const SizedBox(height: 16),
          Text('Bahasa prompt bawaan', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<PromptLanguage>(
            showSelectedIcon: false,
            segments: <ButtonSegment<PromptLanguage>>[
              for (final option in PromptLanguage.values)
                ButtonSegment<PromptLanguage>(
                  value: option,
                  label: Text(option.label),
                ),
            ],
            selected: <PromptLanguage>{language},
            onSelectionChanged: (s) => onLanguage(s.first),
          ),
        ],
      ),
    );
  }
}
