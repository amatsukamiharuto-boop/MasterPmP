/// Konstanta global aplikasi.
abstract final class AppConstants {
  static const String appName = 'MasterPmP';

  /// Model utama (cepat & hemat).
  static const String modelFlashLite = 'gemini-3.5-flash-lite';

  /// Model untuk mode kompleks.
  static const String modelComplex = 'gemini-3.8-flash';

  static const String apiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  static const Duration requestTimeout = Duration(seconds: 90);

  static const int maxInputChars = 8000;
  static const int maxRefineChars = 1000;
  static const int maxHistoryItems = 50;

  /// Batas giliran percakapan yang dikirim ke API (user/model berpasangan).
  static const int maxConversationTurns = 8;
}
