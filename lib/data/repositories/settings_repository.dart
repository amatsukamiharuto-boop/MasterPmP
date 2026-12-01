import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/errors/app_failure.dart';
import '../models/prompt_request.dart';
import 'json_file_store.dart';

/// Pengaturan non-rahasia yang disimpan di file JSON biasa.
final class AppSettings {
  const AppSettings({
    this.useComplexModel = false,
    this.themeMode = ThemeMode.system,
    this.defaultLanguage = PromptLanguage.indonesian,
  });

  factory AppSettings.fromJson(Object? raw) {
    if (raw is! Map) return const AppSettings();
    final themeName = raw['themeMode'];
    final theme = ThemeMode.values.where((m) => m.name == themeName);
    return AppSettings(
      useComplexModel: raw['useComplexModel'] == true,
      themeMode: theme.isEmpty ? ThemeMode.system : theme.first,
      defaultLanguage: PromptLanguage.fromWire(
        raw['defaultLanguage'] is String ? raw['defaultLanguage'] as String : null,
      ),
    );
  }

  /// true = pakai `gemini-3.8-flash`; false = `gemini-3.5-flash-lite`.
  final bool useComplexModel;
  final ThemeMode themeMode;
  final PromptLanguage defaultLanguage;

  AppSettings copyWith({
    bool? useComplexModel,
    ThemeMode? themeMode,
    PromptLanguage? defaultLanguage,
  }) {
    return AppSettings(
      useComplexModel: useComplexModel ?? this.useComplexModel,
      themeMode: themeMode ?? this.themeMode,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'useComplexModel': useComplexModel,
        'themeMode': themeMode.name,
        'defaultLanguage': defaultLanguage.wireValue,
      };
}

/// BYOK: API Key disimpan terenkripsi lewat flutter_secure_storage
/// (Android Keystore / Windows Credential Manager), tidak pernah di-hardcode.
final class SettingsRepository {
  SettingsRepository({FlutterSecureStorage? secureStorage, JsonFileStore? store})
      : _secure = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _store = store ?? JsonFileStore(fileName: 'settings.json');

  static const String _apiKeyName = 'gemini_api_key';

  final FlutterSecureStorage _secure;
  final JsonFileStore _store;

  Future<String?> readApiKey() async {
    try {
      final value = await _secure.read(key: _apiKeyName);
      if (value == null || value.trim().isEmpty) return null;
      return value.trim();
    } on Exception catch (e) {
      throw StorageFailure('Gagal membaca API Key dari penyimpanan aman: $e');
    }
  }

  Future<void> saveApiKey(String apiKey) async {
    try {
      await _secure.write(key: _apiKeyName, value: apiKey.trim());
    } on Exception catch (e) {
      throw StorageFailure('Gagal menyimpan API Key: $e');
    }
  }

  Future<void> deleteApiKey() async {
    try {
      await _secure.delete(key: _apiKeyName);
    } on Exception catch (e) {
      throw StorageFailure('Gagal menghapus API Key: $e');
    }
  }

  Future<AppSettings> loadSettings() async {
    return AppSettings.fromJson(await _store.read());
  }

  Future<void> saveSettings(AppSettings settings) {
    return _store.write(settings.toJson());
  }
}
