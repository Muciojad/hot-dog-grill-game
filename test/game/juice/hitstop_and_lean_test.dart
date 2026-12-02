import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/juice/hitstop_clock.dart';
import 'package:hot_dog_grill/game/juice/sausage_lean.dart';

void main() {
  group('HitstopClock', () {
    test('idle clock runs at full speed', () {
      final clock = HitstopClock(slowScale: 0.05);
      expect(clock.isActive, isFalse);
      expect(clock.timeScale, 1);
    });

    test('slows down after a trigger and recovers after its real duration', () {
      final clock = HitstopClock(slowScale: 0.05)..trigger(0.07);
      expect(clock.timeScale, 0.05);
      clock.advance(0.05);
      expect(clock.timeScale, 0.05);
      clock.advance(0.02);
      expect(clock.timeScale, 1);
    });

    test('scale 0 still ends on schedule (real time is not scaled)', () {
      final clock = HitstopClock(slowScale: 0)..trigger(0.1);
      for (var i = 0; i < 7; i++) {
        clock.advance(1 / 60);
      }
      expect(clock.isActive, isFalse);
    });

    test('overlapping triggers take the longer remainder, not the sum', () {
      final clock = HitstopClock(slowScale: 0.1)
        ..trigger(0.1)
        ..advance(0.06)
        ..trigger(0.07);
      clock.advance(0.069);
      expect(clock.isActive, isTrue);
      clock.advance(0.001);
      expect(clock.isActive, isFalse);
    });

    test('a shorter trigger does not cut a running hitstop', () {
      final clock = HitstopClock(slowScale: 0.1)
        ..trigger(0.2)
        ..trigger(0.01)
        ..advance(0.1);
      expect(clock.isActive, isTrue);
    });

    test('zero-length trigger, zero and NaN dt change nothing', () {
      final clock = HitstopClock(slowScale: 0.1)..trigger(0);
      expect(clock.isActive, isFalse);
      clock
        ..trigger(0.05)
        ..advance(0)
        ..advance(double.nan);
      expect(clock.isActive, isTrue);
    });
  });

  group('SausageLean', () {
    const lean = SausageLean(radPerMps: 0.04, maxRad: 0.22);

    test('at rest the sausage stands straight', () {
      expect(lean.angleFor(0), 0);
    });

    test('lean follows the sign of vx symmetrically', () {
      expect(lean.angleFor(2), closeTo(0.08, 1e-12));
      expect(lean.angleFor(-2), closeTo(-0.08, 1e-12));
    });

    test('fast rolling is clamped to maxRad', () {
      expect(lean.angleFor(100), 0.22);
      expect(lean.angleFor(-100), -0.22);
    });

    test('invalid velocity → no lean', () {
      expect(lean.angleFor(double.nan), 0);
      expect(lean.angleFor(double.infinity), 0);
    });
  });
}
