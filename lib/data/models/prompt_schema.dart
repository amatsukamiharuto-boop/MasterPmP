import 'dart:convert';

/// Kategori hasil deteksi Multi-Template Router.
enum PromptCategory {
  coding('coding'),
  bot('bot'),
  creative('creative'),
  image('image'),
  general('general');

  const PromptCategory(this.wireValue);

  /// Nilai string yang dipakai di JSON.
  final String wireValue;

  static PromptCategory fromWire(String? raw) {
    for (final category in PromptCategory.values) {
      if (category.wireValue == raw) return category;
    }
    return PromptCategory.general;
  }
}

/// Dilempar saat respons AI tidak sesuai skema yang diharapkan.
final class PromptSchemaException implements Exception {
  const PromptSchemaException(this.message);

  final String message;

  @override
  String toString() => 'PromptSchemaException: $message';
}

/// Definisi JSON Schema (subset OpenAPI milik Gemini) + konfigurasi generasi.
///
/// PENTING: jangan menambahkan temperature/topP/topK/frequencyPenalty/
/// presencePenalty ke [generationConfig]; tidak didukung gemini-3.5-flash-lite.
abstract final class PromptSchema {
  static const List<String> categoryValues = <String>[
    'coding',
    'bot',
    'creative',
    'image',
    'general',
  ];

  /// 7 blok Master Template Coding.
  static const List<String> codingBlockKeys = <String>[
    'PERAN_UTAMA',
    'INFORMASI_PROJECT',
    'TEKNOLOGI_LINGKUNGAN',
    'ARSITEKTUR_BATASAN_TEKNIS',
    'DAFTAR_FITUR_UTAMA',
    'ATURAN_CODING_MANAJEMEN_KONTEKS',
    'TUGAS_SAAT_INI',
  ];

  /// 5 blok template non-coding (bot/roleplay/penulisan/gambar).
  static const List<String> generalBlockKeys = <String>[
    'ROLE',
    'CONTEXT',
    'TASK',
    'CONSTRAINTS',
    'OUTPUT_FORMAT',
  ];

  static const List<String> allBlockKeys = <String>[
    ...codingBlockKeys,
    ...generalBlockKeys,
  ];

  static const Map<String, dynamic> responseSchema = <String, dynamic>{
    'type': 'OBJECT',
    'properties': <String, dynamic>{
      'title': <String, dynamic>{
        'type': 'STRING',
        'description': 'Judul singkat (maks 60 karakter) untuk Prompt Vault.',
      },
      'detectedCategory': <String, dynamic>{
        'type': 'STRING',
        'enum': categoryValues,
        'description': 'Kategori hasil deteksi untuk memilih template.',
      },
      'clarifyingQuestions': <String, dynamic>{
        'type': 'ARRAY',
        'maxItems': 3,
        'description':
            '0 jika input sudah jelas; 2-3 pertanyaan singkat jika terlalu ambigu.',
        'items': <String, dynamic>{
          'type': 'OBJECT',
          'properties': <String, dynamic>{
            'question': <String, dynamic>{'type': 'STRING'},
            'suggestedAnswers': <String, dynamic>{
              'type': 'ARRAY',
              'maxItems': 4,
              'items': <String, dynamic>{'type': 'STRING'},
            },
          },
          'required': <String>['question', 'suggestedAnswers'],
          'propertyOrdering': <String>['question', 'suggestedAnswers'],
        },
      },
      'structuredBlocks': <String, dynamic>{
        'type': 'ARRAY',
        'description': 'Blok prompt terurut sesuai template terpilih.',
        'items': <String, dynamic>{
          'type': 'OBJECT',
          'properties': <String, dynamic>{
            'key': <String, dynamic>{'type': 'STRING', 'enum': allBlockKeys},
            'title': <String, dynamic>{'type': 'STRING'},
            'content': <String, dynamic>{'type': 'STRING'},
          },
          'required': <String>['key', 'title', 'content'],
          'propertyOrdering': <String>['key', 'title', 'content'],
        },
      },
      'detectedVariables': <String, dynamic>{
        'type': 'ARRAY',
        'description':
            'Placeholder [NAMA_VARIABLE] yang muncul di prompt dan perlu diisi user.',
        'items': <String, dynamic>{
          'type': 'OBJECT',
          'properties': <String, dynamic>{
            'name': <String, dynamic>{
              'type': 'STRING',
              'description': 'UPPER_SNAKE_CASE tanpa kurung siku.',
            },
            'label': <String, dynamic>{'type': 'STRING'},
            'description': <String, dynamic>{'type': 'STRING'},
            'defaultValue': <String, dynamic>{
              'type': 'STRING',
              'description': 'String kosong jika tidak ada nilai bawaan.',
            },
          },
          'required': <String>['name', 'label', 'description', 'defaultValue'],
          'propertyOrdering': <String>[
            'name',
            'label',
            'description',
            'defaultValue',
          ],
        },
      },
      'fullCompiledPrompt': <String, dynamic>{
        'type': 'STRING',
        'description':
            'Gabungan seluruh blok, siap salin. Kosong jika masih butuh klarifikasi.',
      },
      'qualityScore': <String, dynamic>{
        'type': 'INTEGER',
        'minimum': 0,
        'maximum': 100,
      },
    },
    'required': <String>[
      'title',
      'detectedCategory',
      'clarifyingQuestions',
      'structuredBlocks',
      'detectedVariables',
      'fullCompiledPrompt',
      'qualityScore',
    ],
    'propertyOrdering': <String>[
      'title',
      'detectedCategory',
      'clarifyingQuestions',
      'structuredBlocks',
      'detectedVariables',
      'fullCompiledPrompt',
      'qualityScore',
    ],
  };

