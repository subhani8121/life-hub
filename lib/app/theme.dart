import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _seedColor = Color(0xFF0E7490);
const _accentColor = Color(0xFFF97316);
const _lightScaffold = Color(0xFFF3F8FB);
const _darkScaffold = Color(0xFF071018);

ThemeData _buildTheme(Brightness brightness) {
  final bool isLight = brightness == Brightness.light;
  final ColorScheme seeded = ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: brightness,
  );
  final ColorScheme scheme = seeded.copyWith(
    secondary: _accentColor,
    tertiary: isLight ? const Color(0xFF16A34A) : const Color(0xFF34D399),
    surface: isLight ? const Color(0xFFF8FCFE) : const Color(0xFF0D1721),
    surfaceContainerHighest: isLight
        ? const Color(0xFFE4EDF3)
        : const Color(0xFF22303D),
    outlineVariant: isLight ? const Color(0xFFD2DEE8) : const Color(0xFF304253),
  );

  final TextTheme baseTextTheme = GoogleFonts.manropeTextTheme(
    ThemeData(brightness: brightness).textTheme,
  );
  final TextTheme textTheme = baseTextTheme.copyWith(
    headlineSmall: GoogleFonts.spaceGrotesk(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
      letterSpacing: -0.4,
    ),
    titleLarge: GoogleFonts.spaceGrotesk(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
      letterSpacing: -0.2,
    ),
    titleMedium: GoogleFonts.spaceGrotesk(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
      letterSpacing: -0.1,
    ),
    bodyLarge: GoogleFonts.manrope(
      fontSize: 16,
      height: 1.25,
      color: scheme.onSurface,
    ),
    bodyMedium: GoogleFonts.manrope(
      fontSize: 14,
      height: 1.25,
      color: scheme.onSurface,
    ),
    bodySmall: GoogleFonts.manrope(
      fontSize: 12,
      height: 1.2,
      color: scheme.onSurfaceVariant,
    ),
    labelMedium: GoogleFonts.manrope(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: isLight ? _lightScaffold : _darkScaffold,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface.withValues(alpha: isLight ? 0.92 : 0.90),
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isLight ? 0.7 : 0.45),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface.withValues(alpha: 0.92),
      elevation: 0,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final bool selected = states.contains(WidgetState.selected);
        return textTheme.labelMedium?.copyWith(
          color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        );
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      extendedTextStyle: textTheme.labelMedium?.copyWith(
        color: scheme.onPrimary,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(
        alpha: isLight ? 0.55 : 0.35,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.4),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      side: BorderSide(color: scheme.outlineVariant),
      selectedColor: scheme.secondaryContainer,
      backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
      labelStyle: textTheme.labelMedium ?? const TextStyle(),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.surfaceContainerHighest,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

final ThemeData lightTheme = _buildTheme(Brightness.light);
final ThemeData darkTheme = _buildTheme(Brightness.dark);
