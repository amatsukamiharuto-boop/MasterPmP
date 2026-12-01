import 'dart:math';

/// Pembuat ID unik ringan tanpa dependensi tambahan.
abstract final class IdGenerator {
  static final Random _random = Random.secure();

  static String next() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final noise = _random.nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
    return '$time$noise';
  }
}
