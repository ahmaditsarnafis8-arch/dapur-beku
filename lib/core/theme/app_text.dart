import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palette.dart';

/// Tipografi Stitch: DM Sans (judul), Hanken Grotesk (isi), DM Mono (angka).
abstract final class AppText {
  static TextStyle displayMobile(BuildContext context, {Color? color}) =>
      displayMobileStyle(color ?? context.palette.primary);

  static TextStyle displayMobileStyle(Color color) => GoogleFonts.dmSans(
    fontSize: 28,
    height: 34 / 28,
    letterSpacing: -0.25,
    fontWeight: FontWeight.w700,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle headlineMd(BuildContext context, {Color? color}) =>
      headlineMdStyle(color ?? context.palette.onSurface);

  static TextStyle headlineMdStyle(Color color) => GoogleFonts.dmSans(
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w700,
    color: color,
  );

  static TextStyle titleMd(BuildContext context, {Color? color}) =>
      titleMdStyle(color ?? context.palette.onSurface);

  static TextStyle titleMdStyle(Color color) => GoogleFonts.dmSans(
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle bodyLg(BuildContext context, {Color? color}) =>
      bodyLgStyle(color ?? context.palette.onSurface);

  static TextStyle bodyLgStyle(Color color) =>
      GoogleFonts.hankenGrotesk(fontSize: 16, height: 24 / 16, color: color);

  static TextStyle bodyMd(BuildContext context, {Color? color}) =>
      bodyMdStyle(color ?? context.palette.onSurfaceVariant);

  static TextStyle bodyMdStyle(Color color) =>
      GoogleFonts.hankenGrotesk(fontSize: 14, height: 20 / 14, color: color);

  static TextStyle labelLg(BuildContext context, {Color? color}) =>
      labelLgStyle(color ?? context.palette.onSurface);

  static TextStyle labelLgStyle(Color color) => GoogleFonts.hankenGrotesk(
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle labelMd(BuildContext context, {Color? color}) =>
      labelMdStyle(color ?? context.palette.onSurfaceVariant);

  static TextStyle labelMdStyle(Color color) => GoogleFonts.hankenGrotesk(
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle labelSm(BuildContext context, {Color? color}) =>
      labelSmStyle(color ?? context.palette.onSurfaceVariant);

  static TextStyle labelSmStyle(Color color) => GoogleFonts.hankenGrotesk(
    fontSize: 11,
    height: 14 / 11,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w500,
    color: color,
  );

  static TextStyle monoMd(
    BuildContext context, {
    Color? color,
    FontWeight weight = FontWeight.w500,
    double size = 13,
  }) => monoMdStyle(
    color ?? context.palette.onSurfaceVariant,
    weight: weight,
    size: size,
  );

  static TextStyle monoMdStyle(
    Color color, {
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
