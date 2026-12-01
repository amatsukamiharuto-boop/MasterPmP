import '../../core/constants/app_constants.dart';
import 'entry_list_repository.dart';
import 'json_file_store.dart';

/// Riwayat otomatis, dibatasi [AppConstants.maxHistoryItems] entri terbaru.
final class HistoryRepository extends EntryListRepository {
  HistoryRepository({JsonFileStore? store})
      : super(
          store: store ?? JsonFileStore(fileName: 'prompt_history.json'),
          maxItems: AppConstants.maxHistoryItems,
        );
}
