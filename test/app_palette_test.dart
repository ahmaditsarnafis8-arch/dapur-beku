import 'dart:math' as math;

import 'package:dapur_beku/core/theme/app_colors.dart';
import 'package:dapur_beku/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _relativeLuminance(Color c) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(c.r) +
      0.7152 * linearize(c.g) +
      0.0722 * linearize(c.b);
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectPaletteEquals(AppPalette actual, AppPalette expected) {
  expect(actual.primary, expected.primary);
  expect(actual.onPrimary, expected.onPrimary);
  expect(actual.primaryContainer, expected.primaryContainer);
  expect(actual.onPrimaryContainer, expected.onPrimaryContainer);
  expect(actual.secondary, expected.secondary);
  expect(actual.secondaryContainer, expected.secondaryContainer);
  expect(actual.onSecondaryContainer, expected.onSecondaryContainer);
  expect(actual.accent, expected.accent);
  expect(actual.success, expected.success);
  expect(actual.successContainer, expected.successContainer);
  expect(actual.onSuccessContainer, expected.onSuccessContainer);
  expect(actual.warning, expected.warning);
  expect(actual.warningContainer, expected.warningContainer);
  expect(actual.onWarningContainer, expected.onWarningContainer);
  expect(actual.error, expected.error);
  expect(actual.onError, expected.onError);
  expect(actual.errorContainer, expected.errorContainer);
  expect(actual.onErrorContainer, expected.onErrorContainer);
  expect(actual.surface, expected.surface);
  expect(actual.surfaceLowest, expected.surfaceLowest);
  expect(actual.surfaceLow, expected.surfaceLow);
  expect(actual.surfaceContainer, expected.surfaceContainer);
  expect(actual.surfaceHigh, expected.surfaceHigh);
  expect(actual.surfaceVariant, expected.surfaceVariant);
  expect(actual.onSurface, expected.onSurface);
  expect(actual.onSurfaceVariant, expected.onSurfaceVariant);
  expect(actual.outline, expected.outline);
  expect(actual.outlineVariant, expected.outlineVariant);
  expect(actual.inverseSurface, expected.inverseSurface);
  expect(actual.onInverseSurface, expected.onInverseSurface);
  expect(actual.headerBg, expected.headerBg);
  expect(actual.headerControlBg, expected.headerControlBg);
  expect(actual.headerOn, expected.headerOn);
  expect(actual.headerOnMuted, expected.headerOnMuted);
  expect(actual.navGlassStart, expected.navGlassStart);
  expect(actual.navGlassEnd, expected.navGlassEnd);
  expect(actual.navBorder, expected.navBorder);
  expect(actual.navShadow, expected.navShadow);
  expect(actual.navIndicatorTop, expected.navIndicatorTop);
  expect(actual.navIndicatorBottom, expected.navIndicatorBottom);
  expect(actual.navIndicatorBorder, expected.navIndicatorBorder);
  expect(actual.navIndicatorGlow, expected.navIndicatorGlow);
  expect(actual.navIconActive, expected.navIconActive);
  expect(actual.orbShadow, expected.orbShadow);
  expect(actual.orbGradientStart, expected.orbGradientStart);
  expect(actual.orbGradientEnd, expected.orbGradientEnd);
  expect(actual.orbRing, expected.orbRing);
  expect(actual.orbHalo, expected.orbHalo);
  expect(actual.loginHeaderStart, expected.loginHeaderStart);
  expect(actual.loginHeaderEnd, expected.loginHeaderEnd);
  expect(actual.loginHeaderGlow, expected.loginHeaderGlow);
  expect(actual.loginCardTop, expected.loginCardTop);
  expect(actual.loginCardBottom, expected.loginCardBottom);
  expect(actual.loginCardBorder, expected.loginCardBorder);
  expect(actual.loginCardShadow, expected.loginCardShadow);
  expect(actual.aiBadgeNeutralBg, expected.aiBadgeNeutralBg);
  expect(actual.aiBadgeNeutralHighlight, expected.aiBadgeNeutralHighlight);
  expect(actual.aiBadgeNeutralFg, expected.aiBadgeNeutralFg);
  expect(actual.aiBadgeYellowBg, expected.aiBadgeYellowBg);
  expect(actual.aiBadgeYellowHighlight, expected.aiBadgeYellowHighlight);
  expect(actual.aiBadgeYellowFg, expected.aiBadgeYellowFg);
  expect(actual.aiBadgeRedBg, expected.aiBadgeRedBg);
  expect(actual.aiBadgeRedHighlight, expected.aiBadgeRedHighlight);
  expect(actual.aiBadgeRedFg, expected.aiBadgeRedFg);
}

