import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // ── Brand Colors ──────────────────────────────────────────────────────────
  static const Color primaryColor = Color(0xFF111215);   // near-black accent
  static const Color primaryLight = Color(0xFF9EA3AE);
  static const Color primaryDark  = Color(0xFF000000);
  static const Color accentColor  = Color(0xFF3A3D44);   // graphite
  static const Color accentLight  = Color(0xFFE4EEFF);   // pastel blue

  // Logo blue: splash, onboarding and the sign-in header only.
  static const Color brandBlue     = Color(0xFF2F6BFF);
  static const Color brandBlueDeep = Color(0xFF1A45B5);

  static const Color secondaryColor = Color(0xFF111215); // black CTA
  static const Color successColor   = Color(0xFF14B85C);
  static const Color warningColor   = Color(0xFFF59E0B);
  static const Color errorColor     = Color(0xFFEF4444);
  static const Color infoColor      = Color(0xFF3B82F6);

  // ── Neutrals ──────────────────────────────────────────────────────────────
  static const Color backgroundColor = Color(0xFFF2F3F5); // soft grey canvas
  static const Color surfaceColor    = Color(0xFFFFFFFF);
  static const Color cardColor       = Color(0xFFFFFFFF);
  static const Color textPrimary     = Color(0xFF111215);
  static const Color textSecondary   = Color(0xFF6B7080);
  static const Color textLight       = Color(0xFFB4B8C2);
  static const Color dividerColor    = Color(0xFFECEEF2);
  static const Color inputFill       = Color(0xFFF2F3F5);

  // ── Dark Mode ─────────────────────────────────────────────────────────────
  static const Color darkBackground = Color(0xFF110E22);
  static const Color darkSurface    = Color(0xFF1C1730);
  static const Color darkCard       = Color(0xFF261F42);
  static const Color darkDivider    = Color(0xFF2E2650);

  // ── Gradients ─────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A3D44), Color(0xFF1E2025), primaryColor],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3B78FF), Color(0xFF2F6BFF), Color(0xFF1A45B5)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentColor, primaryColor],
  );

  // Teal "action/confirm" gradient — Promofy's equivalent of the Rappi-style
  // green CTA: reserved for claim / redeem / confirm actions.
  static const LinearGradient actionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B2D33), Color(0xFF111215)],
  );

  // Violet kept as a secondary accent for the promo banner + avatar
  // (per the Stitch design: orange everywhere, violet on the banner/avatar).
  static const Color violetAccent = Color(0xFF1F55E0);
  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF3A3D45), Color(0xFF111215)],
  );

  static const LinearGradient cardHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryColor, primaryLight],
  );

  // ── Shadows ───────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: primaryColor.withOpacity(0.10),
          blurRadius: 24,
          spreadRadius: 0,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get navShadow => [
        BoxShadow(
          color: primaryColor.withOpacity(0.12),
          blurRadius: 32,
          offset: const Offset(0, -8),
        ),
      ];

  static List<BoxShadow> get floatingShadow => [
        BoxShadow(
          color: primaryColor.withOpacity(0.30),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  // ── Light Theme ───────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Jakarta',
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: primaryColor,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFDCE8FF),
        onPrimaryContainer: primaryDark,
        secondary: accentColor,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFEEF4FF),
        onSecondaryContainer: const Color(0xFF173A8F),
        tertiary: secondaryColor,
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFE6F7EE),
        onTertiaryContainer: const Color(0xFF004D3A),
        error: errorColor,
        onError: Colors.white,
        errorContainer: const Color(0xFFFFEEEE),
        onErrorContainer: const Color(0xFF7A0000),
        surface: surfaceColor,
        onSurface: textPrimary,
        surfaceContainerHighest: inputFill,
        onSurfaceVariant: textSecondary,
        outline: dividerColor,
        outlineVariant: const Color(0xFFE1E4EA),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: darkSurface,
        onInverseSurface: Colors.white,
        inversePrimary: primaryLight,
      ),
      scaffoldBackgroundColor: backgroundColor,

      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Jakarta',
          color: textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: textPrimary, size: 22),
      ),

      // Elevated Button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primaryColor.withOpacity(0.4),
          disabledForegroundColor: Colors.white60,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // Outlined Button
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          side: const BorderSide(color: primaryColor, width: 1.5),
          textStyle: const TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Text Button
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: const TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: errorColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        hintStyle: const TextStyle(
          fontFamily: 'Jakarta',
          color: textLight,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Jakarta',
          color: textSecondary,
          fontSize: 14,
        ),
        prefixIconColor: textLight,
        suffixIconColor: textLight,
        floatingLabelStyle: const TextStyle(
          fontFamily: 'Jakarta',
          color: primaryColor,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Card
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        selectedColor: primaryColor.withOpacity(0.15),
        labelStyle: const TextStyle(
          fontFamily: 'Jakarta',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: 'Jakarta',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: BorderSide.none,
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 0,
      ),

      // Bottom Sheet
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        elevation: 0,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: const TextStyle(
          fontFamily: 'Jakarta',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),

      // ListTile
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),

      // Text Theme
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Jakarta', fontSize: 54, fontWeight: FontWeight.w700, letterSpacing: -2.0, color: textPrimary),
        displayMedium: TextStyle(fontFamily: 'Jakarta', fontSize: 42, fontWeight: FontWeight.w700, letterSpacing: -1.5, color: textPrimary),
        displaySmall: TextStyle(fontFamily: 'Jakarta', fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1.1, color: textPrimary),
        headlineLarge: TextStyle(fontFamily: 'Jakarta', fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.9, color: textPrimary),
        headlineMedium: TextStyle(fontFamily: 'Jakarta', fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.7, color: textPrimary),
        headlineSmall: TextStyle(fontFamily: 'Jakarta', fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: textPrimary),
        titleLarge: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: textPrimary),
        titleMedium: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: textPrimary),
        titleSmall: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: -0.1, color: textPrimary),
        bodyLarge: TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w400, height: 1.5, color: textPrimary),
        bodyMedium: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w400, height: 1.5, color: textSecondary),
        bodySmall: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w500, color: textLight),
        labelLarge: TextStyle(fontFamily: 'Jakarta', fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary),
        labelMedium: TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w500, color: textSecondary),
        labelSmall: TextStyle(fontFamily: 'Jakarta', fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.2, color: textLight),
      ),

      // FAB
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return textLight;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryColor;
          return dividerColor;
        }),
      ),
    );
  }

  // ── Dark Theme ────────────────────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Jakarta',
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: primaryLight,
        onPrimary: Colors.white,
        primaryContainer: primaryDark,
        onPrimaryContainer: Colors.white,
        secondary: accentLight,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFF5C2200),
        onSecondaryContainer: accentLight,
        tertiary: secondaryColor,
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFF003D2E),
        onTertiaryContainer: secondaryColor,
        error: errorColor,
        onError: Colors.white,
        errorContainer: const Color(0xFF5A0000),
        onErrorContainer: errorColor,
        surface: darkSurface,
        onSurface: Colors.white,
        surfaceContainerHighest: darkCard,
        onSurfaceVariant: Colors.white70,
        outline: darkDivider,
        outlineVariant: darkCard,
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Colors.white,
        onInverseSurface: textPrimary,
        inversePrimary: primaryColor,
      ),
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarBrightness: Brightness.dark,
          statusBarIconBrightness: Brightness.light,
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Jakarta',
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        color: darkCard,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: primaryLight, width: 2),
        ),
        hintStyle: TextStyle(
          fontFamily: 'Jakarta',
          color: Colors.white.withOpacity(0.4),
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  // ── Utility: Category Colors ───────────────────────────────────────────────
  // Category accents stay in the Promofy blue family (no black/navy).
  static Color categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'restaurant':  return const Color(0xFF111215);
      case 'bar':         return const Color(0xFF2C2F36);
      case 'cafe':        return const Color(0xFF3A3D44);
      case 'food_truck':
      case 'food truck':  return const Color(0xFF1E2025);
      case 'bakery':      return const Color(0xFF4A4E57);
      default:            return primaryColor;
    }
  }

  static IconData categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'restaurant':  return Icons.restaurant_rounded;
      case 'bar':         return Icons.local_bar_rounded;
      case 'cafe':        return Icons.coffee_rounded;
      case 'food truck':  return Icons.delivery_dining_rounded;
      case 'bakery':      return Icons.cake_rounded;
      case 'pizza':       return Icons.local_pizza_rounded;
      case 'sushi':       return Icons.set_meal_rounded;
      case 'fast food':   return Icons.fastfood_rounded;
      default:            return Icons.storefront_rounded;
    }
  }
}
