import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/vault_entry.dart';
import 'providers.dart';

/// Prompt Vault (simpan permanen oleh pengguna).
class VaultNotifier extends AsyncNotifier<List<VaultEntry>> {
  @override
  Future<List<VaultEntry>> build() {
    return ref.read(promptVaultRepositoryProvider).loadAll();
  }

  Future<void> save(VaultEntry entry) async {
    final repository = ref.read(promptVaultRepositoryProvider);
    await repository.upsert(entry);
    await _reload();
  }

  Future<void> delete(String id) async {
    final repository = ref.read(promptVaultRepositoryProvider);
    await repository.delete(id);
    await _reload();
  }

  Future<void> clear() async {
    final repository = ref.read(promptVaultRepositoryProvider);
    await repository.clear();
    await _reload();
  }

  Future<void> _reload() async {
    final entries = await ref.read(promptVaultRepositoryProvider).loadAll();
    if (!ref.mounted) return;
    state = AsyncData(entries);
  }
}

final vaultProvider = AsyncNotifierProvider<VaultNotifier, List<VaultEntry>>(
  VaultNotifier.new,
);

/// Riwayat otomatis (maks 50 entri terbaru).
class HistoryNotifier extends AsyncNotifier<List<VaultEntry>> {
  @override
  Future<List<VaultEntry>> build() {
    return ref.read(historyRepositoryProvider).loadAll();
  }

  Future<void> delete(String id) async {
    await ref.read(historyRepositoryProvider).delete(id);
    await _reload();
  }

  Future<void> clear() async {
    await ref.read(historyRepositoryProvider).clear();
    await _reload();
  }

  Future<void> _reload() async {
    final entries = await ref.read(historyRepositoryProvider).loadAll();
    if (!ref.mounted) return;
    state = AsyncData(entries);
  }
}

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, List<VaultEntry>>(
  HistoryNotifier.new,
);
