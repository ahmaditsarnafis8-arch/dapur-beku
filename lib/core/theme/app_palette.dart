import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Token warna adaptif terang & gelap untuk seluruh aplikasi Dapur Beku.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.accent,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.surfaceLowest,
    required this.surfaceLow,
    required this.surfaceContainer,
    required this.surfaceHigh,
    required this.surfaceVariant,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.headerBg,
    required this.headerControlBg,
    required this.headerOn,
    required this.headerOnMuted,
    required this.navGlassStart,
    required this.navGlassEnd,
    required this.navBorder,
    required this.navShadow,
    required this.navIndicatorTop,
    required this.navIndicatorBottom,
    required this.navIndicatorBorder,
    required this.navIndicatorGlow,
    required this.navIconActive,
    required this.orbShadow,
    required this.orbGradientStart,
    required this.orbGradientEnd,
    required this.orbRing,
    required this.orbHalo,
    required this.loginHeaderStart,
    required this.loginHeaderEnd,
    required this.loginHeaderGlow,
    required this.loginCardTop,
    required this.loginCardBottom,
    required this.loginCardBorder,
    required this.loginCardShadow,
    required this.aiBadgeNeutralBg,
    required this.aiBadgeNeutralHighlight,
    required this.aiBadgeNeutralFg,
    required this.aiBadgeYellowBg,
    required this.aiBadgeYellowHighlight,
    required this.aiBadgeYellowFg,
    required this.aiBadgeRedBg,
    required this.aiBadgeRedHighlight,
    required this.aiBadgeRedFg,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;

  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  final Color accent;

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;

  final Color surface;
  final Color surfaceLowest;
  final Color surfaceLow;
  final Color surfaceContainer;
  final Color surfaceHigh;
  final Color surfaceVariant;

  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  final Color inverseSurface;
  final Color onInverseSurface;

  final Color headerBg;
  final Color headerControlBg;
  final Color headerOn;
  final Color headerOnMuted;

  final Color navGlassStart;
  final Color navGlassEnd;
  final Color navBorder;
  final Color navShadow;
  final Color navIndicatorTop;
  final Color navIndicatorBottom;
  final Color navIndicatorBorder;
  final Color navIndicatorGlow;
  final Color navIconActive;

  final Color orbShadow;
  final Color orbGradientStart;
  final Color orbGradientEnd;
  final Color orbRing;
  final Color orbHalo;
  final Color loginHeaderStart;
  final Color loginHeaderEnd;
  final Color loginHeaderGlow;
  final Color loginCardTop;
  final Color loginCardBottom;
  final Color loginCardBorder;
  final Color loginCardShadow;

  final Color aiBadgeNeutralBg;
  final Color aiBadgeNeutralHighlight;
  final Color aiBadgeNeutralFg;
  final Color aiBadgeYellowBg;
  final Color aiBadgeYellowHighlight;
  final Color aiBadgeYellowFg;
  final Color aiBadgeRedBg;
  final Color aiBadgeRedHighlight;
  final Color aiBadgeRedFg;

  static const light = AppPalette(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.secondary,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    accent: AppColors.accent,
    success: AppColors.success,
    successContainer: AppColors.successContainer,
    onSuccessContainer: AppColors.onSuccessContainer,
    warning: AppColors.warning,
    warningContainer: AppColors.warningContainer,
    onWarningContainer: AppColors.onWarningContainer,
    error: AppColors.error,
    onError: Color(0xFFFFFFFF),
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    surfaceLowest: AppColors.surfaceLowest,
    surfaceLow: AppColors.surfaceLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceHigh: AppColors.surfaceHigh,
    surfaceVariant: AppColors.surfaceVariant,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    inverseSurface: AppColors.inverseSurface,
    onInverseSurface: AppColors.onInverseSurface,
    headerBg: Color(0xFF0F3D6E),
    headerControlBg: Color(0xFF00274E),
    headerOn: Color(0xFFFFFFFF),
    headerOnMuted: Color(0xFFD4E3FF),
    navGlassStart: Color.fromRGBO(255, 255, 255, 0.82),
    navGlassEnd: Color.fromRGBO(0xE3, 0xEE, 0xFF, 0.74),
    navBorder: Color.fromRGBO(255, 255, 255, 0.70),
    navShadow: Color.fromRGBO(0x00, 0x27, 0x4E, 0.14),
    navIndicatorTop: Color(0xFFD6EAFF),
    navIndicatorBottom: Color(0xFFA8D3FF),
    navIndicatorBorder: Color.fromRGBO(255, 255, 255, 0.60),
    navIndicatorGlow: Color.fromRGBO(0x0E, 0xA5, 0xE9, 0.25),
    navIconActive: Color(0xFF0F3D6E),
    orbShadow: Color.fromRGBO(0x00, 0x27, 0x4E, 0.35),
    orbGradientStart: Color(0xFF0F3D6E),
    orbGradientEnd: Color(0xFF1E88D0),
    orbRing: Color.fromRGBO(255, 255, 255, 0.25),
    orbHalo: Color.fromRGBO(0x0E, 0xA5, 0xE9, 0.35),
    loginHeaderStart: Color(0xFF0D3363),
    loginHeaderEnd: Color(0xFF14487F),
    loginHeaderGlow: Color.fromRGBO(255, 255, 255, 0.07),
    loginCardTop: Color(0xFFD3E0F3),
    loginCardBottom: Color(0xFFF3F8FF),
    loginCardBorder: Color.fromRGBO(255, 255, 255, 0.90),
    loginCardShadow: Color.fromRGBO(0x00, 0x27, 0x4E, 0.10),
    aiBadgeNeutralBg: Color(0xFF0F172A),
    aiBadgeNeutralHighlight: Color(0xFF334155),
    aiBadgeNeutralFg: Color(0xFFFFFFFF),
    aiBadgeYellowBg: Color(0xFFEAB308),
    aiBadgeYellowHighlight: Color(0xFFFDE047),
    aiBadgeYellowFg: Color(0xFF1A1C1F),
    aiBadgeRedBg: Color(0xFFB91C1C),
    aiBadgeRedHighlight: Color(0xFFDC2626),
    aiBadgeRedFg: Color(0xFFFFFFFF),
  );

  static const dark = AppPalette(
    primary: Color(0xFF9CCBFF),
    onPrimary: Color(0xFF00315A),
    primaryContainer: Color(0xFF0F3D6E),
    onPrimaryContainer: Color(0xFFD4E3FF),
    secondary: Color(0xFF7DCBFF),
    secondaryContainer: Color(0xFF0C3B5B),
    onSecondaryContainer: Color(0xFFCDE8FF),
    accent: Color(0xFF38BDF8),
    success: Color(0xFF4ADE80),
    successContainer: Color(0xFF11341F),
    onSuccessContainer: Color(0xFFBBF7D0),
    warning: Color(0xFFFBBF24),
    warningContainer: Color(0xFF3F2E0B),
    onWarningContainer: Color(0xFFFDE68A),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF5A1A16),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0D1218),
    surfaceLowest: Color(0xFF161D26),
    surfaceLow: Color(0xFF121920),
    surfaceContainer: Color(0xFF1B232D),
    surfaceHigh: Color(0xFF232C38),
    surfaceVariant: Color(0xFF2C3643),
    onSurface: Color(0xFFE4E8EE),
    onSurfaceVariant: Color(0xFFB4BDCA),
    outline: Color(0xFF7F8997),
    outlineVariant: Color(0xFF333D4A),
    inverseSurface: Color(0xFFE4E8EE),
    onInverseSurface: Color(0xFF1A1C1F),
    headerBg: Color(0xFF0B2A4A),
    headerControlBg: Color(0xFF071B33),
    headerOn: Color(0xFFFFFFFF),
    headerOnMuted: Color(0xFFD4E3FF),
    navGlassStart: Color.fromRGBO(0x16, 0x1D, 0x26, 0.78),
    navGlassEnd: Color.fromRGBO(0x16, 0x28, 0x3D, 0.78),
    navBorder: Color.fromRGBO(255, 255, 255, 0.10),
    navShadow: Color.fromRGBO(0, 0, 0, 0.45),
    navIndicatorTop: Color(0xFF2A6296),
    navIndicatorBottom: Color(0xFF1B466F),
    navIndicatorBorder: Color.fromRGBO(255, 255, 255, 0.14),
    navIndicatorGlow: Color.fromRGBO(0x38, 0xBD, 0xF8, 0.25),
    navIconActive: Color(0xFFEAF4FF),
    orbShadow: Color.fromRGBO(0, 0, 0, 0.55),
    orbGradientStart: Color(0xFF1B5E9B),
    orbGradientEnd: Color(0xFF2E94D6),
    orbRing: Color.fromRGBO(255, 255, 255, 0.25),
    orbHalo: Color.fromRGBO(0x38, 0xBD, 0xF8, 0.35),
    loginHeaderStart: Color(0xFF081E36),
    loginHeaderEnd: Color(0xFF0F3558),
    loginHeaderGlow: Color.fromRGBO(255, 255, 255, 0.05),
    loginCardTop: Color(0xFF1F2D40),
    loginCardBottom: Color(0xFF161D26),
    loginCardBorder: Color.fromRGBO(255, 255, 255, 0.08),
    loginCardShadow: Color.fromRGBO(0, 0, 0, 0.45),
    aiBadgeNeutralBg: Color(0xFFCBD5E1),
    aiBadgeNeutralHighlight: Color(0xFFF1F5F9),
    aiBadgeNeutralFg: Color(0xFF0F172A),
    aiBadgeYellowBg: Color(0xFFFACC15),
    aiBadgeYellowHighlight: Color(0xFFFEF08A),
    aiBadgeYellowFg: Color(0xFF1A1C1F),
    aiBadgeRedBg: Color(0xFFB91C1C),
    aiBadgeRedHighlight: Color(0xFFDC2626),
    aiBadgeRedFg: Color(0xFFFFFFFF),
  );

  @override
  AppPalette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? accent,
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? surface,
    Color? surfaceLowest,
    Color? surfaceLow,
    Color? surfaceContainer,
    Color? surfaceHigh,
    Color? surfaceVariant,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outline,
    Color? outlineVariant,
    Color? inverseSurface,
    Color? onInverseSurface,
    Color? headerBg,
    Color? headerControlBg,
    Color? headerOn,
    Color? headerOnMuted,
    Color? navGlassStart,
    Color? navGlassEnd,
    Color? navBorder,
    Color? navShadow,
    Color? navIndicatorTop,
    Color? navIndicatorBottom,
    Color? navIndicatorBorder,
    Color? navIndicatorGlow,
    Color? navIconActive,
    Color? orbShadow,
    Color? orbGradientStart,
    Color? orbGradientEnd,
    Color? orbRing,
    Color? orbHalo,
    Color? loginHeaderStart,
    Color? loginHeaderEnd,
    Color? loginHeaderGlow,
    Color? loginCardTop,
    Color? loginCardBottom,
    Color? loginCardBorder,
    Color? loginCardShadow,
    Color? aiBadgeNeutralBg,
    Color? aiBadgeNeutralHighlight,
    Color? aiBadgeNeutralFg,
    Color? aiBadgeYellowBg,
    Color? aiBadgeYellowHighlight,
    Color? aiBadgeYellowFg,
    Color? aiBadgeRedBg,
    Color? aiBadgeRedHighlight,
    Color? aiBadgeRedFg,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      secondary: secondary ?? this.secondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      accent: accent ?? this.accent,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      surface: surface ?? this.surface,
      surfaceLowest: surfaceLowest ?? this.surfaceLowest,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      onInverseSurface: onInverseSurface ?? this.onInverseSurface,
      headerBg: headerBg ?? this.headerBg,
      headerControlBg: headerControlBg ?? this.headerControlBg,
      headerOn: headerOn ?? this.headerOn,
      headerOnMuted: headerOnMuted ?? this.headerOnMuted,
      navGlassStart: navGlassStart ?? this.navGlassStart,
      navGlassEnd: navGlassEnd ?? this.navGlassEnd,
      navBorder: navBorder ?? this.navBorder,
      navShadow: navShadow ?? this.navShadow,
      navIndicatorTop: navIndicatorTop ?? this.navIndicatorTop,
      navIndicatorBottom: navIndicatorBottom ?? this.navIndicatorBottom,
      navIndicatorBorder: navIndicatorBorder ?? this.navIndicatorBorder,
      navIndicatorGlow: navIndicatorGlow ?? this.navIndicatorGlow,
      navIconActive: navIconActive ?? this.navIconActive,
      orbShadow: orbShadow ?? this.orbShadow,
      orbGradientStart: orbGradientStart ?? this.orbGradientStart,
      orbGradientEnd: orbGradientEnd ?? this.orbGradientEnd,
      orbRing: orbRing ?? this.orbRing,
      orbHalo: orbHalo ?? this.orbHalo,
      loginHeaderStart: loginHeaderStart ?? this.loginHeaderStart,
      loginHeaderEnd: loginHeaderEnd ?? this.loginHeaderEnd,
      loginHeaderGlow: loginHeaderGlow ?? this.loginHeaderGlow,
      loginCardTop: loginCardTop ?? this.loginCardTop,
      loginCardBottom: loginCardBottom ?? this.loginCardBottom,
      loginCardBorder: loginCardBorder ?? this.loginCardBorder,
      loginCardShadow: loginCardShadow ?? this.loginCardShadow,
      aiBadgeNeutralBg: aiBadgeNeutralBg ?? this.aiBadgeNeutralBg,
      aiBadgeNeutralHighlight:
          aiBadgeNeutralHighlight ?? this.aiBadgeNeutralHighlight,
      aiBadgeNeutralFg: aiBadgeNeutralFg ?? this.aiBadgeNeutralFg,
      aiBadgeYellowBg: aiBadgeYellowBg ?? this.aiBadgeYellowBg,
      aiBadgeYellowHighlight:
          aiBadgeYellowHighlight ?? this.aiBadgeYellowHighlight,
      aiBadgeYellowFg: aiBadgeYellowFg ?? this.aiBadgeYellowFg,
      aiBadgeRedBg: aiBadgeRedBg ?? this.aiBadgeRedBg,
      aiBadgeRedHighlight: aiBadgeRedHighlight ?? this.aiBadgeRedHighlight,
      aiBadgeRedFg: aiBadgeRedFg ?? this.aiBadgeRedFg,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer: Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer: Color.lerp(
        onPrimaryContainer,
        other.onPrimaryContainer,
        t,
      )!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      secondaryContainer: Color.lerp(
        secondaryContainer,
        other.secondaryContainer,
        t,
      )!,
      onSecondaryContainer: Color.lerp(
        onSecondaryContainer,
        other.onSecondaryContainer,
        t,
      )!,
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      onErrorContainer: Color.lerp(onErrorContainer, other.onErrorContainer, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceLowest: Color.lerp(surfaceLowest, other.surfaceLowest, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surfaceContainer: Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant: Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      onInverseSurface: Color.lerp(onInverseSurface, other.onInverseSurface, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      headerControlBg: Color.lerp(headerControlBg, other.headerControlBg, t)!,
      headerOn: Color.lerp(headerOn, other.headerOn, t)!,
      headerOnMuted: Color.lerp(headerOnMuted, other.headerOnMuted, t)!,
      navGlassStart: Color.lerp(navGlassStart, other.navGlassStart, t)!,
      navGlassEnd: Color.lerp(navGlassEnd, other.navGlassEnd, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
      navShadow: Color.lerp(navShadow, other.navShadow, t)!,
      navIndicatorTop: Color.lerp(navIndicatorTop, other.navIndicatorTop, t)!,
      navIndicatorBottom: Color.lerp(
        navIndicatorBottom,
        other.navIndicatorBottom,
        t,
      )!,
      navIndicatorBorder: Color.lerp(
        navIndicatorBorder,
        other.navIndicatorBorder,
        t,
      )!,
      navIndicatorGlow: Color.lerp(navIndicatorGlow, other.navIndicatorGlow, t)!,
      navIconActive: Color.lerp(navIconActive, other.navIconActive, t)!,
      orbShadow: Color.lerp(orbShadow, other.orbShadow, t)!,
      orbGradientStart: Color.lerp(
        orbGradientStart,
        other.orbGradientStart,
        t,
      )!,
      orbGradientEnd: Color.lerp(orbGradientEnd, other.orbGradientEnd, t)!,
      orbRing: Color.lerp(orbRing, other.orbRing, t)!,
      orbHalo: Color.lerp(orbHalo, other.orbHalo, t)!,
      loginHeaderStart: Color.lerp(
        loginHeaderStart,
        other.loginHeaderStart,
        t,
      )!,
      loginHeaderEnd: Color.lerp(loginHeaderEnd, other.loginHeaderEnd, t)!,
      loginHeaderGlow: Color.lerp(
        loginHeaderGlow,
        other.loginHeaderGlow,
        t,
      )!,
      loginCardTop: Color.lerp(loginCardTop, other.loginCardTop, t)!,
      loginCardBottom: Color.lerp(loginCardBottom, other.loginCardBottom, t)!,
      loginCardBorder: Color.lerp(loginCardBorder, other.loginCardBorder, t)!,
      loginCardShadow: Color.lerp(loginCardShadow, other.loginCardShadow, t)!,
      aiBadgeNeutralBg: Color.lerp(
        aiBadgeNeutralBg,
        other.aiBadgeNeutralBg,
        t,
      )!,
      aiBadgeNeutralHighlight: Color.lerp(
        aiBadgeNeutralHighlight,
        other.aiBadgeNeutralHighlight,
        t,
      )!,
      aiBadgeNeutralFg: Color.lerp(
        aiBadgeNeutralFg,
        other.aiBadgeNeutralFg,
        t,
      )!,
      aiBadgeYellowBg: Color.lerp(aiBadgeYellowBg, other.aiBadgeYellowBg, t)!,
      aiBadgeYellowHighlight: Color.lerp(
        aiBadgeYellowHighlight,
        other.aiBadgeYellowHighlight,
        t,
      )!,
      aiBadgeYellowFg: Color.lerp(aiBadgeYellowFg, other.aiBadgeYellowFg, t)!,
      aiBadgeRedBg: Color.lerp(aiBadgeRedBg, other.aiBadgeRedBg, t)!,
      aiBadgeRedHighlight: Color.lerp(
        aiBadgeRedHighlight,
        other.aiBadgeRedHighlight,
        t,
      )!,
      aiBadgeRedFg: Color.lerp(aiBadgeRedFg, other.aiBadgeRedFg, t)!,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
