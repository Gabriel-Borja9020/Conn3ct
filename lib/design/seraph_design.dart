import 'package:material_ui/material_ui.dart';

abstract final class SeraphDesign {
  static const ink = Color(0xff12304a);
  static const ocean = Color(0xff176878);
  static const aqua = Color(0xff79dfcf);
  static const paper = Color(0xfff2f7f7);
  static const line = Color(0xffcedfe1);
  static const muted = Color(0xff47616c);

  static ThemeData theme() {
    final colors =
        ColorScheme.fromSeed(
          seedColor: ocean,
          brightness: Brightness.light,
        ).copyWith(
          primary: ocean,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xffc2ebe4),
          onPrimaryContainer: ink,
          surface: Colors.white,
          onSurface: ink,
          outline: const Color(0xff718991),
          outlineVariant: line,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: paper,
    );
    final type = base.textTheme;
    return base.copyWith(
      textTheme: type.copyWith(
        displaySmall: type.displaySmall?.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.8,
        ),
        headlineMedium: type.headlineMedium?.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        headlineSmall: type.headlineSmall?.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: type.titleLarge?.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        bodyLarge: type.bodyLarge?.copyWith(color: muted, height: 1.45),
        bodyMedium: type.bodyMedium?.copyWith(color: muted, height: 1.4),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: line),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
    );
  }
}
