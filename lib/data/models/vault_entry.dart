import 'prompt_request.dart';
import 'prompt_schema.dart';

String _asString(Object? value) => value is String ? value : '';

/// Satu entri Prompt Vault / Riwayat.
final class VaultEntry {
  const VaultEntry({
    required this.id,
    required this.title,
    required this.inputText,
    required this.mode,
    required this.language,
    required this.result,
    required this.variableValues,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Mengembalikan null jika data rusak, agar satu entri buruk tidak
  /// merusak seluruh daftar.
  static VaultEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = _asString(json['id']);
    final resultJson = json['result'];
    if (id.isEmpty || resultJson is! Map) return null;

    final PromptResult result;
    try {
      result = PromptResult.fromJson(Map<String, dynamic>.from(resultJson));
    } on PromptSchemaException {
      return null;
    }

    final values = <String, String>{};
    final rawValues = json['variableValues'];
    if (rawValues is Map) {
      rawValues.forEach((key, value) {
        if (key is String && value is String) values[key] = value;
      });
    }

    final now = DateTime.now().toUtc();
    final created = DateTime.tryParse(_asString(json['createdAt'])) ?? now;
    final updated = DateTime.tryParse(_asString(json['updatedAt'])) ?? created;

    return VaultEntry(
      id: id,
      title: _asString(json['title']).isEmpty
          ? result.title
          : _asString(json['title']),
      inputText: _asString(json['inputText']),
      mode: PromptMode.fromWire(_asString(json['mode'])),
      language: PromptLanguage.fromWire(_asString(json['language'])),
      result: result,
      variableValues: Map<String, String>.unmodifiable(values),
      createdAt: created,
      updatedAt: updated,
    );
  }

  /// Format file: `{"version":1,"entries":[...]}`.
  static List<VaultEntry> decodeList(Object? raw) {
    if (raw is! Map) return <VaultEntry>[];
    final entries = raw['entries'];
    if (entries is! List) return <VaultEntry>[];
    return <VaultEntry>[
      for (final item in entries)
        if (tryFromJson(item) case final entry?) entry,
    ];
  }

  static Map<String, dynamic> encodeList(List<VaultEntry> entries) =>
      <String, dynamic>{
        'version': 1,
        'entries': entries.map((e) => e.toJson()).toList(),
      };

  final String id;
  final String title;
  final String inputText;
  final PromptMode mode;
  final PromptLanguage language;
  final PromptResult result;
  final Map<String, String> variableValues;
  final DateTime createdAt;
  final DateTime updatedAt;

  VaultEntry copyWith({String? title, DateTime? createdAt, DateTime? updatedAt}) {
    return VaultEntry(
      id: id,
      title: title ?? this.title,
      inputText: inputText,
      mode: mode,
      language: language,
      result: result,
      variableValues: variableValues,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'inputText': inputText,
        'mode': mode.wireValue,
        'language': language.wireValue,
        'result': result.toJson(),
        'variableValues': variableValues,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}
