import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/repositories/history_repository.dart';
import '../data/repositories/prompt_vault_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/services/gemini_prompt_service.dart';

/// Provider infrastruktur (DI). Notifier fitur ada di file masing-masing.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final geminiPromptServiceProvider = Provider<GeminiPromptService>((ref) {
  return GeminiPromptService(client: ref.watch(httpClientProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

final promptVaultRepositoryProvider = Provider<PromptVaultRepository>((ref) {
  return PromptVaultRepository();
});

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return HistoryRepository();
});
