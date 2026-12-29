import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Menyamakan tata letak di semua HP: konten disusun pada lebar rancangan yang
/// sama, lalu diperbesar atau diperkecil sesuai lebar layar.
///
/// Dipasang lewat `MaterialApp.builder`, jadi dialog dan sheet ikut disesuaikan.
class AutoFit extends StatelessWidget {
  const AutoFit({super.key, required this.child});

  final Widget child;

  /// Lebar rancangan (dp) yang dipakai semua HP dalam posisi tegak.
  static const double designWidth = 390;

  /// Mulai lebar ini perangkat dianggap tablet dan tidak diskalakan.
  static const double tabletWidth = 600;

  static const double minScale = 0.8;
  static const double maxScale = 1.2;

  /// Batas ukuran huruf sistem supaya susunan UI tidak berubah jauh.
  static const double maxTextScale = 1.2;

  static double scaleFor(Size screen) {
    final width = screen.shortestSide;
    if (width <= 0 || width >= tabletWidth) return 1.0;
    return (width / designWidth).clamp(minScale, maxScale);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = scaleFor(media.size);
    final size = media.size / scale;

    return MediaQuery(
      data: media.copyWith(
        size: size,
        devicePixelRatio: media.devicePixelRatio * scale,
        padding: media.padding / scale,
        viewPadding: media.viewPadding / scale,
        viewInsets: media.viewInsets / scale,
        systemGestureInsets: media.systemGestureInsets / scale,
        textScaler: media.textScaler.clamp(maxScaleFactor: maxTextScale),
        displayFeatures: [
          for (final f in media.displayFeatures)
            ui.DisplayFeature(
              bounds: Rect.fromLTRB(
                f.bounds.left / scale,
                f.bounds.top / scale,
                f.bounds.right / scale,
                f.bounds.bottom / scale,
              ),
              type: f.type,
              state: f.state,
            ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox.fromSize(size: size, child: child),
      ),
    );
  }
}
