import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_text.dart';
import '../../presentation/widgets/liquid_glass.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(AppPalette.light, Brightness.light);

  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);


  static ButtonStyle _filledStyle(AppPalette p) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.12);
        }
        return p.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.onPrimary;
      }),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.onPrimary;
      }),
      textStyle: WidgetStatePropertyAll(AppText.labelLgStyle(p.onSurface)),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      animationDuration: const Duration(milliseconds: 260),
      elevation: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return 0;
        if (states.contains(WidgetState.pressed)) return 8;
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return 5;
        }
        return 0;
      }),
      shadowColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return Colors.transparent;
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return p.accent.withValues(alpha: 0.55);
        }
        return Colors.transparent;
      }),
      backgroundBuilder: (context, states, child) => SnowstormButtonSurface(
        states: states,
        variant: SnowstormVariant.filled,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  static ButtonStyle _outlinedStyle(AppPalette p) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.primary;
      }),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.primary;
      }),
      textStyle: WidgetStatePropertyAll(AppText.labelLgStyle(p.onSurface)),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return BorderSide(color: p.outlineVariant.withValues(alpha: 0.5));
        }
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return BorderSide(color: p.accent, width: 1.4);
        }
        return BorderSide(color: p.outlineVariant);
      }),
      animationDuration: const Duration(milliseconds: 260),
      elevation: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return 0;
        if (states.contains(WidgetState.pressed)) return 6;
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return 4;
        }
        return 0;
      }),
      shadowColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return Colors.transparent;
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return p.accent.withValues(alpha: 0.42);
        }
        return Colors.transparent;
      }),
      backgroundBuilder: (context, states, child) => SnowstormButtonSurface(
        states: states,
        variant: SnowstormVariant.outlined,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  static ButtonStyle _textStyle(AppPalette p) {
    return ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.secondary;
      }),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.onSurface.withValues(alpha: 0.38);
        }
        return p.secondary;
      }),
      textStyle: WidgetStatePropertyAll(AppText.labelLgStyle(p.onSurface)),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      animationDuration: const Duration(milliseconds: 220),
      backgroundBuilder: (context, states, child) => SnowstormButtonSurface(
        states: states,
        variant: SnowstormVariant.text,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  static ButtonStyle _iconStyle() {
    return ButtonStyle(
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      animationDuration: const Duration(milliseconds: 220),
      backgroundBuilder: (context, states, child) => SnowstormButtonSurface(
        states: states,
        variant: SnowstormVariant.icon,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  static ThemeData _build(AppPalette p, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryContainer,
      onPrimaryContainer: p.onPrimaryContainer,
      secondary: p.secondary,
      onSecondary: p.onPrimary,
      secondaryContainer: p.secondaryContainer,
      onSecondaryContainer: p.onSecondaryContainer,
      error: p.error,
      onError: p.onError,
      errorContainer: p.errorContainer,
      onErrorContainer: p.onErrorContainer,
      surface: p.surface,
      onSurface: p.onSurface,
      onSurfaceVariant: p.onSurfaceVariant,
      surfaceContainerLowest: p.surfaceLowest,
      surfaceContainerLow: p.surfaceLow,
      surfaceContainer: p.surfaceContainer,
      surfaceContainerHigh: p.surfaceHigh,
      surfaceContainerHighest: p.surfaceVariant,
      outline: p.outline,
      outlineVariant: p.outlineVariant,
      inverseSurface: p.inverseSurface,
      onInverseSurface: p.onInverseSurface,
      surfaceTint: Colors.transparent,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: p.outlineVariant),
    );

    final baseTextTheme = ThemeData(brightness: b).textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.surface,
      textTheme: GoogleFonts.hankenGroteskTextTheme(
        baseTextTheme,
      ).apply(bodyColor: p.onSurface, displayColor: p.onSurface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: AppText.bodyMdStyle(p.onSurfaceVariant),
        labelStyle: AppText.bodyMdStyle(p.onSurfaceVariant),
        prefixIconColor: p.onSurfaceVariant,
        suffixIconColor: p.onSurfaceVariant,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: _filledStyle(p)),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _filledStyle(p)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outlinedStyle(p)),
      textButtonTheme: TextButtonThemeData(style: _textStyle(p)),
      iconButtonTheme: IconButtonThemeData(style: _iconStyle()),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        activeTrackColor: p.accent,
        inactiveTrackColor: p.outlineVariant.withValues(alpha: 0.38),
        thumbColor: Colors.white,
        overlayColor: p.accent.withValues(alpha: 0.14),
        valueIndicatorColor: p.primary,
        valueIndicatorTextStyle: AppText.labelMdStyle(p.onPrimary),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 10,
          elevation: 3,
          pressedElevation: 5,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.inverseSurface,
        contentTextStyle: AppText.bodyMdStyle(p.onInverseSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        titleTextStyle: AppText.headlineMdStyle(p.onSurface),
        contentTextStyle: AppText.bodyMdStyle(p.onSurfaceVariant),
      ),
      cardTheme: CardThemeData(
        color: p.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: p.outlineVariant),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.onSurfaceVariant,
        textColor: p.onSurface,
        subtitleTextStyle: AppText.bodyMdStyle(p.onSurfaceVariant),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.onPrimary;
          }
          return p.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return p.primary;
          }
          return p.surfaceContainer;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return p.outlineVariant;
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return Colors.transparent;
            }
            if (states.contains(WidgetState.selected)) {
              return Color.alphaBlend(
                p.secondaryContainer.withValues(alpha: 0.82),
                Colors.transparent,
              );
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return p.onSecondaryContainer;
            }
            return p.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: p.outlineVariant.withValues(alpha: 0.8)),
          ),
          textStyle: WidgetStatePropertyAll(AppText.labelMdStyle(p.onSurface)),
          animationDuration: const Duration(milliseconds: 240),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.surfaceContainer,
        circularTrackColor: p.surfaceContainer,
      ),
    );
  }
}
