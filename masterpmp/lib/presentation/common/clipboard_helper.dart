import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Salin [text] ke clipboard lalu tampilkan konfirmasi.
Future<void> copyText(BuildContext context, String text, String message) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tampilkan pesan singkat tanpa menyentuh context setelah await.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
