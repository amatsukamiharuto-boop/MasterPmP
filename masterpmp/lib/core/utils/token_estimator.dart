/// Statistik teks untuk Token/Word Estimator.
final class TextStats {
  const TextStats({
    required this.words,
    required this.characters,
    required this.estimatedTokens,
  });

  static const TextStats empty =
      TextStats(words: 0, characters: 0, estimatedTokens: 0);

  final int words;
  final int characters;

  /// Perkiraan kasar (bukan hitungan tokenizer resmi).
  final int estimatedTokens;
}

abstract final class TokenEstimator {
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Rata-rata ±3,8 karakter per token untuk campuran Indonesia/Inggris/kode.
  static const double _charsPerToken = 3.8;

  static TextStats analyze(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return TextStats.empty;
    final characters = trimmed.runes.length;
    return TextStats(
      words: trimmed.split(_whitespace).length,
      characters: characters,
      estimatedTokens: (characters / _charsPerToken).ceil(),
    );
  }
}
