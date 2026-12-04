import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// QueueEasy design tokens ("Copper Espresso").
///
/// The older names (cream, brown, brownDark…) are kept so every screen picks up the new palette;
/// new code can use the design names (ink, body, muted, sand, border, accentSoft, darkSurface).
///
/// Font: Manrope everywhere (400–800); numbers use tabular figures.
class AppTheme {
  // ── Core palette ───────────────────────────────────────────────────────────
  static const Color cream       = Color(0xFFFAF6F0); // bgPage — page background (oat)
  static const Color creamShade  = Color(0xFFF2E9DE); // sand — inputs, icon tiles, cream buttons
  static const Color latte       = Color(0xFFE6D9CA); // border — every hairline
  static const Color brown       = Color(0xFFB85D28); // primary (copper) — buttons, links, active
  static const Color brownHover  = Color(0xFF9C4B1D); // primary pressed
  static const Color brownDark   = Color(0xFF1B1310); // bgDark / ink — hero, nav, main text
  static const Color darkSurface = Color(0xFF2A1E19); // surfaces on dark
  static const Color amber       = Color(0xFFE2954B); // accent (caramel) — highlights, FAB
  static const Color accentSoft  = Color(0xFFFBEAD6); // soft caramel tiles, selected items
  static const Color textBody    = Color(0xFF57453A); // body text
  static const Color textMuted   = Color(0xFF968478); // captions, icons
  static const Color success     = Color(0xFF15803D);
  static const Color error       = Color(0xFFDC2626);

  // Design names (same values).
  static const Color ink    = brownDark;
  static const Color body   = textBody;
  static const Color muted  = textMuted;
  static const Color sand   = creamShade;
  static const Color border = latte;

  /// Inactive bottom-menu icon and label.
  static const Color navInactive = Color(0xFFA8A29E);

  /// Backward-compat alias.
  static const Color brownLite = creamShade;

  /// Dark hero (Dashboard, Profile): flat espresso in this design.
  static const LinearGradient headerGradient = LinearGradient(colors: [brownDark, brownDark]);

  // ── Status colours (fixed, not themed) ─────────────────────────────────────
  static const Color blueBg = Color(0xFFDBEAFE), blue = Color(0xFF2563EB), blueText = Color(0xFF1D4ED8);
  static const Color greenBg = Color(0xFFDCFCE7), green = Color(0xFF15803D);
  static const Color amberBg = Color(0xFFFEF3C7), amberText = Color(0xFFB45309), amberNumber = Color(0xFFD97706);
  static const Color redBg = Color(0xFFFEE2E2), redSoft = Color(0xFFFEF2F2), red = Color(0xFFDC2626), redText = Color(0xFFB91C1C);
  static const Color violetBg = Color(0xFFEDE9FE), violet = Color(0xFF7C3AED), violetText = Color(0xFF6D28D9);

  // ── Geometry ───────────────────────────────────────────────────────────────
  static const double cardRadius   = 22;
  static const double buttonRadius = 14;
  static const double heroRadius   = 28;

  // ── Shadows ────────────────────────────────────────────────────────────────
  /// Soft card shadow (0 4 14 -6 rgba(15,23,42,.06)).
  static const List<BoxShadow> cardShadow = [
    BoxShadow(offset: Offset(0, 4), blurRadius: 14, spreadRadius: -6, color: Color(0x0F0F172A)),
  ];

  /// Raised card shadow (0 8 24 -10 rgba(27,19,16,.08)).
  static const List<BoxShadow> raisedShadow = [
    BoxShadow(offset: Offset(0, 8), blurRadius: 24, spreadRadius: -10, color: Color(0x141B1310)),
  ];

  /// The standard white card: radius 22, 1px border, soft shadow.
  static BoxDecoration card({Color color = Colors.white, List<BoxShadow>? shadow = cardShadow, double radius = cardRadius}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: shadow,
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
        // tracking-tight (-0.025em) as in the design
        letterSpacing: letterSpacing ?? size * -0.025,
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

    final r14 = BorderRadius.circular(buttonRadius);
    OutlineInputBorder outline(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: r14, borderSide: BorderSide(color: c, width: w));

    return base.copyWith(
      textTheme: textTheme,

      // ── Header (design PageHeader): oat background, ink title, hairline below ──
      appBarTheme: AppBarTheme(
        backgroundColor: cream.withValues(alpha: 0.96),
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: border)),
        titleTextStyle: GoogleFonts.manrope(
          color: ink, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        iconTheme:        const IconThemeData(color: ink),
        actionsIconTheme: const IconThemeData(color: ink),
      ),

      // ── Buttons: primary copper (h50, radius 14), secondary white with border ──
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brown,
          foregroundColor: Colors.white,
          disabledBackgroundColor: brown.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: r14),
          elevation: 0,
          shadowColor: const Color(0x591B1310),
          textStyle: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brown,
          backgroundColor: Colors.white,
          side: const BorderSide(color: border),
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: r14),
          textStyle: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brown,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),

      // ── Inputs: sand fill, 14 radius, hairline border, no focus ring ──────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: sand,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: outline(border),
        enabledBorder: outline(border),
        focusedBorder: outline(brown.withValues(alpha: 0.45)),
        errorBorder: outline(error),
        focusedErrorBorder: outline(error),
        hintStyle: GoogleFonts.manrope(color: muted, fontSize: 14, fontWeight: FontWeight.w500),
        labelStyle: GoogleFonts.manrope(color: body, fontSize: 14),
        prefixIconColor: muted,
        suffixIconColor: muted,
        errorStyle: GoogleFonts.manrope(color: error, fontSize: 12, fontWeight: FontWeight.w500),
      ),

      // ── Cards ──────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: border),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),

      // ── Chips (filter pills) ───────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: brown,
        side: const BorderSide(color: border),
        labelStyle: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w700, color: body),
        shape: const StadiumBorder(),
      ),

      // ── Switch (design toggle: copper on, border-colour off, white thumb) ────
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? brown : border),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      // ── Slider (6px track, copper thumb with white ring) ─────────────────────
      sliderTheme: const SliderThemeData(
        trackHeight: 6,
        activeTrackColor: brown,
        inactiveTrackColor: border,
        thumbColor: brown,
        overlayColor: Color(0x1FB85D28),
      ),

      // ── Misc ───────────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(color: border, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brownDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentTextStyle: GoogleFonts.manrope(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: border),
        ),
        titleTextStyle: GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w800, color: ink),
        contentTextStyle: GoogleFonts.manrope(fontSize: 13, color: body, height: 1.6),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: brown),
    );
  }
}
