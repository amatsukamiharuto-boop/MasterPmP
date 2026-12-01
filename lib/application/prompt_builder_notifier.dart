import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/id_generator.dart';
import '../data/models/prompt_request.dart';
import '../data/models/prompt_schema.dart';
import '../data/models/vault_entry.dart';
import 'prompt_builder_state.dart';
import 'prompt_message_formatter.dart';
import 'providers.dart';
import 'vault_notifier.dart';

/// ViewModel layar utama: generate, klarifikasi, refine, edit blok, variabel.
class PromptBuilderNotifier extends Notifier<PromptBuilderState> {
  @override
  PromptBuilderState build() {
    unawaited(_applyDefaultLanguage());
    return const PromptBuilderState();
  }

  Future<void> _applyDefaultLanguage() async {
    try {
      final settings =
          await ref.read(settingsRepositoryProvider).loadSettings();
      if (!ref.mounted) return;
      if (state.result == null && state.input.isEmpty) {
        state = state.copyWith(language: settings.defaultLanguage);
      }
    } on AppFailure {
      // Gagal membaca pengaturan: tetap pakai bahasa bawaan.
    }
  }

  void setMode(PromptMode mode) => state = state.copyWith(mode: mode);

  void setLanguage(PromptLanguage language) {
    state = state.copyWith(language: language);
  }

  void dismissFailure() => state = state.copyWith(clearFailure: true);

  void setVariable(String name, String value) {
    state = state.copyWith(
      variableValues: <String, String>{...state.variableValues, name: value},
    );
  }

  /// Mulai dari input baru.
  Future<void> generate(String rawInput) async {
    if (state.isLoading) return;
    final input = rawInput.trim();
    if (input.isEmpty) {
      state = state.copyWith(
        failure: const ValidationFailure('Tulis ide atau permintaan dulu.'),
      );
      return;
    }
    if (input.length > AppConstants.maxInputChars) {
      state = state.copyWith(
        failure: ValidationFailure(
          'Input terlalu panjang (maks ${AppConstants.maxInputChars} karakter).',
        ),
      );
      return;
    }
    state = state.copyWith(
      input: input,
      sessionId: IdGenerator.next(),
      clearResult: true,
      clearFailure: true,
      variableValues: const <String, String>{},
      turns: const <ChatTurn>[],
    );
    await _run(<ChatTurn>[
      ChatTurn(ChatRole.user, PromptMessageFormatter.input(input)),
    ]);
  }

  /// Kirim jawaban Interactive Clarifier (kosong = lewati).
  Future<void> answerClarifier(List<ClarifierAnswer> answers) async {
    final result = state.result;
    if (state.isLoading || result == null || !result.needsClarification) return;
    await _run(<ChatTurn>[
      ...state.turns,
      ChatTurn(ChatRole.user, PromptMessageFormatter.answers(answers)),
    ]);
  }

  /// Prompt Refiner: Quick Action atau instruksi revisi bebas.
  Future<void> refine({RefineAction? action, String? customInstruction}) async {
    final result = state.result;
    if (state.isLoading || result == null || result.needsClarification) return;

    final custom = customInstruction?.trim() ?? '';
    if (action == null && custom.isEmpty) return;
    if (custom.length > AppConstants.maxRefineChars) {
      state = state.copyWith(
        failure: ValidationFailure(
          'Instruksi revisi terlalu panjang (maks ${AppConstants.maxRefineChars} karakter).',
        ),
      );
      return;
    }

    final target = action == RefineAction.translate
        ? state.language.opposite
        : state.language;
    final instruction = action != null
        ? PromptMessageFormatter.instructionFor(action, target)
        : custom;
    await _run(
      <ChatTurn>[
        ...state.turns,
        ChatTurn(ChatRole.user, PromptMessageFormatter.revision(instruction)),
      ],
      language: target,
    );
  }

  /// Hasil edit Modular Block Editor (lokal, tanpa panggilan API).
  void applyEditedBlocks(List<PromptBlock> blocks) {
    final current = state.result;
    if (current == null || current.needsClarification) return;
    final updated = current.withEditedBlocks(blocks);
    state = state.copyWith(
      result: updated,
      turns: _replaceLastModelTurn(state.turns, updated),
      variableValues: _mergeValues(state.variableValues, updated),
    );
  }

