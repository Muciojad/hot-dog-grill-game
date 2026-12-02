import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/ui/widgets/cook_progress_bar.dart';
import 'package:hot_dog_grill/ui/widgets/timer_badge.dart';

void main() {
  group('formatTimeLeft', () {
    test('rounds up so the last fraction of a second still shows 1', () {
      expect(formatTimeLeft(7), '00:07');
      expect(formatTimeLeft(6.01), '00:07');
      expect(formatTimeLeft(0.2), '00:01');
    });

    test('minutes roll over', () {
      expect(formatTimeLeft(65), '01:05');
    });

    test('time up, negative and non-finite show zero', () {
      for (final value in [0.0, -3.0, double.nan, double.infinity]) {
        expect(formatTimeLeft(value), '00:00', reason: '$value');
      }
    });
  });

  group('CookBarGeometry', () {
    test('mockup values', () {
      final bar = CookBarGeometry(
        doneness: 0.64,
        targetMin: 0.78,
        targetMax: 0.9,
      );
      expect(bar.fill, 0.64);
      expect(bar.windowStart, 0.78);
      expect(bar.windowEnd, 0.9);
      expect(bar.percent, 64);
      expect(bar.windowLabel, '78% - 90%');
    });

    test('overcooked fills the track but the percent keeps counting', () {
      final bar = CookBarGeometry(
        doneness: 1.15,
        targetMin: 0.8,
        targetMax: 0.9,
      );
      expect(bar.fill, 1);
      expect(bar.percent, 115);
    });

    test('infinite doneness fills the bar with a capped percent', () {
      final bar = CookBarGeometry(
        doneness: double.infinity,
        targetMin: 0.8,
        targetMax: 0.9,
      );
      expect(bar.fill, 1);
      expect(bar.percent, 999);
    });

    test('NaN and negative doneness show an empty bar at 0 %', () {
      for (final doneness in [double.nan, -0.2]) {
        final bar = CookBarGeometry(
          doneness: doneness,
          targetMin: 0.8,
          targetMax: 0.9,
        );
        expect(bar.fill, 0, reason: '$doneness');
        expect(bar.percent, 0, reason: '$doneness');
      }
    });

    test('inverted window collapses instead of drawing backwards', () {
      final bar = CookBarGeometry(
        doneness: 0.5,
        targetMin: 0.9,
        targetMax: 0.8,
      );
      expect(bar.windowEnd, bar.windowStart);
    });
  });
}
