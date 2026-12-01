import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/view_mapping.dart';

void main() {
  group('CoalGlowLook.opacityFor', () {
    const look = CoalGlowLook(
      restHeat: 1,
      fullHeat: 3.4,
      zoneHalfWidth: 0.25,
      restOpacity: 0.5,
    );

    test('cold, negative or NaN heat → no glow', () {
      expect(look.opacityFor(0), 0);
      expect(look.opacityFor(-0.5), 0);
      expect(look.opacityFor(double.nan), 0);
    });

    test('normal coals glow at restOpacity, a full flare at 1', () {
      expect(look.opacityFor(1), closeTo(0.5, 1e-12));
      expect(look.opacityFor(3.4), 1);
    });

    test('hotter than a full flare is clamped to 1', () {
      expect(look.opacityFor(10), 1);
      expect(look.opacityFor(double.infinity), 1);
    });

    test(
      '1× flare multiplier (fullHeat == restHeat): rest still at restOpacity',
      () {
        const flat = CoalGlowLook(
          restHeat: 1,
          fullHeat: 1,
          zoneHalfWidth: 0.25,
          restOpacity: 0.5,
        );
        expect(flat.opacityFor(1), closeTo(0.5, 1e-12));
        expect(flat.opacityFor(1.2), 1);
      },
    );

    test('monotonic and continuous across restHeat', () {
      var previous = look.opacityFor(0);
      for (var heat = 0.0; heat <= 4; heat += 0.01) {
        final opacity = look.opacityFor(heat);
        expect(opacity, greaterThanOrEqualTo(previous), reason: 'heat $heat');
        expect(opacity - previous, lessThan(0.05), reason: 'heat $heat');
        previous = opacity;
      }
    });
  });

  group('CoalGlowLook.zoneWeight', () {
    const look = CoalGlowLook(restHeat: 1, fullHeat: 3.4, zoneHalfWidth: 0.25);

    test('1 at the zone center, 0 at and beyond its edge', () {
      expect(look.zoneWeight(0.3, 0.3), 1);
      expect(look.zoneWeight(0.55, 0.3), 0);
      expect(look.zoneWeight(-0.9, 0.3), 0);
    });

    test('symmetric and between 0 and 1 inside the zone', () {
      final weight = look.zoneWeight(0.4, 0.3);
      expect(weight, inExclusiveRange(0, 1));
      expect(look.zoneWeight(0.2, 0.3), closeTo(weight, 1e-12));
    });

    test('zero zone width highlights nothing', () {
      const flat = CoalGlowLook(restHeat: 1, fullHeat: 3.4, zoneHalfWidth: 0);
      expect(flat.zoneWeight(0.3, 0.3), 0);
    });
  });

  group('CoalGlowLook.telegraphPulse', () {
    const look = CoalGlowLook(
      restHeat: 1,
      fullHeat: 3.4,
      zoneHalfWidth: 0.25,
      telegraphBlinks: 2,
    );

    test('dark at the start and end of the telegraph', () {
      expect(look.telegraphPulse(0), closeTo(0, 1e-12));
      expect(look.telegraphPulse(1), closeTo(0, 1e-12));
    });

    test('peaks once per blink', () {
      for (final peak in [1 / 4, 3 / 4]) {
        expect(look.telegraphPulse(peak), closeTo(1, 1e-12));
      }
      expect(look.telegraphPulse(1 / 2), closeTo(0, 1e-12));
    });

    test('out-of-range or NaN progress stays in [0, 1]', () {
      expect(look.telegraphPulse(-1), closeTo(0, 1e-12));
      expect(look.telegraphPulse(2), closeTo(0, 1e-12));
      expect(look.telegraphPulse(double.nan), 0);
    });
  });

  group('SausageLook.layersFor', () {
    const look = SausageLook(burntWarningOpacity: 0.3);
    const min = 0.7;
    const max = 1.0;

    SausageLayers at(double doneness) =>
        look.layersFor(doneness, targetMin: min, targetMax: max);

    test('raw sausage shows no cooked or burnt layer', () {
      expect(at(0), (cooked: 0.0, burnt: 0.0));
      expect(at(double.nan), (cooked: 0.0, burnt: 0.0));
    });

    test('fully cooked on entering the golden window', () {
      expect(at(min / 2).cooked, closeTo(0.5, 1e-12));
      expect(at(min).cooked, 1);
      expect(at(min).burnt, 0);
    });

    test('burnt stays hidden up to the window middle', () {
      expect(at((min + max) / 2).burnt, 0);
    });

    test('burnt warning reaches burntWarningOpacity at targetMax', () {
      expect(at(max).burnt, closeTo(0.3, 1e-12));
    });

    test('past targetMax the sausage is fully burnt', () {
      expect(at(max + 0.001).burnt, 1);
      expect(at(1.5), (cooked: 1.0, burnt: 1.0));
    });

    test('both layers are monotonic in doneness', () {
      var previous = at(0);
      for (var d = 0.0; d <= 1.3; d += 0.005) {
        final layers = at(d);
        expect(layers.cooked, greaterThanOrEqualTo(previous.cooked));
        expect(layers.burnt, greaterThanOrEqualTo(previous.burnt));
        previous = layers;
      }
    });
  });
}
