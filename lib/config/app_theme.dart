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
/// Font: Manrope for everything — crisp and compact, with very clear digits for busy queue lists.
///   Headings  — Manrope ExtraBold, slightly tight  (AppTheme.serif, kept for its call sites)
///   Body text — Manrope                             (AppTheme.sans and the app default)
///   Numbers   — Manrope Bold, tabular figures       (AppTheme.mono: tokens, counts, wait times)
class AppTheme {
  // ── Color tokens (same palette as the Cafe Queue website) ──────────────────
  // Espresso #22150E · Roast #985A1C · Caramel #D08A3F · Latte #EAD9C4 · Cream #FBF7F1
  static const Color cream      = Color(0xFFFBF7F1); // Cream — page background
  static const Color creamShade = Color(0xFFF4E7D8); // light latte — soft panels, icon boxes
  static const Color latte      = Color(0xFFEAD9C4); // Latte — borders, dividers
  static const Color brown      = Color(0xFF985A1C); // Roast — buttons, links, active states
  static const Color brownDark  = Color(0xFF22150E); // Espresso — headings, main text, dark bars
  static const Color amber      = Color(0xFFD08A3F); // Caramel — highlights, accents
  static const Color textBody   = Color(0xFF5A4637); // body text
  static const Color textMuted  = Color(0xFF6E5A4B); // captions, secondary text
  static const Color success    = Color(0xFF2F7D4F);
  static const Color error      = Color(0xFFC62828);

  /// Backward-compat alias.
  static const Color brownLite = creamShade;

  /// Dark espresso header (top bars, Dashboard and Profile headers), as on the website's dark buttons.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A2418), Color(0xFF1C110B)],
  );

  // ── Layout tokens ──────────────────────────────────────────────────────────
  /// Minimum height of the big brown header on the Dashboard and Profile tabs (below the status
  /// bar), so both tabs line up when switching between them. Taller content still fits.
  static const double tabHeaderMinHeight = 162;

  // ── Font family refs ───────────────────────────────────────────────────────
  static String get _manrope => GoogleFonts.manrope().fontFamily!;

  /// Headings read best a touch tighter in Manrope.
  static const double _headingLetterSpacing = -0.2;

  // ── Typography helpers ──────────────────────────────────────────────────────

  /// Headings — screen titles, brand wordmarks, section titles (Manrope ExtraBold).
  /// The name is kept from the earlier serif font so its call sites stay the same.
  static TextStyle serif(
    double size, {
    FontWeight weight       = FontWeight.w800,
    Color color             = brownDark,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.manrope(
        fontSize:      size,
        fontWeight:    weight,
        color:         color,
        letterSpacing: letterSpacing ?? _headingLetterSpacing,
        height:        height,
      );

  /// Numbers — queue tokens, stat counts, wait times, ticket IDs (Manrope Bold, tabular figures
  /// so digits line up and do not jump when they change).
  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color       = brownDark,
  }) =>
      GoogleFonts.manrope(
        fontSize:     size,
        fontWeight:   weight,
        color:        color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Body text — explicit use when you need to set the body font on a widget.
  static TextStyle sans(
    double size, {
    FontWeight weight     = FontWeight.w400,
    Color color           = brownDark,
    double? letterSpacing,
  }) =>
      GoogleFonts.manrope(
        fontSize:      size,
        fontWeight:    weight,
        color:         color,
        letterSpacing: letterSpacing,
      );

  // ── Theme ──────────────────────────────────────────────────────────────────

  /// Built once (about 20 font styles); after editing the theme, hot restart instead of hot reload.
  static final ThemeData theme = _buildTheme();

  static ThemeData _buildTheme() {
    // Manrope as the global default font — every widget that does not
    // explicitly set a fontFamily inherits this automatically.
    final base = ThemeData(
      useMaterial3: true,
      fontFamily:   _manrope,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brown,
        primary:   brown,
        secondary: amber,
        surface:   Colors.white,
        error:     error,
      ),
      scaffoldBackgroundColor: cream,
    );

    // Manrope everywhere; display and headline styles use ExtraBold, slightly tight.
    final textTheme = GoogleFonts.manropeTextTheme(base.textTheme).copyWith(
      displayLarge:  GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, letterSpacing: _headingLetterSpacing),
      displayMedium: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, letterSpacing: _headingLetterSpacing),
      displaySmall:  GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, letterSpacing: _headingLetterSpacing),
      headlineLarge: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, letterSpacing: _headingLetterSpacing),
      headlineMedium:GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, letterSpacing: _headingLetterSpacing),
      headlineSmall: GoogleFonts.manrope(fontWeight: FontWeight.w700, color: brownDark, letterSpacing: _headingLetterSpacing),
      titleLarge:    GoogleFonts.manrope(fontWeight: FontWeight.w800, color: brownDark, fontSize: 20, letterSpacing: _headingLetterSpacing),
    );

    return base.copyWith(
      textTheme: textTheme,

      // ── AppBar ─────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: brownDark,
        foregroundColor: cream,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.manrope(
          color:         cream,
          fontSize:      19,
          fontWeight:    FontWeight.w800,
          letterSpacing: _headingLetterSpacing,
        ),
        iconTheme:        const IconThemeData(color: cream),
        actionsIconTheme: const IconThemeData(color: cream),
      ),

      // ── Buttons ────────────────────────────────────────────────────────────
      // Manrope inherited from fontFamily; we just set weight + spacing.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brown,
          foregroundColor: Colors.white,
          minimumSize:     const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: TextStyle(
            fontFamily:    _manrope,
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
            fontFamily:    _manrope,
            fontSize:      15,
            fontWeight:    FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: TextStyle(
            fontFamily:    _manrope,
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
          fontFamily: _manrope,
          color:      brown.withValues(alpha: 0.4),
          fontSize:   14,
        ),
        labelStyle: TextStyle(
          fontFamily: _manrope,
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
          fontFamily: _manrope,
          fontSize:   12,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      // ── Bottom nav ─────────────────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:  Colors.white,
        // No pill behind the active tab; its filled icon and bold brown label mark it.
        indicatorColor:   Colors.transparent,
        // GoogleFonts.manrope loads the exact weight; a plain fontFamily only has the regular one.
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.manrope(
              fontSize:   11,
              fontWeight: FontWeight.w700,
              color:      brown,
            );
          }
          return GoogleFonts.manrope(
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
        contentTextStyle: TextStyle(fontFamily: _manrope, fontSize: 14),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.manrope(
          fontSize:      18,
          fontWeight:    FontWeight.w800,
          color:         brownDark,
          letterSpacing: _headingLetterSpacing,
        ),
        contentTextStyle: TextStyle(
          fontFamily: _manrope,
          fontSize:   14,
          color:      brownDark.withValues(alpha: 0.75),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: brown),
    );
  }
}