  /// Dipakai langsung sebagai nilai `generationConfig` di body request.
  static const Map<String, dynamic> generationConfig = <String, dynamic>{
    'responseMimeType': 'application/json',
    'responseSchema': responseSchema,
  };
}

final RegExp _variableNamePattern = RegExp(r'^[A-Z][A-Z0-9_]*$');
final RegExp _placeholderPattern = RegExp(r'\[([A-Z][A-Z0-9_]*)\]');
final RegExp _codeFencePattern = RegExp(r'^```(?:json)?\s*([\s\S]*?)\s*```$');

String _readString(Map<String, dynamic> json, String field) {
  final value = json[field];
  return value is String ? value : '';
}

List<Map<String, dynamic>> _readObjectList(Object? raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map<dynamic, dynamic>>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

/// Satu blok prompt (mis. `PERAN_UTAMA` atau `CONSTRAINTS`).
final class PromptBlock {
  const PromptBlock({
    required this.key,
    required this.title,
    required this.content,
  });

  factory PromptBlock.fromJson(Map<String, dynamic> json) {
    final key = _readString(json, 'key');
    if (key.isEmpty) {
      throw const PromptSchemaException('Blok tanpa "key".');
    }
    final title = _readString(json, 'title');
    return PromptBlock(
      key: key,
      title: title.isEmpty ? key.replaceAll('_', ' ') : title,
      content: _readString(json, 'content'),
    );
  }

  final String key;
  final String title;
  final String content;

  PromptBlock copyWith({String? title, String? content}) => PromptBlock(
        key: key,
        title: title ?? this.title,
        content: content ?? this.content,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'key': key,
        'title': title,
        'content': content,
      };
}

/// Pertanyaan klarifikasi interaktif (maks 3).
final class ClarifyingQuestion {
  const ClarifyingQuestion({
    required this.question,
    required this.suggestedAnswers,
  });

  factory ClarifyingQuestion.fromJson(Map<String, dynamic> json) {
    final answers = json['suggestedAnswers'];
    return ClarifyingQuestion(
      question: _readString(json, 'question').trim(),
      suggestedAnswers: answers is List
          ? answers
              .whereType<String>()
              .map((a) => a.trim())
              .where((a) => a.isNotEmpty)
              .take(4)
              .toList(growable: false)
          : const <String>[],
    );
  }

  final String question;
  final List<String> suggestedAnswers;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'question': question,
        'suggestedAnswers': suggestedAnswers,
      };
}

/// Variabel dinamis `[NAMA_VARIABLE]` beserta metadata form input mini.
final class DetectedVariable {
  const DetectedVariable({
    required this.name,
    required this.label,
    required this.description,
    required this.defaultValue,
  });

  /// Mengembalikan null jika nama tidak valid (setelah normalisasi).
  static DetectedVariable? tryFromJson(Map<String, dynamic> json) {
    final name = _readString(json, 'name')
        .trim()
        .replaceAll('[', '')
        .replaceAll(']', '')
        .toUpperCase();
    if (!_variableNamePattern.hasMatch(name)) return null;
    final label = _readString(json, 'label').trim();
    return DetectedVariable(
      name: name,
      label: label.isEmpty ? name : label,
      description: _readString(json, 'description').trim(),
      defaultValue: _readString(json, 'defaultValue'),
    );
  }

  /// UPPER_SNAKE_CASE tanpa kurung siku.
  final String name;
  final String label;
  final String description;
  final String defaultValue;

  String get placeholder => '[$name]';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'label': label,
        'description': description,
        'defaultValue': defaultValue,
      };
}

/// Hasil lengkap satu kali generate dari Gemini.
final class PromptResult {
  const PromptResult({
    required this.title,
    required this.detectedCategory,
    required this.qualityScore,
    required this.clarifyingQuestions,
    required this.structuredBlocks,
    required this.fullCompiledPrompt,
    required this.detectedVariables,
  });