void main() {
  group('AppPalette', () {
    test('palette terang sama persis dengan nilai AppColors lama', () {
      const p = AppPalette.light;
      expect(p.primary, AppColors.primary);
      expect(p.onPrimary, AppColors.onPrimary);
      expect(p.primaryContainer, AppColors.primaryContainer);
      expect(p.onPrimaryContainer, AppColors.onPrimaryContainer);
      expect(p.secondary, AppColors.secondary);
      expect(p.secondaryContainer, AppColors.secondaryContainer);
      expect(p.onSecondaryContainer, AppColors.onSecondaryContainer);
      expect(p.accent, AppColors.accent);
      expect(p.success, AppColors.success);
      expect(p.successContainer, AppColors.successContainer);
      expect(p.onSuccessContainer, AppColors.onSuccessContainer);
      expect(p.warning, AppColors.warning);
      expect(p.warningContainer, AppColors.warningContainer);
      expect(p.onWarningContainer, AppColors.onWarningContainer);
      expect(p.error, AppColors.error);
      expect(p.errorContainer, AppColors.errorContainer);
      expect(p.onErrorContainer, AppColors.onErrorContainer);
      expect(p.surface, AppColors.surface);
      expect(p.surfaceLowest, AppColors.surfaceLowest);
      expect(p.surfaceLow, AppColors.surfaceLow);
      expect(p.surfaceContainer, AppColors.surfaceContainer);
      expect(p.surfaceHigh, AppColors.surfaceHigh);
      expect(p.surfaceVariant, AppColors.surfaceVariant);
      expect(p.onSurface, AppColors.onSurface);
      expect(p.onSurfaceVariant, AppColors.onSurfaceVariant);
      expect(p.outline, AppColors.outline);
      expect(p.outlineVariant, AppColors.outlineVariant);
      expect(p.inverseSurface, AppColors.inverseSurface);
      expect(p.onInverseSurface, AppColors.onInverseSurface);
    });

    test('seluruh pasangan warna utama memenuhi kontras WCAG minimal 4.5:1', () {
      for (final entry in {
        'light': AppPalette.light,
        'dark': AppPalette.dark,
      }.entries) {
        final mode = entry.key;
        final p = entry.value;
        final pairs = <String, (Color, Color)>{
          'onSurface/surface': (p.onSurface, p.surface),
          'onSurface/surfaceLowest': (p.onSurface, p.surfaceLowest),
          'onSurfaceVariant/surfaceLowest': (
            p.onSurfaceVariant,
            p.surfaceLowest,
          ),
          'onPrimary/primary': (p.onPrimary, p.primary),
          'onPrimaryContainer/primaryContainer': (
            p.onPrimaryContainer,
            p.primaryContainer,
          ),
          'onSecondaryContainer/secondaryContainer': (
            p.onSecondaryContainer,
            p.secondaryContainer,
          ),
          'onSuccessContainer/successContainer': (
            p.onSuccessContainer,
            p.successContainer,
          ),
          'onWarningContainer/warningContainer': (
            p.onWarningContainer,
            p.warningContainer,
          ),
          'onErrorContainer/errorContainer': (
            p.onErrorContainer,
            p.errorContainer,
          ),
          'onError/error': (p.onError, p.error),
          'onInverseSurface/inverseSurface': (
            p.onInverseSurface,
            p.inverseSurface,
          ),
          'headerOn/headerBg': (p.headerOn, p.headerBg),
          'headerOnMuted/headerBg': (p.headerOnMuted, p.headerBg),
          'navIconActive/navIndicatorTop': (
            p.navIconActive,
            p.navIndicatorTop,
          ),
          'navIconActive/navIndicatorBottom': (
            p.navIconActive,
            p.navIndicatorBottom,
          ),
          'headerOn/loginHeaderStart': (p.headerOn, p.loginHeaderStart),
          'headerOn/loginHeaderEnd': (p.headerOn, p.loginHeaderEnd),
          'headerOnMuted/loginHeaderStart': (
            p.headerOnMuted,
            p.loginHeaderStart,
          ),
          'headerOnMuted/loginHeaderEnd': (p.headerOnMuted, p.loginHeaderEnd),
          'secondary/secondaryContainer': (p.secondary, p.secondaryContainer),
          'success/successContainer': (p.success, p.successContainer),
          'warning/warningContainer': (p.warning, p.warningContainer),
          'primary/surfaceContainer': (p.primary, p.surfaceContainer),
          'onSurface/loginCardTop': (p.onSurface, p.loginCardTop),
          'onSurface/loginCardBottom': (p.onSurface, p.loginCardBottom),
          'onSurfaceVariant/loginCardTop': (p.onSurfaceVariant, p.loginCardTop),
          'onSurfaceVariant/loginCardBottom': (
            p.onSurfaceVariant,
            p.loginCardBottom,
          ),
          'secondary/loginCardTop': (p.secondary, p.loginCardTop),
          'secondary/loginCardBottom': (p.secondary, p.loginCardBottom),
          'aiBadgeNeutralFg/aiBadgeNeutralBg': (
            p.aiBadgeNeutralFg,
            p.aiBadgeNeutralBg,
          ),
          'aiBadgeNeutralFg/aiBadgeNeutralHighlight': (
            p.aiBadgeNeutralFg,
            p.aiBadgeNeutralHighlight,
          ),
          'aiBadgeYellowFg/aiBadgeYellowBg': (
            p.aiBadgeYellowFg,
            p.aiBadgeYellowBg,
          ),
          'aiBadgeYellowFg/aiBadgeYellowHighlight': (
            p.aiBadgeYellowFg,
            p.aiBadgeYellowHighlight,
          ),
          'aiBadgeRedFg/aiBadgeRedBg': (p.aiBadgeRedFg, p.aiBadgeRedBg),
          'aiBadgeRedFg/aiBadgeRedHighlight': (
            p.aiBadgeRedFg,
            p.aiBadgeRedHighlight,
          ),
        };

        for (final pair in pairs.entries) {
          final ratio = _contrastRatio(pair.value.$1, pair.value.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$mode ${pair.key} memiliki kontras $ratio (< 4.5)',
          );
        }
      }
    });

    test(
      'elemen grafis orb memenuhi kontras minimal WCAG 3.0:1 pada kedua mode',
      () {
        for (final entry in {
          'light': AppPalette.light,
          'dark': AppPalette.dark,
        }.entries) {
          final mode = entry.key;
          final p = entry.value;
          final pairs = <String, (Color, Color)>{
            'headerOn/orbGradientStart': (p.headerOn, p.orbGradientStart),
            'headerOn/orbGradientEnd': (p.headerOn, p.orbGradientEnd),
            'aiBadgeNeutralBg/surface': (p.aiBadgeNeutralBg, p.surface),
          };
          for (final pair in pairs.entries) {
            final ratio = _contrastRatio(pair.value.$1, pair.value.$2);
            expect(
              ratio,
              greaterThanOrEqualTo(3.0),
              reason: '$mode ${pair.key} memiliki kontras $ratio (< 3.0)',
            );
          }
        }
      },
    );

    test('lerp pada t=0 dan t=1 mengembalikan palette asal', () {
      final atZero = AppPalette.light.lerp(AppPalette.dark, 0);
      final atOne = AppPalette.light.lerp(AppPalette.dark, 1);
      _expectPaletteEquals(atZero, AppPalette.light);
      _expectPaletteEquals(atOne, AppPalette.dark);
    });
  });
}
