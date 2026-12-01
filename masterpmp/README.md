# MasterPmP

Ubah ide, kalimat acak, atau permintaan bebas menjadi prompt AI yang terstruktur,
akurat, dan minim halusinasi. Flutter (Android 8.0+ / Windows), BYOK Gemini.

- Model utama: `gemini-3.5-flash-lite` (opsi `gemini-3.8-flash` di Pengaturan)
- Structured Outputs (`responseMimeType` + `responseSchema`)
- TIDAK mengirim `temperature`/`topP`/`topK`/`frequencyPenalty`/`presencePenalty`
- `contents` selalu diakhiri role `user` (dijaga `assertEndsWithUser` + test)

## Setup pertama kali

Folder `android/` dan `windows/` sengaja tidak disertakan (dihasilkan oleh Flutter
sesuai versi SDK kamu). Satu perintah menyiapkan semuanya, termasuk `minSdk = 26`,
izin INTERNET, dan nama aplikasi:

```bash
flutter pub get
dart run tool/setup_platforms.dart
flutter test
flutter run -d windows        # atau perangkat Android
```

## Build rilis

```bash
flutter build apk --release --split-per-abi   # build/app/outputs/flutter-apk/
flutter build windows --release               # build\windows\x64\runner\Release\
```

Windows: bagikan SELURUH isi folder `Release\` (ZIP), bukan `masterpmp.exe` saja.
Prasyarat: Visual Studio 2022 workload "Desktop development with C++". Jika error
`atlstr.h not found`, tambahkan komponen "C++ ATL for latest build tools".

## Signing Android (opsional)

Buat `android/key.properties` (jangan di-commit):

```
storePassword=...
keyPassword=...
keyAlias=...
storeFile=upload-keystore.jks
```

Letakkan keystore di `android/app/`. Tanpa file ini, APK ditandatangani key debug
(cukup untuk install manual).

## GitHub Actions

`.github/workflows/build-release.yml` menjalankan analyze + test, lalu build APK dan
ZIP Windows. Push tag `v*` (mis. `v1.0.0`) untuk membuat GitHub Release otomatis.
Secrets opsional untuk APK bertanda tangan rilis: `ANDROID_KEYSTORE_BASE64`,
`ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`.

## Arsitektur

`presentation -> application -> data -> core` (satu arah).

- `data/models/prompt_schema.dart` — JSON Schema + model + parser
- `data/services/` — `GeminiPromptService`, `SystemInstructionBuilder` (otak router)
- `data/repositories/` — Vault, Riwayat (file JSON atomik), Pengaturan (API Key via
  `flutter_secure_storage`)
- `application/` — Riverpod: `PromptBuilderNotifier` (generate, klarifikasi,
  refine, edit blok, variabel), settings, vault
- `presentation/` — layar utama adaptif (2 kolom >= 900 px), Vault, Pengaturan
