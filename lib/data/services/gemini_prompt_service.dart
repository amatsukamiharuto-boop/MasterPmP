import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../models/prompt_request.dart';
import '../models/prompt_schema.dart';
import 'system_instruction_builder.dart';

/// Klien Gemini untuk menghasilkan [PromptResult] via Structured Outputs.
///
/// Aturan wajib:
/// - `generationConfig` hanya `responseMimeType` + `responseSchema`
///   (TANPA temperature/topP/topK/frequencyPenalty/presencePenalty).
/// - `contents` selalu diakhiri pesan ber-role `user`.
final class GeminiPromptService {
  GeminiPromptService({
    required http.Client client,
    SystemInstructionBuilder instructionBuilder =
        const SystemInstructionBuilder(),
  })  : _client = client,
        _instructionBuilder = instructionBuilder;

  static const int _maxAttempts = 2;
  static const Duration _retryDelay = Duration(milliseconds: 1500);

  final http.Client _client;
  final SystemInstructionBuilder _instructionBuilder;

  /// Membangun body request. Publik agar mudah diuji.
  static Map<String, dynamic> buildRequestBody({
    required String systemInstruction,
    required List<ChatTurn> turns,
  }) {
    assertEndsWithUser(turns);
    return <String, dynamic>{
      'systemInstruction': <String, dynamic>{
        'parts': <Map<String, dynamic>>[
          <String, dynamic>{'text': systemInstruction},
        ],
      },
      'contents': <Map<String, dynamic>>[
        for (final turn in turns)
          <String, dynamic>{
            'role': turn.role.name,
            'parts': <Map<String, dynamic>>[
              <String, dynamic>{'text': turn.text},
            ],
          },
      ],
      'generationConfig': PromptSchema.generationConfig,
    };
  }

  /// Memastikan riwayat tidak kosong dan pesan terakhir ber-role `user`.
  static void assertEndsWithUser(List<ChatTurn> turns) {
    if (turns.isEmpty || turns.last.role != ChatRole.user) {
      throw ArgumentError(
        'contents wajib diakhiri pesan ber-role "user".',
        'turns',
      );
    }
  }

  Future<PromptResult> generate({
    required String apiKey,
    required String model,
    required PromptMode mode,
    required PromptLanguage language,
    required List<ChatTurn> turns,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) throw const MissingApiKeyFailure();

    final body = utf8.encode(
      jsonEncode(
        buildRequestBody(
          systemInstruction:
              _instructionBuilder.build(mode: mode, language: language),
          turns: turns,
        ),
      ),
    );

    for (var attempt = 1;; attempt++) {
      try {
        return await _sendOnce(key: key, model: model, body: body);
      } on AppFailure catch (failure) {
        if (!_isRetryable(failure) || attempt >= _maxAttempts) rethrow;
        await Future<void>.delayed(_retryDelay);
      }
    }
  }

  bool _isRetryable(AppFailure failure) {
    return switch (failure) {
      ServerFailure(:final isTransient) => isTransient,
      SchemaFailure() => true,
      _ => false,
    };
  }

  Future<PromptResult> _sendOnce({
    required String key,
    required String model,
    required List<int> body,
  }) async {
    final uri = Uri.parse(
      '${AppConstants.apiBaseUrl}/models/$model:generateContent',
    );
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json; charset=utf-8',
              'x-goog-api-key': key,
            },
            body: body,
          )
          .timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw const NetworkFailure(
        'Permintaan melebihi batas waktu. Periksa koneksi lalu coba lagi.',
      );
    } on SocketException {
      throw const NetworkFailure(
        'Tidak bisa terhubung ke server Gemini. Periksa koneksi internet.',
      );
    } on http.ClientException catch (e) {
      throw NetworkFailure('Gagal menghubungi server: ${e.message}');
    }

    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode != 200) {
      throw _failureFromStatus(response.statusCode, text, model);
    }
    return _parseResponse(text);
  }

  AppFailure _failureFromStatus(int status, String body, String model) {
    final detail = _extractErrorMessage(body);
    final lower = detail.toLowerCase();
    if (status == 401 ||
        status == 403 ||
        (status == 400 && lower.contains('api key'))) {
      return AuthFailure(
        'API Key ditolak. Periksa API Key di Pengaturan. ($detail)',
      );
    }
    if (status == 429) {
      return QuotaFailure(
        'Kuota atau batas permintaan tercapai. Tunggu sebentar lalu coba lagi. '
        '($detail)',
      );
    }
    if (status == 404) {
      return ServerFailure(
        'Model "$model" tidak ditemukan atau belum tersedia untuk API Key ini.',
        statusCode: status,
      );
    }
    return ServerFailure(
      'Server mengembalikan error $status. $detail',
      statusCode: status,
    );
  }

  String _extractErrorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final message = (decoded['error'] as Map)['message'];
        if (message is String && message.isNotEmpty) return message;
      }
    } on FormatException {
      // Body bukan JSON; abaikan dan pakai pesan generik.
    }
    return 'Tidak ada detail error.';
  }

  PromptResult _parseResponse(String responseText) {
    final Object? decoded;
    try {
      decoded = jsonDecode(responseText);
    } on FormatException {
      throw const SchemaFailure('Respons server bukan JSON yang valid.');
    }
    if (decoded is! Map) {
      throw const SchemaFailure('Format respons server tidak dikenali.');
    }

    final feedback = decoded['promptFeedback'];
    if (feedback is Map && feedback['blockReason'] != null) {
      throw BlockedFailure(
        'Permintaan diblokir oleh filter keamanan (${feedback['blockReason']}). '
        'Ubah redaksi input lalu coba lagi.',
      );
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty || candidates.first is! Map) {
      throw const SchemaFailure('Respons AI kosong. Coba lagi.');
    }
    final candidate = Map<String, dynamic>.from(candidates.first as Map);
    final finishReason = candidate['finishReason'];
    final text = _joinParts(candidate['content']);

    if (text.isEmpty) {
      if (finishReason == 'SAFETY' || finishReason == 'PROHIBITED_CONTENT') {
        throw const BlockedFailure(
          'Respons diblokir oleh filter keamanan. Ubah redaksi input.',
        );
      }
      throw const SchemaFailure('Respons AI kosong. Coba lagi.');
    }
    if (finishReason == 'MAX_TOKENS') {
      throw const SchemaFailure(
        'Respons AI terpotong karena terlalu panjang. Persingkat input.',
      );
    }

    try {
      return PromptResult.fromModelText(text);
    } on PromptSchemaException catch (e) {
      throw SchemaFailure(e.message);
    }
  }

  String _joinParts(Object? content) {
    if (content is! Map) return '';
    final parts = content['parts'];
    if (parts is! List) return '';
    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map && part['thought'] != true && part['text'] is String) {
        buffer.write(part['text'] as String);
      }
    }
    return buffer.toString().trim();
  }
}
