import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/settings_notifier.dart';
import '../../common/panel.dart';
import '../../settings/settings_screen.dart';

/// Pengingat BYOK saat API Key belum diisi.
class ApiKeyBanner extends ConsumerWidget {
  const ApiKeyBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    if (settings == null || settings.hasApiKey) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      child: Panel(
        child: Row(
          children: <Widget>[
            Icon(
              Icons.key_outlined,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Masukkan API Key Gemini kamu dulu agar bisa membuat prompt.',
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              child: const Text('Isi'),
            ),
          ],
        ),
      ),
    );
  }
}
