import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncValue;

import '../../core/utils/date_format.dart';
import '../../data/models/vault_entry.dart';
import '../../data/repositories/entry_list_repository.dart';
import '../common/labels.dart';
import '../common/panel.dart';

/// Daftar entri (Vault atau Riwayat) dengan pencarian dan aksi.
class EntryListView extends StatelessWidget {
  const EntryListView({
    super.key,
    required this.entries,
    required this.query,
    required this.emptyMessage,
    required this.onOpen,
    required this.onDelete,
    this.onSave,
    this.footer,
  });

  final AsyncValue<List<VaultEntry>> entries;
  final String query;
  final String emptyMessage;
  final void Function(VaultEntry entry) onOpen;
  final void Function(VaultEntry entry) onDelete;
  final void Function(VaultEntry entry)? onSave;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return entries.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Gagal memuat data: $error'),
        ),
      ),
      data: (items) {
        final filtered = EntryListRepository.filter(items, query);
        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                items.isEmpty ? emptyMessage : 'Tidak ada hasil untuk "$query".',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: filtered.length + (footer == null ? 0 : 1),
          itemBuilder: (context, index) {
            if (index == filtered.length) {
              return Align(alignment: Alignment.centerRight, child: footer);
            }
            return _EntryTile(
              entry: filtered[index],
              onOpen: onOpen,
              onDelete: onDelete,
              onSave: onSave,
            );
          },
        );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.onOpen,
    required this.onDelete,
    required this.onSave,
  });

  final VaultEntry entry;
  final void Function(VaultEntry entry) onOpen;
  final void Function(VaultEntry entry) onDelete;
  final void Function(VaultEntry entry)? onSave;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = '${categoryLabel(entry.result.detectedCategory)}  |  '
        'Skor ${entry.result.qualityScore}  |  '
        '${formatDateTime(entry.updatedAt)}';
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onOpen(entry),
        child: Panel(
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.title,
                      style: textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              if (onSave != null)
                IconButton(
                  tooltip: 'Simpan ke Vault',
                  icon: const Icon(Icons.bookmark_add_outlined),
                  onPressed: () => onSave!(entry),
                ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete(entry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
