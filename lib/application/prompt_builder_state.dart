import '../core/errors/app_failure.dart';
import '../data/models/prompt_request.dart';
import '../data/models/prompt_schema.dart';

/// State immutable layar utama.
final class PromptBuilderState {
  const PromptBuilderState({
    this.mode = PromptMode.auto,
    this.language = PromptLanguage.indonesian,
    this.input = '',
    this.inputRevision = 0,
    this.isLoading = false,
    this.result,
    this.failure,
    this.variableValues = const <String, String>{},
    this.turns = const <ChatTurn>[],
    this.sessionId = '',
  });

  final PromptMode mode;
  final PromptLanguage language;

  /// Input terakhir yang dikirim / dimuat.
  final String input;

  /// Naik setiap kali input perlu ditulis ulang ke kolom teks (muat/reset).
  final int inputRevision;

  final bool isLoading;
  final PromptResult? result;
  final AppFailure? failure;

  /// Nilai form variabel `[NAMA_VARIABLE]` (kunci = nama tanpa kurung).
  final Map<String, String> variableValues;

  /// Riwayat percakapan untuk API (selalu dimulai role user).
  final List<ChatTurn> turns;

  /// ID satu rangkaian kerja; dipakai sebagai ID Riwayat/Vault.
  final String sessionId;

  /// Teks Compiled View dengan variabel terisi.
  String get compiledText => result?.compiledPrompt(variableValues) ?? '';

  PromptBuilderState copyWith({
    PromptMode? mode,
    PromptLanguage? language,
    String? input,
    int? inputRevision,
    bool? isLoading,
    PromptResult? result,
    bool clearResult = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, String>? variableValues,
    List<ChatTurn>? turns,
    String? sessionId,
  }) {
    return PromptBuilderState(
      mode: mode ?? this.mode,
      language: language ?? this.language,
      input: input ?? this.input,
      inputRevision: inputRevision ?? this.inputRevision,
      isLoading: isLoading ?? this.isLoading,
      result: clearResult ? null : (result ?? this.result),
      failure: clearFailure ? null : (failure ?? this.failure),
      variableValues: variableValues ?? this.variableValues,
      turns: turns ?? this.turns,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}
