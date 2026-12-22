import 'package:dapur_beku/presentation/widgets/tab_entrance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TabEntranceTimeline', () {
    test('seluruh interval valid dan berada dalam rentang 0 sampai 1', () {
      for (final interval in TabEntranceTimeline.allIntervals) {
        expect(interval.begin, greaterThanOrEqualTo(0.0));
        expect(interval.end, lessThanOrEqualTo(1.0));
        expect(interval.begin, lessThanOrEqualTo(interval.end));
        expect(interval.transform(0.0), closeTo(0.0, 1e-6));
        expect(interval.transform(1.0), closeTo(1.0, 1e-6));
      }
    });

    test('durasi total <= 900 ms dan maks 6 elemen stagger', () {
      expect(TabEntranceTimeline.pageDurationMs, 520);
      expect(TabEntranceTimeline.maxStaggeredItems, 6);
      expect(TabEntranceTimeline.totalDurationMs, lessThanOrEqualTo(900));
    });

    test('urutan mulai stagger menaik dan indeks berlebih di-clamp', () {
      for (var i = 0; i < TabEntranceTimeline.maxStaggeredItems - 1; i++) {
        expect(
          TabEntranceTimeline.staggerItem(i).begin,
          lessThan(TabEntranceTimeline.staggerItem(i + 1).begin),
        );
      }
      expect(
        TabEntranceTimeline.staggerItem(10).begin,
        TabEntranceTimeline.staggerItem(
          TabEntranceTimeline.maxStaggeredItems - 1,
        ).begin,
      );
      expect(
        TabEntranceTimeline.staggerItem(-3).begin,
        TabEntranceTimeline.staggerItem(0).begin,
      );
    });

    test('offset arah horizontal sesuai perpindahan tab', () {
      expect(TabEntranceTimeline.pageInitialOffsetX(1), 24.0);
      expect(TabEntranceTimeline.pageInitialOffsetX(-1), -24.0);
      expect(TabEntranceTimeline.pageInitialOffsetX(0), 0.0);
    });
  });

  group('TabEntrance & StaggerItem widget', () {
    testWidgets('hanya memutar animasi saat tampilan pertama dan false -> true', (
      tester,
    ) async {
      Widget buildHarness({
        required bool isActive,
        required int direction,
        required int counter,
      }) {
        return MaterialApp(
          home: Scaffold(
            body: TabEntrance(
              isActive: isActive,
              slideDirection: direction,
              child: StaggerItem(
                index: 1,
                child: Text('Konten $counter'),
              ),
            ),
          ),
        );
      }

      // Tampilan pertama aktif -> mulai dari opacity 0 menuju 1
      await tester.pumpWidget(
        buildHarness(isActive: true, direction: 0, counter: 1),
      );
      final pageFade = find.descendant(
        of: find.byType(TabEntrance),
        matching: find.byType(FadeTransition),
      );
      expect(
        tester.widget<FadeTransition>(pageFade.first).opacity.value,
        0.0,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<FadeTransition>(pageFade.first).opacity.value,
        1.0,
      );

      // Rebuild biasa saat tetap aktif (simulasi Realtime notifyListeners) -> tidak reset
      await tester.pumpWidget(
        buildHarness(isActive: true, direction: 1, counter: 2),
      );
      expect(
        tester.widget<FadeTransition>(pageFade.first).opacity.value,
        1.0,
      );

      // Berpindah nonaktif -> aktif dari kanan -> animasi terpicu ulang
      await tester.pumpWidget(
        buildHarness(isActive: false, direction: 1, counter: 2),
      );
      await tester.pump();
      await tester.pumpWidget(
        buildHarness(isActive: true, direction: 1, counter: 3),
      );
      expect(
        tester.widget<FadeTransition>(pageFade.first).opacity.value,
        0.0,
      );
      await tester.pump(const Duration(milliseconds: 120));
      final midOpacity = tester
          .widget<FadeTransition>(pageFade.first)
          .opacity
          .value;
      expect(midOpacity, greaterThan(0.0));
      expect(midOpacity, lessThan(1.0));

      // Berpindah cepat saat animasi berjalan -> tidak error dan selesai mulus
      await tester.pumpWidget(
        buildHarness(isActive: false, direction: -1, counter: 3),
      );
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(
        buildHarness(isActive: true, direction: -1, counter: 4),
      );
      await tester.pumpAndSettle();
      expect(find.text('Konten 4'), findsOneWidget);
      expect(
        tester.widget<FadeTransition>(pageFade.first).opacity.value,
        1.0,
      );
    });

    testWidgets('disableAnimations menonaktifkan FadeTransition/ScaleTransition', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: TabEntrance(
                isActive: true,
                slideDirection: 1,
                child: StaggerItem(
                  index: 0,
                  child: Text('Statis'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Statis'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TabEntrance),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
    });

    testWidgets('StaggerItem di luar TabEntrance tetap merender child dengan aman', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StaggerItem(index: 2, child: Text('Mandiri')),
          ),
        ),
      );
      expect(find.text('Mandiri'), findsOneWidget);
    });
  });
}
