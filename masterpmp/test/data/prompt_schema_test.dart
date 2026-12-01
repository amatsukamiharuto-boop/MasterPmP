import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masterpmp/data/models/prompt_request.dart';
import 'package:masterpmp/data/models/prompt_schema.dart';
import 'package:masterpmp/data/services/gemini_prompt_service.dart';

Map<String, dynamic> _sample({
  String compiled = '## Role\nAhli [BIDANG].',
  int score = 82,
}) {
  return <String, dynamic>{
    'title': 'Contoh',
    'detectedCategory': 'general',
    'qualityScore': score,
    'clarifyingQuestions': <dynamic>[],
    'structuredBlocks': <dynamic>[
      <String, dynamic>{
        'key': 'ROLE',
        'title': 'Role',
        'content': 'Ahli [BIDANG].',
      },
    ],
    'fullCompiledPrompt': compiled,
    'detectedVariables': <dynamic>[
      <String, dynamic>{
        'name': '[bidang]',
        'label': 'Bidang',
        'description': 'Bidang keahlian',
        'defaultValue': '',
      },
      <String, dynamic>{
        'name': 'nama salah!',
        'label': 'x',
        'description': '',
        'defaultValue': '',
      },
    ],
  };
}

void main() {
  group('PromptResult', () {
    test('parse JSON valid, normalisasi variabel, buang yang tidak valid', () {
      final result = PromptResult.fromJson(_sample());
      expect(result.detectedCategory, PromptCategory.general);
      expect(result.detectedVariables.map((v) => v.name), <String>['BIDANG']);
      expect(result.needsClarification, isFalse);
    });

    test('qualityScore di-clamp ke 0..100', () {
      expect(PromptResult.fromJson(_sample(score: 250)).qualityScore, 100);
      expect(PromptResult.fromJson(_sample(score: -5)).qualityScore, 0);
    });

    test('fromModelText menerima code fence', () {
      final text = '```json\n${jsonEncode(_sample())}\n```';
      expect(PromptResult.fromModelText(text).title, 'Contoh');
    });

    test('JSON rusak dan hasil kosong melempar PromptSchemaException', () {
      expect(
        () => PromptResult.fromModelText('bukan json'),
        throwsA(isA<PromptSchemaException>()),
      );
      expect(
        () => PromptResult.fromJson(_sample(compiled: '')),
        throwsA(isA<PromptSchemaException>()),
      );
    });

    test('applyVariables mengganti nilai terisi, membiarkan yang kosong', () {
      const text = 'Halo [NAMA], bidang [BIDANG].';
      expect(
        PromptResult.applyVariables(text, <String, String>{
          'NAMA': 'Budi',
          'BIDANG': '  ',
        }),
        'Halo Budi, bidang [BIDANG].',
      );
    });

    test('withEditedBlocks membangun ulang prompt dan variabel', () {
      final result = PromptResult.fromJson(_sample());
      final edited = result.withEditedBlocks(const <PromptBlock>[
        PromptBlock(key: 'ROLE', title: 'Role', content: 'Penulis [GAYA].'),
      ]);
      expect(edited.fullCompiledPrompt, '## Role\nPenulis [GAYA].');
      expect(edited.detectedVariables.map((v) => v.name), <String>['GAYA']);
    });
  });

  group('GeminiPromptService.buildRequestBody', () {
    test('tidak mengirim parameter terlarang', () {
      final body = GeminiPromptService.buildRequestBody(
        systemInstruction: 'sys',
        turns: const <ChatTurn>[ChatTurn(ChatRole.user, 'halo')],
      );
      final config = body['generationConfig'] as Map<String, dynamic>;
      expect(config.keys.toSet(), <String>{'responseMimeType', 'responseSchema'});
      final encoded = jsonEncode(body);
      for (final forbidden in <String>[
        'temperature',
        'topP',
        'topK',
        'frequencyPenalty',
        'presencePenalty',
      ]) {
        expect(encoded.contains('"$forbidden"'), isFalse, reason: forbidden);
      }
    });

    test('contents wajib diakhiri role user', () {
      expect(
        () => GeminiPromptService.buildRequestBody(
          systemInstruction: 'sys',
          turns: const <ChatTurn>[
            ChatTurn(ChatRole.user, 'a'),
            ChatTurn(ChatRole.model, 'b'),
          ],
        ),
        throwsArgumentError,
      );
      final body = GeminiPromptService.buildRequestBody(
        systemInstruction: 'sys',
        turns: const <ChatTurn>[
          ChatTurn(ChatRole.user, 'a'),
          ChatTurn(ChatRole.model, 'b'),
          ChatTurn(ChatRole.user, 'c'),
        ],
      );
      final contents = body['contents'] as List<dynamic>;
      expect((contents.last as Map<String, dynamic>)['role'], 'user');
    });
  });
}
