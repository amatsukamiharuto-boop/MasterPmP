import 'package:flutter/material.dart';

/// Tema MasterPmP: palet "kertas hangat + teal" (terang) dan "tinta gelap" (gelap).
abstract final class AppTheme {
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0B6B5F),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFBDEBE2),
    onPrimaryContainer: Color(0xFF00201C),
    secondary: Color(0xFFB45309),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFDDB8),
    onSecondaryContainer: Color(0xFF2C1600),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFBF9F4),
    onSurface: Color(0xFF1D1B16),
    onSurfaceVariant: Color(0xFF4A473E),
    surfaceContainerHighest: Color(0xFFEDE8DC),
    outline: Color(0xFF857F72),
    outlineVariant: Color(0xFFD8D2C3),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF5ED3C0),
    onPrimary: Color(0xFF00382F),
    primaryContainer: Color(0xFF00504A),
    onPrimaryContainer: Color(0xFFBDEBE2),
    secondary: Color(0xFFFFB86B),
    onSecondary: Color(0xFF4A2800),
    secondaryContainer: Color(0xFF6A3C00),
    onSecondaryContainer: Color(0xFFFFDDB8),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    surface: Color(0xFF15140F),
    onSurface: Color(0xFFE8E2D4),
    onSurfaceVariant: Color(0xFFCBC5B6),
    surfaceContainerHighest: Color(0xFF2B2A23),
    outline: Color(0xFF9A9486),
    outlineVariant: Color(0xFF48453B),
  );

  static ThemeData light() => _build(_lightScheme);

  static ThemeData dark() => _build(_darkScheme);

  static ThemeData _build(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      dividerColor: scheme.outlineVariant,
    );
  }

  /// Gaya monospace untuk pratinjau prompt dan editor blok.
  static TextStyle mono(BuildContext context, {double size = 13}) {
    return TextStyle(
      fontFamily: 'Consolas',
      fontFamilyFallback: const <String>[
        'Menlo',
        'Roboto Mono',
        'Courier New',
        'monospace',
      ],
      fontSize: size,
      height: 1.45,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  /// Dekorasi field seragam (tanpa bergantung pada InputDecorationTheme).
  static InputDecoration fieldDecoration(
    BuildContext context, {
    String? label,
    String? hint,
    String? helper,
    Widget? suffixIcon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: scheme.surface,
      isDense: true,
      border: border(scheme.outlineVariant, 1),
      enabledBorder: border(scheme.outlineVariant, 1),
      focusedBorder: border(scheme.primary, 2),
    );
  }
}
