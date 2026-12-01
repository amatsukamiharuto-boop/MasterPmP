// Menyiapkan folder platform (android/ & windows/) dan menerapkan konfigurasi
// MasterPmP. Aman dijalankan berulang kali (idempoten).
//
// Pemakaian (dari root project):  dart run tool/setup_platforms.dart
import 'dart:io';

const String _signingMarker = '// MasterPmP signing';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Jalankan dari root project (folder yang berisi pubspec.yaml).');
    exit(1);
  }

  final exitCode = await _createPlatforms();
  if (exitCode != 0) {
    stderr.writeln('flutter create gagal (kode $exitCode).');
    exit(exitCode);
  }

  _removeDefaultWidgetTest();
  final minSdkOk = _patchGradle();
  _patchManifest();
  _patchWindowsTitle();

  if (!minSdkOk) {
    stderr.writeln('GAGAL: minSdk = 26 tidak berhasil diterapkan. '
        'Ubah manual di android/app/build.gradle(.kts).');
    exit(2);
  }
  stdout.writeln('Selesai: minSdk = 26, izin INTERNET, dan judul aplikasi siap.');
}

Future<int> _createPlatforms() async {
  final process = await Process.start(
    'flutter',
    <String>[
      'create',
      '--org',
      'com.masterpmp',
      '--project-name',
      'masterpmp',
      '--platforms=android,windows',
      '.',
    ],
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  return process.exitCode;
}

/// `flutter create` membuat test bawaan yang merujuk MyApp; hapus agar
/// `flutter test` tetap hijau.
void _removeDefaultWidgetTest() {
  final file = File('test/widget_test.dart');
  if (file.existsSync() && file.readAsStringSync().contains('MyApp')) {
    file.deleteSync();
  }
}

bool _patchGradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final file = isKts ? kts : groovy;
  if (!file.existsSync()) return false;

  var text = file.readAsStringSync();
  final pattern = RegExp(r'minSdk(?:Version)?\s*=?\s*(?:flutter\.minSdkVersion|\d+)');
  text = text.replaceFirst(pattern, isKts ? 'minSdk = 26' : 'minSdkVersion 26');

  final hasKeyFile = File('android/key.properties').existsSync();
  if (!hasKeyFile) {
    stdout.writeln('android/key.properties tidak ada: APK ditandatangani key debug.');
  } else if (!isKts) {
    stdout.writeln('Catatan: template Groovy terdeteksi; signing otomatis '
        'tidak diterapkan (APK ditandatangani key debug).');
  } else if (!text.contains(_signingMarker)) {
    text = '$text\n$_ktsSigningBlock';
  }
  file.writeAsStringSync(text);

  final verify = isKts
      ? RegExp(r'minSdk\s*=\s*26')
      : RegExp(r'minSdkVersion\s+26');
  return verify.hasMatch(text);
}

void _patchManifest() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) return;
  var text = file.readAsStringSync();
  if (!text.contains('android.permission.INTERNET')) {
    text = text.replaceFirst(
      '<application',
      '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
    );
  }
  text = text.replaceFirst('android:label="masterpmp"', 'android:label="MasterPmP"');
  file.writeAsStringSync(text);
}

void _patchWindowsTitle() {
  final file = File('windows/runner/main.cpp');
  if (!file.existsSync()) return;
  final text = file.readAsStringSync();
  file.writeAsStringSync(text.replaceFirst('L"masterpmp"', 'L"MasterPmP"'));
}

const String _ktsSigningBlock = '''
$_signingMarker (hanya ditambahkan bila android/key.properties ada)
val masterPmpKeyProps: Map<String, String> = rootProject.file("key.properties")
    .readLines()
    .filter { it.contains("=") }
    .associate { it.substringBefore("=").trim() to it.substringAfter("=").trim() }

android {
    signingConfigs {
        create("masterpmpRelease") {
            keyAlias = masterPmpKeyProps["keyAlias"]
            keyPassword = masterPmpKeyProps["keyPassword"]
            storeFile = file(masterPmpKeyProps.getValue("storeFile"))
            storePassword = masterPmpKeyProps["storePassword"]
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("masterpmpRelease")
        }
    }
}
''';
