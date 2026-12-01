import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/prompt_builder_notifier.dart';
import '../../application/vault_notifier.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/debouncer.dart';
import '../../data/models/vault_entry.dart';
import '../common/clipboard_helper.dart';
import 'entry_list_view.dart';

/// Prompt Vault (permanen) dan Riwayat (otomatis, 50 terbaru).
class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(const Duration(milliseconds: 250));
  String _query = '';

  @override
  void dispose() {
    _debouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debouncer.run(() {
      if (mounted) setState(() => _query = value);
    });
  }

  void _open(VaultEntry entry) {
    ref.read(promptBuilderProvider.notifier).loadFromEntry(entry);
    Navigator.of(context).pop();
  }

  Future<bool> _confirm(String title, String body) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AppFailure catch (failure) {
      if (mounted) showMessage(context, failure.message);
    }
  }

  Future<void> _deleteFromVault(VaultEntry entry) async {
    if (!await _confirm('Hapus dari Vault?', '"${entry.title}" akan dihapus.')) {
      return;
    }
    await _guard(() => ref.read(vaultProvider.notifier).delete(entry.id));
  }

  Future<void> _deleteFromHistory(VaultEntry entry) async {
    await _guard(() => ref.read(historyProvider.notifier).delete(entry.id));
  }

  Future<void> _clearHistory() async {
    if (!await _confirm('Kosongkan riwayat?', 'Semua riwayat akan dihapus.')) {
      return;
    }
    await _guard(() => ref.read(historyProvider.notifier).clear());
  }

  Future<void> _saveFromHistory(VaultEntry entry) async {
    await _guard(() => ref.read(vaultProvider.notifier).save(entry));
    if (mounted) showMessage(context, 'Disimpan ke Prompt Vault.');
  }

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(vaultProvider);
    final history = ref.watch(historyProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Vault & Riwayat'),
          backgroundColor: Theme.of(context).colorScheme.surface,
          scrolledUnderElevation: 0,
          bottom: const TabBar(
            tabs: <Widget>[
              Tab(text: 'Prompt Vault'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: TextField(
                controller: _searchController,
                onChanged: _onQueryChanged,
                decoration: AppTheme.fieldDecoration(
                  context,
                  hint: 'Cari judul, isi, atau kategori...',
                  suffixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  EntryListView(
                    entries: vault,
                    query: _query,
                    emptyMessage: 'Vault masih kosong. Simpan prompt favoritmu.',
                    onOpen: _open,
                    onDelete: (e) => unawaited(_deleteFromVault(e)),
                  ),
                  EntryListView(
                    entries: history,
                    query: _query,
                    emptyMessage: 'Belum ada riwayat.',
                    onOpen: _open,
                    onDelete: (e) => unawaited(_deleteFromHistory(e)),
                    onSave: (e) => unawaited(_saveFromHistory(e)),
                    footer: TextButton.icon(
                      onPressed: () => unawaited(_clearHistory()),
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: const Text('Kosongkan riwayat'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
