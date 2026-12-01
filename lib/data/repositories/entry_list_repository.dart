import '../models/vault_entry.dart';
import 'json_file_store.dart';

/// Basis repository daftar [VaultEntry] (dipakai Prompt Vault dan Riwayat).
/// Semua mutasi melalui satu jalur tulis ([JsonFileStore.mutate]).
base class EntryListRepository {
  EntryListRepository({required JsonFileStore store, this.maxItems})
      : _store = store;

  final JsonFileStore _store;

  /// Batas jumlah entri; entri terlama dibuang. Null = tanpa batas.
  final int? maxItems;

  /// Semua entri, terbaru di atas.
  Future<List<VaultEntry>> loadAll() async {
    final entries = VaultEntry.decodeList(await _store.read());
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return entries;
  }

  /// Simpan baru atau perbarui entri ber-ID sama (createdAt dipertahankan).
  Future<void> upsert(VaultEntry entry) {
    return _store.mutate((current) {
      final entries = VaultEntry.decodeList(current);
      var toStore = entry;
      final index = entries.indexWhere((e) => e.id == entry.id);
      if (index >= 0) {
        toStore = entry.copyWith(createdAt: entries[index].createdAt);
        entries.removeAt(index);
      }
      entries.insert(0, toStore);
      final limit = maxItems;
      if (limit != null && entries.length > limit) {
        entries.removeRange(limit, entries.length);
      }
      return VaultEntry.encodeList(entries);
    });
  }

  Future<void> delete(String id) {
    return _store.mutate((current) {
      final entries = VaultEntry.decodeList(current)
        ..removeWhere((e) => e.id == id);
      return VaultEntry.encodeList(entries);
    });
  }

  Future<void> clear() => _store.write(VaultEntry.encodeList(<VaultEntry>[]));

  /// Pencarian: semua kata kunci harus cocok di judul, input, isi prompt,
  /// atau kategori.
  static List<VaultEntry> filter(List<VaultEntry> entries, String query) {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList(growable: false);
    if (terms.isEmpty) return entries;
    return entries.where((entry) {
      final haystack = '${entry.title}\n${entry.inputText}\n'
              '${entry.result.fullCompiledPrompt}\n'
              '${entry.result.detectedCategory.wireValue}'
          .toLowerCase();
      return terms.every(haystack.contains);
    }).toList(growable: false);
  }
}
