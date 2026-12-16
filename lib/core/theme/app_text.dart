import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tipografi Stitch: DM Sans (judul), Hanken Grotesk (isi), DM Mono (angka).
abstract final class AppText {
  static TextStyle displayMobile({Color color = AppColors.primary}) =>
      GoogleFonts.dmSans(
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle headlineMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.dmSans(
        fontSize: 20,
        height: 26 / 20,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle titleMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.dmSans(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle bodyLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.hankenGrotesk(fontSize: 16, height: 24 / 16, color: color);

  static TextStyle bodyMd({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.hankenGrotesk(fontSize: 14, height: 20 / 14, color: color);

  static TextStyle labelLg({Color color = AppColors.onSurface}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelMd({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelSm({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle monoMd({
    Color color = AppColors.onSurfaceVariant,
    FontWeight weight = FontWeight.w500,
    double size = 13,
  }) => GoogleFonts.dmMono(
    fontSize: size,
    height: 18 / 13,
    fontWeight: weight,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
