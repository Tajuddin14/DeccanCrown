import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design system for Deccan Crown (permanent light mode).
/// All dark-mode branches have been removed.
class PremiumTheme {
  PremiumTheme._();

  // ── Background ──────────────────────────────────────────────────────────────
  /// Cool off-white page background — better contrast than pure cream.
  static const Color bg = Color(0xFFF7F8FC);

  /// Slightly warmer surface for subtle depth.
  static const Color bgSoft = Color(0xFFF0EDE8);

  /// Card / sheet surface (pure white for maximum contrast).
  static const Color surface = Color(0xFFFFFFFF);

  /// Elevated card e.g. section header chips.
  static const Color surfaceRaised = Color(0xFFFFF5EC);

  // ── Border ──────────────────────────────────────────────────────────────────
  static const Color border = Color(0xFFE8E3DC);

  // ── Text ────────────────────────────────────────────────────────────────────
  /// Near-black warm heading text — high contrast on light bg.
  static const Color text = Color(0xFF1A1008);

  /// Legible warm muted grey — meets WCAG AA on white.
  static const Color muted = Color(0xFF7A6A5A);

  // ── Brand / Accent ──────────────────────────────────────────────────────────
  static const Color accent = Color(0xFFFF7A18);
  static const Color accentStrong = Color(0xFFFF512F);
  static const Color accentSoft = Color(0xFFFFC48B);

  // ── Semantic ────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF13A163);
  static const Color danger = Color(0xFFD6455D);
  static const Color info = Color(0xFF4B9CFF);

  // ── Gradients ───────────────────────────────────────────────────────────────
  static const LinearGradient accentGradient = LinearGradient(
    colors: [accent, accentStrong],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Subtle warm-to-cool gradient for full-page backgrounds.
  static const LinearGradient pageBgGradient = LinearGradient(
    colors: [Color(0xFFF7F8FC), Color(0xFFFFF8F2)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Light card background gradient — creamy warm.
  static const LinearGradient cardWarmGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFFF1E5), Color(0xFFFFD8BB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Light hero banner gradient.
  static const LinearGradient heroBgGradient = LinearGradient(
    colors: [Color(0xFFFFF8F2), Color(0xFFFFE4D0), Color(0xFFFFFDFB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient shellGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFFF8F0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Shadows ─────────────────────────────────────────────────────────────────
  /// Standard card shadow — very subtle on light bg.
  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ];

  /// Accent-tinted shadow for hero areas.
  static List<BoxShadow> get heroShadow => const [
        BoxShadow(
          color: Color(0x18FF7A18),
          blurRadius: 36,
          offset: Offset(0, 18),
        ),
      ];

  /// Focused search bar glow.
  static List<BoxShadow> get searchFocusShadow => const [
        BoxShadow(
          color: Color(0x22FF7A18),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ];

  // ── Shimmer ─────────────────────────────────────────────────────────────────
  static const Color shimmerBase = Color(0xFFEDEBE8);
  static const Color shimmerHighlight = Color(0xFFF8F7F5);

  // ── Typography ──────────────────────────────────────────────────────────────
  static TextStyle titleStyle({
    double size = 18,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color ?? text,
    );
  }

  static TextStyle bodyStyle({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.5,
  }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color ?? muted,
      height: height,
    );
  }

  // ── Card Decoration ─────────────────────────────────────────────────────────
  static BoxDecoration cardDecoration({
    bool raised = false,
    BorderRadius? radius,
  }) {
    return BoxDecoration(
      color: raised ? surfaceRaised : surface,
      borderRadius: radius ?? BorderRadius.circular(24),
      border: Border.all(color: border),
      boxShadow: cardShadow,
    );
  }
}
