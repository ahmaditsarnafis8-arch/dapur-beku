import 'package:flutter/material.dart';

/// Palet warna dari design token Stitch (tailwind.config "light-*").
abstract final class AppColors {
  static const primary = Color(0xFF00274E);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF0F3D6E);
  static const onPrimaryContainer = Color(0xFFD4E3FF);

  static const secondary = Color(0xFF006591);
  static const secondaryContainer = Color(0xFFE5F2FF);
  static const onSecondaryContainer = Color(0xFF004666);

  static const accent = Color(0xFF0EA5E9);

  static const success = Color(0xFF15803D);
  static const successContainer = Color(0xFFDCFCE7);
  static const onSuccessContainer = Color(0xFF14532D);

  static const warning = Color(0xFFB45309);
  static const warningContainer = Color(0xFFFEF3C7);
  static const onWarningContainer = Color(0xFF78350F);

  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);

  static const surface = Color(0xFFF9F9FE);
  static const surfaceLowest = Color(0xFFFFFFFF);
  static const surfaceLow = Color(0xFFF4F3F8);
  static const surfaceContainer = Color(0xFFEEEDF2);
  static const surfaceHigh = Color(0xFFE8E8EC);
  static const surfaceVariant = Color(0xFFDFE2ED);

  static const onSurface = Color(0xFF1A1C1F);
  static const onSurfaceVariant = Color(0xFF43474F);
  static const outline = Color(0xFF737780);
  static const outlineVariant = Color(0xFFC3C6D0);

  static const inverseSurface = Color(0xFF2F3034);
  static const onInverseSurface = Color(0xFFF1F0F5);
}
