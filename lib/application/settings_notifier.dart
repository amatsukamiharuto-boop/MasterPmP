import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import '../data/models/prompt_request.dart';
import '../data/repositories/settings_repository.dart';
import 'providers.dart';

/// Status pengaturan. API Key sengaja TIDAK disimpan di state (hanya flag).
final class SettingsState {
  const SettingsState({required this.settings, required this.hasApiKey});

  final AppSettings settings;
  final bool hasApiKey;

  SettingsState copyWith({AppSettings? settings, bool? hasApiKey}) {
    return SettingsState(
      settings: settings ?? this.settings,
      hasApiKey: hasApiKey ?? this.hasApiKey,
    );
  }
}

class SettingsNotifier extends AsyncNotifier<SettingsState> {
  @override
  Future<SettingsState> build() async {
    final repository = ref.read(settingsRepositoryProvider);
    final settings = await repository.loadSettings();
    var hasKey = false;
    try {
      hasKey = await repository.readApiKey() != null;
    } on StorageFailure {
      hasKey = false;
    }
    return SettingsState(settings: settings, hasApiKey: hasKey);
  }

  Future<void> saveApiKey(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      throw const ValidationFailure('API Key tidak boleh kosong.');
    }
    await ref.read(settingsRepositoryProvider).saveApiKey(key);
    await _publish((current) => current.copyWith(hasApiKey: true));
  }

  Future<void> clearApiKey() async {
    await ref.read(settingsRepositoryProvider).deleteApiKey();
    await _publish((current) => current.copyWith(hasApiKey: false));
  }

  Future<void> setUseComplexModel(bool value) {
    return _updateSettings((s) => s.copyWith(useComplexModel: value));
  }

  Future<void> setThemeMode(ThemeMode mode) {
    return _updateSettings((s) => s.copyWith(themeMode: mode));
  }

  Future<void> setDefaultLanguage(PromptLanguage language) {
    return _updateSettings((s) => s.copyWith(defaultLanguage: language));
  }

  Future<void> _updateSettings(AppSettings Function(AppSettings) change) async {
    final current = await future;
    final updated = change(current.settings);
    await ref.read(settingsRepositoryProvider).saveSettings(updated);
    if (!ref.mounted) return;
    state = AsyncData(current.copyWith(settings: updated));
  }

  Future<void> _publish(SettingsState Function(SettingsState) change) async {
    final current = await future;
    if (!ref.mounted) return;
    state = AsyncData(change(current));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
