import 'entry_list_repository.dart';
import 'json_file_store.dart';

/// Prompt Vault: simpan, cari, muat ulang, hapus. Tanpa batas jumlah entri.
final class PromptVaultRepository extends EntryListRepository {
  PromptVaultRepository({JsonFileStore? store})
      : super(store: store ?? JsonFileStore(fileName: 'prompt_vault.json'));
}
