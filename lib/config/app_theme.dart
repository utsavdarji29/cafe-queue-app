import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens
///
/// Warm Cream    #FAF8F5 — primary canvas & card backgrounds
/// Deep Charcoal #2D2420 — headings + high-contrast body text
/// Cafe Brown    #6F4E37 — AppBar, buttons, interactive brand elements
/// Accent Amber  #E8A045 — highlights, status indicators, logo dot
/// Earthy Tan    #F5EDE6 — secondary panels, splash background, borders
///
/// Font pairing (premium specialty-cafe):
///   Playfair Display — headings, brand wordmarks, screen titles
///   DM Sans          — default for ALL body text, buttons, labels, inputs
///   JetBrains Mono   — queue numbers, stat counts, wait times, IDs
class AppTheme {
  // ── Color tokens ───────────────────────────────────────────────────────────
  static const Color cream      = Color(0xFFFAF8F5);
  static const Color creamShade = Color(0xFFF5EDE6);
  static const Color brown      = Color(0xFF6F4E37);
  static const Color brownDark  = Color(0xFF2D2420);
  static const Color amber      = Color(0xFFE8A045);
  static const Color success    = Color(0xFF2E7D32);
  static const Color error      = Color(0xFFC62828);

  /// Backward-compat alias.
  static const Color brownLite = creamShade;

  // ── Font family refs ───────────────────────────────────────────────────────
  static String get _dmSans => GoogleFonts.dmSans().fontFamily!;

  // ── Typography helpers ──────────────────────────────────────────────────────

  /// Playfair Display — screen headings, brand wordmarks, section titles.
  static TextStyle serif(
    double size, {
    FontWeight weight       = FontWeight.w700,
    Color color             = brownDark,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.playfairDisplay(
        fontSize:      size,
        fontWeight:    weight,
        color:         color,
        letterSpacing: letterSpacing,
        height:        height,
      );

  /// JetBrains Mono — queue numbers, stat counts, wait times, ticket IDs.
  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color       = brownDark,
  }) =>
      GoogleFonts.jetBrainsMono(
        fontSize:   size,
        fontWeight: weight,
        color:      color,
      );

  /// DM Sans — explicit use when you need to override another font back to body.
  static TextStyle sans(
    double size, {
    FontWeight weight     = FontWeight.w400,
    Color color           = brownDark,
    double? letterSpacing,
  }) =>
      GoogleFonts.dmSans(
        fontSize:      size,
        fontWeight:    weight,
        color:         color,
        letterSpacing: letterSpacing,
      );

  // ── Theme ──────────────────────────────────────────────────────────────────

  static ThemeData get theme {
    // DM Sans as the global default font — every widget that does not
    // explicitly set a fontFamily inherits this automatically.
    final base = ThemeData(
      useMaterial3: true,
      fontFamily:   _dmSans,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brown,
        primary:   brown,
        secondary: amber,
        surface:   Colors.white,
        error:     error,
      ),
      scaffoldBackgroundColor: cream,
    );

    // Merge textTheme: DM Sans for body/labels, Playfair Display for display/headlines.
    final textTheme = GoogleFonts.dmSansTextTheme(base.textTheme).copyWith(
      displayLarge:  GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark),
      displayMedium: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark),
      displaySmall:  GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark),
      headlineLarge: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark),
      headlineMedium:GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark),
      headlineSmall: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w600, color: brownDark),
      titleLarge:    GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, color: brownDark, fontSize: 20),
    );

    return base.copyWith(
      textTheme: textTheme,

      // ── AppBar ─────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: brown,
        foregroundColor: cream,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.playfairDisplay(
          color:      cream,
          fontSize:   19,
          fontWeight: FontWeight.w700,
        ),
        iconTheme:        const IconThemeData(color: cream),
        actionsIconTheme: const IconThemeData(color: cream),
      ),

      // ── Buttons ────────────────────────────────────────────────────────────
      // DM Sans inherited from fontFamily; we just set weight + spacing.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brown,
          foregroundColor: Colors.white,
          minimumSize:     const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: TextStyle(
            fontFamily:    _dmSans,
            fontSize:      15,
            fontWeight:    FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brown,
          side:            const BorderSide(color: Color(0xFFCDB89E), width: 1.5),
          minimumSize:     const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: TextStyle(
            fontFamily:    _dmSans,
            fontSize:      15,
            fontWeight:    FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: TextStyle(
            fontFamily:    _dmSans,
            fontSize:      14,
            fontWeight:    FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      // ── Inputs ─────────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled:      true,
        fillColor:   Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE0D5CC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE0D5CC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: brown, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontFamily: _dmSans,
          color:      brown.withValues(alpha: 0.4),
          fontSize:   14,
        ),
        labelStyle: TextStyle(
          fontFamily: _dmSans,
          color:      const Color(0xFF8A6650),
          fontSize:   14,
        ),
      ),

      // ── Cards ──────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFEDE0D4), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),

      // ── Chips ──────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor:   creamShade,
        side: const BorderSide(color: Color(0xFFE0D5CC)),
        labelStyle: TextStyle(
          fontFamily: _dmSans,
          fontSize:   12,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      // ── Bottom nav ─────────────────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:  Colors.white,
        indicatorColor:   creamShade,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontFamily: _dmSans,
              fontSize:   11,
              fontWeight: FontWeight.w700,
              color:      brown,
            );
          }
          return TextStyle(
            fontFamily: _dmSans,
            fontSize:   11,
            fontWeight: FontWeight.w500,
            color:      brown.withValues(alpha: 0.55),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: brown, size: 22);
          }
          return IconThemeData(color: brown.withValues(alpha: 0.5), size: 22);
        }),
      ),

      // ── Misc ───────────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(color: Color(0xFFEDE0D4), space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        contentTextStyle: TextStyle(fontFamily: _dmSans, fontSize: 14),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.playfairDisplay(
          fontSize:   18,
          fontWeight: FontWeight.w700,
          color:      brownDark,
        ),
        contentTextStyle: TextStyle(
          fontFamily: _dmSans,
          fontSize:   14,
          color:      brownDark.withValues(alpha: 0.75),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: brown),
    );
  }
}
