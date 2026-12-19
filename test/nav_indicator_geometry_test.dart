import 'package:dapur_beku/presentation/widgets/floating_glass_nav.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NavIndicatorGeometry', () {
    const barWidth = 350.0;
    const itemCount = 5;
    const slotWidth = barWidth / itemCount;

    test('pada progres 0 dan 1 sama persis dengan slot asal dan tujuan', () {
      final startSlot = NavIndicatorGeometry.slotRect(
        index: 0,
        barWidth: barWidth,
        itemCount: itemCount,
      );
      final targetSlot = NavIndicatorGeometry.slotRect(
        index: 3,
        barWidth: barWidth,
        itemCount: itemCount,
      );

      final atStart = NavIndicatorGeometry.forTabTransition(
        fromIndex: 0,
        toIndex: 3,
        progress: 0.0,
        barWidth: barWidth,
      );
      final atEnd = NavIndicatorGeometry.forTabTransition(
        fromIndex: 0,
        toIndex: 3,
        progress: 1.0,
        barWidth: barWidth,
      );

      expect(atStart.left, closeTo(startSlot.left, 1e-6));
      expect(atStart.right, closeTo(startSlot.right, 1e-6));
      expect(atEnd.left, closeTo(targetSlot.left, 1e-6));
      expect(atEnd.right, closeTo(targetSlot.right, 1e-6));
    });

    test('lebar maksimum di tengah jalan lebih besar dari lebar slot', () {
      var maxWidth = 0.0;
      for (var step = 1; step < 100; step++) {
        final rect = NavIndicatorGeometry.forTabTransition(
          fromIndex: 1,
          toIndex: 2,
          progress: step / 100,
          barWidth: barWidth,
        );
        if (rect.width > maxWidth) {
          maxWidth = rect.width;
        }
      }
      expect(maxWidth, greaterThan(slotWidth));
    });

    test('hasil tidak pernah keluar dari batas bar dan tetap valid saat melompat 4 slot', () {
      for (final pair in [(0, 4), (4, 0), (0, 1), (4, 3)]) {
        for (var step = 0; step <= 200; step++) {
          final rect = NavIndicatorGeometry.forTabTransition(
            fromIndex: pair.$1,
            toIndex: pair.$2,
            progress: step / 200,
            barWidth: barWidth,
          );
          expect(rect.left, greaterThanOrEqualTo(0.0));
          expect(rect.right, lessThanOrEqualTo(barWidth));
          expect(rect.right, greaterThanOrEqualTo(rect.left));
        }
      }
    });

    test('interupsi di tengah animasi tetap dalam batas dan mulus di t=0 & t=1', () {
      final mid = NavIndicatorGeometry.forTabTransition(
        fromIndex: 0,
        toIndex: 4,
        progress: 0.4,
        barWidth: barWidth,
      );
      final target = NavIndicatorGeometry.slotRect(
        index: 1,
        barWidth: barWidth,
        itemCount: itemCount,
      );

      final atZero = NavIndicatorGeometry.interpolateEdges(
        startLeft: mid.left,
        startRight: mid.right,
        targetLeft: target.left,
        targetRight: target.right,
        t: 0.0,
        barWidth: barWidth,
      );
      expect(atZero.left, closeTo(mid.left, 1e-6));
      expect(atZero.right, closeTo(mid.right, 1e-6));

      final atOne = NavIndicatorGeometry.interpolateEdges(
        startLeft: mid.left,
        startRight: mid.right,
        targetLeft: target.left,
        targetRight: target.right,
        t: 1.0,
        barWidth: barWidth,
      );
      expect(atOne.left, closeTo(target.left, 1e-6));
      expect(atOne.right, closeTo(target.right, 1e-6));

      for (var step = 0; step <= 100; step++) {
        final rect = NavIndicatorGeometry.interpolateEdges(
          startLeft: mid.left,
          startRight: mid.right,
          targetLeft: target.left,
          targetRight: target.right,
          t: step / 100,
          barWidth: barWidth,
        );
        expect(rect.left, greaterThanOrEqualTo(0.0));
        expect(rect.right, lessThanOrEqualTo(barWidth));
        expect(rect.right, greaterThanOrEqualTo(rect.left));
      }
    });

    test('activation(t) bernilai 1 di pusat slot, 0 di slot sebelah, dan terjepit [0, 1]', () {
      final c0 = NavIndicatorGeometry.slotCenter(
        index: 0,
        barWidth: barWidth,
        itemCount: itemCount,
      );
      final c1 = NavIndicatorGeometry.slotCenter(
        index: 1,
        barWidth: barWidth,
        itemCount: itemCount,
      );

      expect(
        NavIndicatorGeometry.activation(
          itemCenter: c0,
          indicatorCenter: c0,
          slotWidth: slotWidth,
        ),
        closeTo(1.0, 1e-6),
      );
      expect(
        NavIndicatorGeometry.activation(
          itemCenter: c1,
          indicatorCenter: c0,
          slotWidth: slotWidth,
        ),
        closeTo(0.0, 1e-6),
      );
      expect(
        NavIndicatorGeometry.activation(
          itemCenter: c0,
          indicatorCenter: (c0 + c1) / 2,
          slotWidth: slotWidth,
        ),
        closeTo(0.5, 1e-6),
      );
      expect(
        NavIndicatorGeometry.activation(
          itemCenter: c0,
          indicatorCenter: c0 + slotWidth * 2,
          slotWidth: slotWidth,
        ),
        0.0,
      );
    });
  });
}
