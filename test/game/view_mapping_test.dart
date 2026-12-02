import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/flare_cycle.dart';
import 'package:hot_dog_grill/game/view_mapping.dart';

void main() {
  group('CoalGlowLook.intensityFor', () {
    const look = CoalGlowLook(
      restHeat: 1,
      fullHeat: 3.4,
      zoneHalfWidth: 0.25,
      restLevel: 0.5,
    );

    test('cold, negative or NaN heat → no glow', () {
      expect(look.intensityFor(0), 0);
      expect(look.intensityFor(-0.5), 0);
      expect(look.intensityFor(double.nan), 0);
    });

    test('normal coals glow at restLevel, a full flare at 1', () {
      expect(look.intensityFor(1), closeTo(0.5, 1e-12));
      expect(look.intensityFor(3.4), 1);
    });

    test('hotter than a full flare is clamped to 1', () {
      expect(look.intensityFor(10), 1);
      expect(look.intensityFor(double.infinity), 1);
    });

    test(
      '1× flare multiplier (fullHeat == restHeat): rest still at restLevel',
      () {
        const flat = CoalGlowLook(
          restHeat: 1,
          fullHeat: 1,
          zoneHalfWidth: 0.25,
          restLevel: 0.5,
        );
        expect(flat.intensityFor(1), closeTo(0.5, 1e-12));
        expect(flat.intensityFor(1.2), 1);
      },
    );

    test('monotonic and continuous across restHeat', () {
      var previous = look.intensityFor(0);
      for (var heat = 0.0; heat <= 4; heat += 0.01) {
        final opacity = look.intensityFor(heat);
        expect(opacity, greaterThanOrEqualTo(previous), reason: 'heat $heat');
        expect(opacity - previous, lessThan(0.05), reason: 'heat $heat');
        previous = opacity;
      }
    });
  });

  group('CoalGlowLook.flareGlow', () {
    const look = CoalGlowLook(
      restHeat: 1,
      fullHeat: 3.4,
      zoneHalfWidth: 0.25,
      telegraphPeak: 0.6,
      telegraphPulseDepth: 0.4,
    );

    FlareTelegraph telegraph(double elapsed, {double center = 0.3}) =>
        FlareTelegraph(zoneCenter: center, elapsedSec: elapsed, durationSec: 2);

    test('idle grill has no flare glow', () {
      final glow = look.flareGlow(
        const FlareIdle(elapsedSec: 1, durationSec: 4),
      );
      expect(glow.telegraph, 0);
      expect(glow.active, 0);
    });

    test('telegraph starts dark and ends at telegraphPeak', () {
      expect(look.flareGlow(telegraph(0)).telegraph, closeTo(0, 1e-12));
      expect(look.flareGlow(telegraph(2)).telegraph, closeTo(0.6, 1e-12));
    });

    test('telegraph stays in [0, peak], never activates and rises overall', () {
      var firstHalf = 0.0;
      var secondHalf = 0.0;
      for (var i = 0; i <= 200; i++) {
        final t = i / 100;
        final glow = look.flareGlow(telegraph(t));
        expect(glow.telegraph, inInclusiveRange(0, 0.6 + 1e-12));
        expect(glow.active, 0);
        if (t < 1) {
          firstHalf += glow.telegraph;
        } else {
          secondHalf += glow.telegraph;
        }
      }
      expect(secondHalf, greaterThan(firstHalf * 2));
    });

    test('telegraph pulses: the level dips at least once on the way up', () {
      var dipped = false;
      var previous = 0.0;
      for (var i = 1; i <= 200; i++) {
        final level = look.flareGlow(telegraph(i / 100)).telegraph;
        if (level < previous - 1e-9) dipped = true;
        previous = level;
      }
      expect(dipped, isTrue);
    });

    test('telegraph past its duration stays at the peak, within [0, 1]', () {
      final glow = look.flareGlow(telegraph(5));
      expect(glow.telegraph, closeTo(0.6, 1e-12));
    });

    test('zero-length telegraph counts as finished: peak, still in [0, 1]', () {
      final glow = look.flareGlow(
        const FlareTelegraph(zoneCenter: 0, elapsedSec: 0, durationSec: 0),
      );
      expect(glow.telegraph, closeTo(0.6, 1e-12));
    });

    test('active flare burns at full level in its zone', () {
      final glow = look.flareGlow(
        const FlareActive(zoneCenter: -0.7, elapsedSec: 0.5, durationSec: 1),
      );
      expect(glow.active, 1);
      expect(glow.telegraph, 0);
      expect(glow.zoneCenter, -0.7);
    });

    test('zone center passes through for the telegraph', () {
      expect(look.flareGlow(telegraph(1, center: 0.9)).zoneCenter, 0.9);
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
