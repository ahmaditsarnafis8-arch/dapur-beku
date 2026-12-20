import 'package:dapur_beku/presentation/screens/login_intro_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LoginIntroTimeline', () {
    test('semua interval berada pada rentang 0 sampai 1 dan valid', () {
      for (final interval in LoginIntroTimeline.allIntervals) {
        expect(interval.begin, greaterThanOrEqualTo(0.0));
        expect(interval.end, lessThanOrEqualTo(1.0));
        expect(interval.begin, lessThanOrEqualTo(interval.end));
        expect(interval.transform(0.0), closeTo(0.0, 1e-6));
        expect(interval.transform(1.0), closeTo(1.0, 1e-6));
      }
    });

    test('header dan kartu mulai di 0 ms', () {
      expect(LoginIntroTimeline.headerStartMs, 0);
      expect(LoginIntroTimeline.cardStartMs, 0);
      expect(LoginIntroTimeline.header.begin, 0.0);
      expect(LoginIntroTimeline.card.begin, 0.0);
    });

    test('urutan mulai logo, cincin, judul, subjudul menaik', () {
      expect(
        LoginIntroTimeline.logoStartMs,
        lessThan(LoginIntroTimeline.haloStartMs),
      );
      expect(
        LoginIntroTimeline.haloStartMs,
        lessThan(LoginIntroTimeline.titleStartMs),
      );
      expect(
        LoginIntroTimeline.titleStartMs,
        lessThan(LoginIntroTimeline.subtitleStartMs),
      );
      expect(
        LoginIntroTimeline.haloStartMs,
        lessThan(LoginIntroTimeline.haloSecondStartMs),
      );
    });

    test('tidak ada elemen yang selesai setelah durasi total', () {
      const endTimes = [
        LoginIntroTimeline.headerEndMs,
        LoginIntroTimeline.cardEndMs,
        LoginIntroTimeline.logoEndMs,
        LoginIntroTimeline.haloFirstEndMs,
        LoginIntroTimeline.haloEndMs,
        LoginIntroTimeline.titleEndMs,
        LoginIntroTimeline.subtitleEndMs,
      ];
      for (final endMs in endTimes) {
        expect(endMs, lessThanOrEqualTo(LoginIntroTimeline.totalDurationMs));
      }
    });
  });
}
