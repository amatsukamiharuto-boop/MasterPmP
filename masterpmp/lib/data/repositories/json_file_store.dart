import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/errors/app_failure.dart';

/// Penyimpanan satu file JSON dengan penulisan atomik (tulis ke .tmp lalu
/// rename) dan antrean operasi agar tidak terjadi tabrakan baca-tulis.
final class JsonFileStore {
  JsonFileStore({
    required this.fileName,
    Future<Directory> Function()? directoryProvider,
  }) : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final String fileName;
  final Future<Directory> Function() _directoryProvider;

  Future<void> _tail = Future<void>.value();

  /// Membaca dan men-decode file. Null jika belum ada/kosong/rusak.
  Future<Object?> read() => _synchronized(_readUnlocked);

  /// Menimpa seluruh isi file secara atomik.
  Future<void> write(Object? json) {
    return _synchronized(() => _writeUnlocked(json));
  }

  /// Baca-ubah-tulis dalam satu antrean (tanpa celah untuk operasi lain).
  Future<void> mutate(Object? Function(Object? current) transform) {
    return _synchronized(() async {
      final current = await _readUnlocked();
      await _writeUnlocked(transform(current));
    });
  }

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final previous = _tail;
    _tail = completer.future.then<void>((_) {}, onError: (Object _) {});
    unawaited(
      previous.then<void>((_) async {
        try {
          completer.complete(await action());
        } catch (error, stack) {
          completer.completeError(error, stack);
        }
      }),
    );
    return completer.future;
  }

  Future<File> _file() async {
    final directory = await _directoryProvider();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}${Platform.pathSeparator}$fileName');
  }

  Future<Object?> _readUnlocked() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final text = await file.readAsString();
      if (text.trim().isEmpty) return null;
      try {
        return jsonDecode(text);
      } on FormatException {
        await _quarantine(file);
        return null;
      }
    } on FileSystemException catch (e) {
      throw StorageFailure('Gagal membaca penyimpanan lokal: ${e.message}');
    }
  }

  Future<void> _writeUnlocked(Object? json) async {
    try {
      final file = await _file();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(json), flush: true);
      await temp.rename(file.path);
    } on FileSystemException catch (e) {
      throw StorageFailure('Gagal menyimpan ke penyimpanan lokal: ${e.message}');
    }
  }

  /// File rusak dipindah agar data tidak hilang diam-diam dan app tetap jalan.
  Future<void> _quarantine(File file) async {
    try {
      await file.rename('${file.path}.corrupt');
    } on FileSystemException {
      // Jika gagal dipindah, file akan ditimpa pada penulisan berikutnya.
    }
  }
}
