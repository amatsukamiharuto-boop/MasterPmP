import '../../data/models/prompt_schema.dart';

/// Label tampilan untuk kategori hasil deteksi router.
String categoryLabel(PromptCategory category) {
  switch (category) {
    case PromptCategory.coding:
      return 'AI Coding / PRD';
    case PromptCategory.bot:
      return 'Bot / System Instruction';
    case PromptCategory.creative:
      return 'Creative Writing';
    case PromptCategory.image:
      return 'Image Generation';
    case PromptCategory.general:
      return 'Umum';
  }
}
