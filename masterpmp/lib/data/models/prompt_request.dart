/// Mode template yang dipilih pengguna.
enum PromptMode {
  auto('Auto-Detect', 'auto'),
  coding('AI Coding / PRD', 'coding'),
  bot('Bot / System Instruction', 'bot'),
  creative('Creative Writing', 'creative'),
  image('Image Generation', 'image');

  const PromptMode(this.label, this.wireValue);

  final String label;
  final String wireValue;

  static PromptMode fromWire(String? raw) {
    for (final mode in PromptMode.values) {
      if (mode.wireValue == raw) return mode;
    }
    return PromptMode.auto;
  }
}

/// Bahasa prompt hasil.
enum PromptLanguage {
  indonesian('Bahasa Indonesia', 'id'),
  english('English', 'en');

  const PromptLanguage(this.label, this.wireValue);

  final String label;
  final String wireValue;

  PromptLanguage get opposite => this == PromptLanguage.indonesian
      ? PromptLanguage.english
      : PromptLanguage.indonesian;

  static PromptLanguage fromWire(String? raw) {
    for (final language in PromptLanguage.values) {
      if (language.wireValue == raw) return language;
    }
    return PromptLanguage.indonesian;
  }
}

/// Quick Actions pada Prompt Refiner.
enum RefineAction { sharpenRules, shorten, addFewShot, translate }

/// Peran pada riwayat percakapan API. Pesan terakhir WAJIB [user].
enum ChatRole { user, model }

final class ChatTurn {
  const ChatTurn(this.role, this.text);

  final ChatRole role;
  final String text;
}

/// Jawaban pengguna atas satu pertanyaan klarifikasi.
final class ClarifierAnswer {
  const ClarifierAnswer({required this.question, required this.answer});

  final String question;
  final String answer;
}
