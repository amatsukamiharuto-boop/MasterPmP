/// Kegagalan terstruktur dengan pesan yang aman ditampilkan ke pengguna.
sealed class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

final class MissingApiKeyFailure extends AppFailure {
  const MissingApiKeyFailure()
      : super(
          'API Key Gemini belum diisi. Buka Pengaturan lalu masukkan API Key kamu.',
        );
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

final class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

final class QuotaFailure extends AppFailure {
  const QuotaFailure(super.message);
}

final class ServerFailure extends AppFailure {
  const ServerFailure(super.message, {required this.statusCode});

  final int statusCode;

  /// Error 5xx umumnya sementara sehingga layak dicoba ulang.
  bool get isTransient => statusCode >= 500;
}

final class BlockedFailure extends AppFailure {
  const BlockedFailure(super.message);
}

final class SchemaFailure extends AppFailure {
  const SchemaFailure(super.message);
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message);
}