  /// Muat ulang entri dari Vault/Riwayat.
  void loadFromEntry(VaultEntry entry) {
    state = PromptBuilderState(
      mode: entry.mode,
      language: entry.language,
      input: entry.inputText,
      inputRevision: state.inputRevision + 1,
      result: entry.result,
      variableValues: _mergeValues(entry.variableValues, entry.result),
      turns: <ChatTurn>[
        ChatTurn(ChatRole.user, PromptMessageFormatter.input(entry.inputText)),
        ChatTurn(ChatRole.model, jsonEncode(entry.result.toJson())),
      ],
      sessionId: entry.id,
    );
  }

  /// Kosongkan hasil dan kolom input (mode & bahasa dipertahankan).
  void reset() {
    state = PromptBuilderState(
      mode: state.mode,
      language: state.language,
      inputRevision: state.inputRevision + 1,
    );
  }

  /// Entri siap simpan ke Vault; null jika belum ada prompt final.
  VaultEntry? buildEntry() {
    final result = state.result;
    if (result == null || result.needsClarification) return null;
    final now = DateTime.now().toUtc();
    return VaultEntry(
      id: state.sessionId.isEmpty ? IdGenerator.next() : state.sessionId,
      title: result.title,
      inputText: state.input,
      mode: state.mode,
      language: state.language,
      result: result,
      variableValues: Map<String, String>.unmodifiable(state.variableValues),
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _run(List<ChatTurn> turns, {PromptLanguage? language}) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    try {
      final result = await _callApi(turns, language ?? state.language);
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        language: language ?? state.language,
        result: result,
        turns: _trimTurns(<ChatTurn>[
          ...turns,
          ChatTurn(ChatRole.model, jsonEncode(result.toJson())),
        ]),
        variableValues: _mergeValues(state.variableValues, result),
      );
      if (!result.needsClarification) await _recordHistory();
    } on AppFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(isLoading: false, failure: failure);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        failure: UnknownFailure('Terjadi kesalahan tak terduga: $error'),
      );
    }
  }

  Future<PromptResult> _callApi(
    List<ChatTurn> turns,
    PromptLanguage language,
  ) async {
    final settingsRepository = ref.read(settingsRepositoryProvider);
    final apiKey = await settingsRepository.readApiKey();
    if (apiKey == null) throw const MissingApiKeyFailure();
    final settings = await settingsRepository.loadSettings();
    final model = settings.useComplexModel
        ? AppConstants.modelComplex
        : AppConstants.modelFlashLite;
    return ref.read(geminiPromptServiceProvider).generate(
          apiKey: apiKey,
          model: model,
          mode: state.mode,
          language: language,
          turns: turns,
        );
  }

  /// Riwayat bersifat tambahan: kegagalannya tidak boleh menggagalkan hasil.
  Future<void> _recordHistory() async {
    final entry = buildEntry();
    if (entry == null) return;
    try {
      await ref.read(historyRepositoryProvider).upsert(entry);
      if (ref.mounted) ref.invalidate(historyProvider);
    } on AppFailure {
      // Abaikan: riwayat gagal tersimpan tidak mengubah hasil prompt.
    }
  }
}

Map<String, String> _mergeValues(
  Map<String, String> current,
  PromptResult result,
) {
  return <String, String>{
    for (final variable in result.detectedVariables)
      variable.name: current[variable.name] ?? variable.defaultValue,
  };
}

/// Menjaga riwayat tetap pendek; selalu dipangkas berpasangan agar tetap
/// dimulai dari role user.
List<ChatTurn> _trimTurns(List<ChatTurn> turns) {
  var start = 0;
  while (turns.length - start > AppConstants.maxConversationTurns) {
    start += 2;
  }
  return start == 0 ? turns : turns.sublist(start);
}

List<ChatTurn> _replaceLastModelTurn(List<ChatTurn> turns, PromptResult result) {
  final index = turns.lastIndexWhere((t) => t.role == ChatRole.model);
  if (index < 0) return turns;
  final updated = List<ChatTurn>.of(turns);
  updated[index] = ChatTurn(ChatRole.model, jsonEncode(result.toJson()));
  return updated;
}

final promptBuilderProvider =
    NotifierProvider<PromptBuilderNotifier, PromptBuilderState>(
  PromptBuilderNotifier.new,
);
