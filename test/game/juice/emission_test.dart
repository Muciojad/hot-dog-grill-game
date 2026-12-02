import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/juice/emission_accumulator.dart';
import 'package:hot_dog_grill/game/juice/trail_rates.dart';

void main() {
  group('EmissionAccumulator', () {
    test('dt = 0 emits nothing', () {
      expect(EmissionAccumulator().take(100, 0), 0);
    });

    test('zero, negative and NaN rates emit nothing', () {
      final acc = EmissionAccumulator();
      expect(acc.take(0, 0.1), 0);
      expect(acc.take(-5, 0.1), 0);
      expect(acc.take(double.nan, 0.1), 0);
      expect(acc.take(double.infinity, 0.1), 0);
    });

    test('fractions carry over frames: 2.5/s over 4 × 0.1 s → 1', () {
      final acc = EmissionAccumulator();
      final total = [for (var i = 0; i < 4; i++) acc.take(2.5, 0.1)];
      expect(total, [0, 0, 0, 1]);
    });

    test('long-run average matches the rate', () {
      final acc = EmissionAccumulator();
      var total = 0;
      for (var i = 0; i < 600; i++) {
        total += acc.take(7, 1 / 60);
      }
      expect(total, inInclusiveRange(69, 70));
    });

    test('a clamped dt spike emits rate × dt, not a flood', () {
      expect(EmissionAccumulator().take(10, 0.05), 0);
      expect(EmissionAccumulator().take(100, 0.05), 5);
    });

    test('stopping the rate drops the carried fraction', () {
      final acc = EmissionAccumulator()..take(9, 0.1);
      acc.take(0, 0.1);
      expect(acc.take(9, 0.1), 0);
    });
  });

  group('TrailRates', () {
    const rates = TrailRates(
      steamPerSecAtBaseHeat: 5,
      baseHeat: 1,
      smokePerSecWhenBurnt: 8,
    );

    test('steam is proportional to heat', () {
      expect(rates.steamFor(1), 5);
      expect(rates.steamFor(3.4), closeTo(17, 1e-9));
    });

    test('cold, negative or invalid heat → no steam', () {
      expect(rates.steamFor(0), 0);
      expect(rates.steamFor(-1), 0);
      expect(rates.steamFor(double.nan), 0);
      expect(rates.steamFor(double.infinity), 0);
    });

    test('smoke follows the burnt layer, clamped to full opacity', () {
      expect(rates.smokeFor(0), 0);
      expect(rates.smokeFor(0.5), 4);
      expect(rates.smokeFor(1), 8);
      expect(rates.smokeFor(1.7), 8);
      expect(rates.smokeFor(double.nan), 0);
    });
  });
}