  /// Parse teks respons model (JSON mentah, boleh dibungkus code fence).
  factory PromptResult.fromModelText(String raw) {
    final trimmed = raw.trim();
    final fenceMatch = _codeFencePattern.firstMatch(trimmed);
    final cleaned = fenceMatch == null ? trimmed : fenceMatch.group(1)!;

    Object? decoded;
    try {
      decoded = jsonDecode(cleaned);
    } on FormatException catch (e) {
      throw PromptSchemaException('Respons AI bukan JSON valid: ${e.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const PromptSchemaException('Root JSON harus berupa objek.');
    }
    return PromptResult.fromJson(decoded);
  }

  factory PromptResult.fromJson(Map<String, dynamic> json) {
    final questions = _readObjectList(json['clarifyingQuestions'])
        .map(ClarifyingQuestion.fromJson)
        .where((q) => q.question.isNotEmpty)
        .take(3)
        .toList(growable: false);

    final blocks = _readObjectList(json['structuredBlocks'])
        .map(PromptBlock.fromJson)
        .toList(growable: false);

    final variables = <DetectedVariable>[];
    final seen = <String>{};
    for (final item in _readObjectList(json['detectedVariables'])) {
      final variable = DetectedVariable.tryFromJson(item);
      if (variable != null && seen.add(variable.name)) {
        variables.add(variable);
      }
    }

    final compiled = _readString(json, 'fullCompiledPrompt').trim();
    if (compiled.isEmpty && questions.isEmpty) {
      throw const PromptSchemaException(
        'Respons tidak berisi prompt maupun pertanyaan klarifikasi.',
      );
    }

    final rawScore = json['qualityScore'];
    final score = rawScore is num ? rawScore.round().clamp(0, 100).toInt() : 0;

    final title = _readString(json, 'title').trim();

    return PromptResult(
      title: title.isEmpty ? 'Prompt tanpa judul' : title,
      detectedCategory:
          PromptCategory.fromWire(_readString(json, 'detectedCategory')),
      qualityScore: score,
      clarifyingQuestions: questions,
      structuredBlocks: blocks,
      fullCompiledPrompt: compiled,
      detectedVariables: List<DetectedVariable>.unmodifiable(variables),
    );
  }

  final String title;
  final PromptCategory detectedCategory;

  /// 0–100.
  final int qualityScore;
  final List<ClarifyingQuestion> clarifyingQuestions;
  final List<PromptBlock> structuredBlocks;
  final String fullCompiledPrompt;
  final List<DetectedVariable> detectedVariables;

  /// True jika AI butuh jawaban user sebelum prompt final dibuat.
  bool get needsClarification => clarifyingQuestions.isNotEmpty;

  /// Compiled View dengan nilai variabel terisi. Variabel kosong tetap
  /// tampil sebagai `[NAMA_VARIABLE]`.
  String compiledPrompt(Map<String, String> values) =>
      applyVariables(fullCompiledPrompt, values);

  /// Compiled View yang dibangun ulang dari blok (setelah diedit di Block Editor).
  String compiledFromBlocks(Map<String, String> values) =>
      applyVariables(joinBlocks(structuredBlocks), values);

  /// Salinan baru setelah user mengedit blok: prompt gabungan dibangun ulang
  /// dan daftar variabel disinkronkan dengan placeholder yang benar-benar ada.
  PromptResult withEditedBlocks(List<PromptBlock> blocks) {
    final compiled = joinBlocks(blocks);
    final existing = <String, DetectedVariable>{
      for (final v in detectedVariables) v.name: v,
    };
    final synced = <DetectedVariable>[
      for (final name in extractPlaceholders(compiled))
        existing[name] ??
            DetectedVariable(
              name: name,
              label: name,
              description: '',
              defaultValue: '',
            ),
    ];
    return PromptResult(
      title: title,
      detectedCategory: detectedCategory,
      qualityScore: qualityScore,
      clarifyingQuestions: clarifyingQuestions,
      structuredBlocks: List<PromptBlock>.unmodifiable(blocks),
      fullCompiledPrompt: compiled,
      detectedVariables: List<DetectedVariable>.unmodifiable(synced),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        'detectedCategory': detectedCategory.wireValue,
        'qualityScore': qualityScore,
        'clarifyingQuestions':
            clarifyingQuestions.map((q) => q.toJson()).toList(),
        'structuredBlocks': structuredBlocks.map((b) => b.toJson()).toList(),
        'fullCompiledPrompt': fullCompiledPrompt,
        'detectedVariables': detectedVariables.map((v) => v.toJson()).toList(),
      };

  /// Gabungkan blok menjadi satu teks prompt.
  static String joinBlocks(List<PromptBlock> blocks) => blocks
      .where((b) => b.content.trim().isNotEmpty)
      .map((b) => '## ${b.title}\n${b.content.trim()}')
      .join('\n\n');

  /// Ganti `[NAMA_VARIABLE]` dengan nilai user; kosong → placeholder dibiarkan.
  static String applyVariables(String text, Map<String, String> values) =>
      text.replaceAllMapped(_placeholderPattern, (match) {
        final value = values[match.group(1)!];
        return (value == null || value.trim().isEmpty)
            ? match.group(0)!
            : value;
      });

  /// Semua nama placeholder unik pada [text], urut kemunculan.
  static List<String> extractPlaceholders(String text) {
    final names = <String>{};
    for (final match in _placeholderPattern.allMatches(text)) {
      names.add(match.group(1)!);
    }
    return names.toList(growable: false);
  }
}
