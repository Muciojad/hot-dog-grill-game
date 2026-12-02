import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/juice/spark_motion.dart';

void main() {
  group('SparkMotion', () {
    const drag = 4.0;
    final spark = SparkMotion.launch(0, 18, drag);

    test('starts at the launch point with the full speed', () {
      expect(spark.offsetAt(0), (0.0, 0.0));
      expect(spark.decayAt(0), 1);
    });

    test('flies along the launch angle', () {
      final (x, y) = SparkMotion.launch(math.pi, 10, drag).offsetAt(0.2);
      expect(x, lessThan(0));
      expect(y, closeTo(0, 1e-9));
    });

    test('slows down and never passes v0 / drag', () {
      final (early, _) = spark.offsetAt(0.1);
      final (late, _) = spark.offsetAt(0.2);
      expect(late - early, lessThan(early));
      final (far, _) = spark.offsetAt(100);
      expect(far, closeTo(18 / drag, 1e-9));
    });

    test('streak tail lags by streakSec, clamped to the launch point', () {
      expect(spark.tailAt(0.02, 0.04), (0.0, 0.0));
      final (tail, _) = spark.tailAt(0.2, 0.04);
      final (behind, _) = spark.offsetAt(0.16);
      expect(tail, behind);
    });

    test('a faster spark draws a longer streak', () {
      double streak(double speed) {
        final s = SparkMotion.launch(0, speed, drag);
        final (head, _) = s.offsetAt(0.1);
        final (tail, _) = s.tailAt(0.1, 0.04);
        return head - tail;
      }

      expect(streak(18), greaterThan(streak(9)));
    });

    test('zero streak time collapses the streak to the head', () {
      expect(spark.tailAt(0.3, 0), spark.offsetAt(0.3));
    });
  });

  group('SparkAim.sideways', () {
    test('right cone is centred on 0, left cone on pi', () {
      expect(SparkAim.sideways(right: true, spread: 0.6, unit: 0.5), 0);
      expect(
        SparkAim.sideways(right: false, spread: 0.6, unit: 0.5),
        closeTo(math.pi, 1e-12),
      );
    });

    test('angles stay within the spread', () {
      for (final unit in [0.0, 0.25, 0.999]) {
        final a = SparkAim.sideways(right: true, spread: 0.6, unit: unit);
        expect(a.abs(), lessThanOrEqualTo(0.6));
        expect(math.cos(a), greaterThan(0), reason: 'must head right');
      }
    });

    test('zero spread shoots exactly horizontally', () {
      expect(SparkAim.sideways(right: true, spread: 0, unit: 0.9), 0);
    });
  });
}
