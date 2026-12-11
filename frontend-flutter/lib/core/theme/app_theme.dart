import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  static const Color primaryNavy = Color(0xFF0F2A44);
  static const Color accentAmber = Color(0xFFE67E22);
  static const Color surfaceLight = Color(0xFFF6F8FA);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryNavy,
      secondary: accentAmber,
      surface: surfaceLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceLight,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
