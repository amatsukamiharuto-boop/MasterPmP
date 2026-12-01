import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masterpmp/data/models/prompt_request.dart';
import 'package:masterpmp/data/models/prompt_schema.dart';
import 'package:masterpmp/data/models/vault_entry.dart';
import 'package:masterpmp/data/repositories/entry_list_repository.dart';
import 'package:masterpmp/data/repositories/json_file_store.dart';

VaultEntry _entry(String id, String title, DateTime at) {
  return VaultEntry(
    id: id,
    title: title,
    inputText: 'ide $title',
    mode: PromptMode.auto,
    language: PromptLanguage.indonesian,
    result: PromptResult(
      title: title,
      detectedCategory: PromptCategory.general,
      qualityScore: 70,
      clarifyingQuestions: const <ClarifyingQuestion>[],
      structuredBlocks: const <PromptBlock>[],
      fullCompiledPrompt: 'isi $title',
      detectedVariables: const <DetectedVariable>[],
    ),
    variableValues: const <String, String>{},
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late Directory dir;
  late EntryListRepository repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('masterpmp_test');
    repository = EntryListRepository(
      store: JsonFileStore(fileName: 'v.json', directoryProvider: () async => dir),
      maxItems: 2,
    );
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('upsert, urutan terbaru, batas maxItems, dan delete', () async {
    final t = DateTime.utc(2026, 1, 1);
    await repository.upsert(_entry('a', 'Satu', t));
    await repository.upsert(_entry('b', 'Dua', t.add(const Duration(hours: 1))));
    await repository.upsert(_entry('c', 'Tiga', t.add(const Duration(hours: 2))));

    var items = await repository.loadAll();
    expect(items.map((e) => e.id), <String>['c', 'b']);

    await repository.delete('c');
    items = await repository.loadAll();
    expect(items.map((e) => e.id), <String>['b']);
  });

  test('upsert ID sama mempertahankan createdAt', () async {
    final t = DateTime.utc(2026, 1, 1);
    await repository.upsert(_entry('a', 'Lama', t));
    await repository.upsert(_entry('a', 'Baru', t.add(const Duration(days: 1))));
    final items = await repository.loadAll();
    expect(items.single.title, 'Baru');
    expect(items.single.createdAt, t);
  });

  test('filter mencari semua kata kunci', () {
    final t = DateTime.utc(2026, 1, 1);
    final entries = <VaultEntry>[_entry('a', 'Bot Telegram', t), _entry('b', 'Puisi', t)];
    expect(EntryListRepository.filter(entries, 'telegram bot').length, 1);
    expect(EntryListRepository.filter(entries, 'xyz'), isEmpty);
    expect(EntryListRepository.filter(entries, '  ').length, 2);
  });
}
