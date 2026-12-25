import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color bgDeep = Color(0xFF0A0F1D);
  static const Color bgSurface = Color(0xFF11182C);
  static const Color cardDark = Color(0xFF161E35);
  static const Color cardBorder = Color(0x28FFFFFF);
  static const Color textPrimary = Color(0xFFF5F7FF);
  static const Color textSecondary = Color(0xFF9AA4C4);
  static const Color textMuted = Color(0xFF6B7699);

  static const Color accentPink = Color(0xFFEC4899);
  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentCyan = Color(0xFF22D3EE);
  static const Color accentMint = Color(0xFF34D399);

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFEC4899), Color(0xFF9333EA), Color(0xFF6366F1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient activePillGradient = LinearGradient(
    colors: [Color(0xFFE94E9B), Color(0xFF8B5CF6)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: accentPink,
        secondary: accentPurple,
        surface: bgSurface,
      ),
      fontFamily: 'sans-serif',
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E2945),
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
