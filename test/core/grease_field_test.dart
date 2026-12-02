import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/simulation/heat_field.dart';

/// Values independent of the asset; `_step` is exact in binary, so tick sums
/// hit the thresholds exactly.
const _step = 0.125;
const _frame = 1 / 60;
const _halfWidth = 0.09;

/// Centers of 16 cells: cell 8 = 0.0625, cell 7 = -0.0625.
const _cell8 = 0.0625;
const _far = -0.9;

GreaseConfig _config({double soakDecayPerSec = 2.0}) => GreaseConfig(
  igniteAfterSec: 1.0,
  soakDecayPerSec: soakDecayPerSec,
  fireRampSec: 0.4,
  burnoutSec: 1.5,
  dripScaleRange: const Range(1.0, 1.43),
  heatMultiplierRange: const Range(1.5, 2.0),
  combinedHeatMultiplierCap: 4.0,
);

GreaseField _field({
  double soakDecayPerSec = 2.0,
  GreaseStrength strength = const GreaseStrength(
    dripScale: 1,
    heatMultiplier: 2,
  ),
}) => GreaseField(
  config: _config(soakDecayPerSec: soakDecayPerSec),
  cellCount: 16,
  sausageHalfWidth: _halfWidth,
)..setStrength(strength);

void _stand(GreaseField f, double? x, int ticks, {double dt = _step}) {
  for (var i = 0; i < ticks; i++) {
    f.tick(dt, dripX: x);
  }
}

List<int> _burning(GreaseField f) => [
  for (var i = 0; i < f.cellCount; i++)
    if (f.isBurning(i)) i,
];

/// Stands on cell 8 until ignition, then until full fire.
GreaseField _fullFireOnCell8() {
  final f = _field();
  _stand(f, _cell8, 8 + 4);
  expect(f.fire[8], 1.0);
  return f;
}

void main() {
  group('ignition', () {
    test('standing past igniteAfterSec ignites only the cells under it', () {
      final f = _field();
      _stand(f, _cell8, 63, dt: _frame);

      expect(_burning(f), [8]);
    });

    test('one step short of the threshold does not ignite; the next does', () {
      final f = _field();
      _stand(f, _cell8, 7);
      expect(_burning(f), isEmpty);
      expect(f.ignitedAt, isNull);

      f.tick(_step, dripX: _cell8);
      expect(_burning(f), [8]);
      expect(f.ignitedAt, _cell8);
    });

    test('ignitedAt reports only the tick of ignition', () {
      final f = _field();
      _stand(f, _cell8, 8);
      f.tick(_step, dripX: _cell8);

      expect(f.ignitedAt, isNull);
    });

    test('a sausage on a cell border drips on and ignites both cells', () {
      final f = _field();
      _stand(f, 0, 8);

      expect(_burning(f), [7, 8]);
      expect(f.ignitedAt, closeTo(0, 1e-12));
    });

    test('a sausage narrower than a cell still drips on the cell under it', () {
      // 8 cells (width 0.25): no center lies within ±0.09 of x = 0.
      final f = GreaseField(
        config: _config(),
        cellCount: 8,
        sausageHalfWidth: _halfWidth,
      )..setStrength(GreaseStrength.inert);
      _stand(f, 0, 8);

      expect(_burning(f), [4]);
    });

    test('a higher dripScale ignites sooner', () {
      final f = _field(
        strength: const GreaseStrength(dripScale: 2, heatMultiplier: 2),
      );
      _stand(f, _cell8, 4);

      expect(_burning(f), [8]);
    });

    test('rolling steadily across the grill ignites nothing, even at cap', () {
      final f = _field(
        strength: const GreaseStrength(dripScale: 1.43, heatMultiplier: 2),
      );
      // 0.4 norm/s = 2 m/s on a 10 m grill.
      for (var x = -0.8; x <= 0.8; x += 0.4 * _frame) {
        f.tick(_frame, dripX: x);
        expect(f.ignitedAt, isNull);
      }
      expect(_burning(f), isEmpty);
    });

    test('wiggling within one cell still ignites it', () {
      final f = _field();
      for (var i = 0; i < 70; i++) {
        f.tick(_frame, dripX: _cell8 + (i.isEven ? 0.03 : -0.03));
      }

      expect(f.isBurning(8), isTrue);
    });

    test('unlit grease soaks away while the sausage is elsewhere', () {
      final soaking = _field();
      final keeping = _field(soakDecayPerSec: 0);
      for (final f in [soaking, keeping]) {
        _stand(f, _cell8, 6);
        _stand(f, _far, 2);
        _stand(f, _cell8, 5);
      }

      expect(soaking.isBurning(8), isFalse);
      expect(keeping.isBurning(8), isTrue);
    });
  });

  group('fire', () {
    test('ramps up over fireRampSec instead of jumping to full', () {
      final f = _field();
      _stand(f, _cell8, 8);
      expect(f.fire[8], 0);

      final ramp = <double>[];
      for (var i = 0; i < 4; i++) {
        f.tick(_step, dripX: _cell8);
        ramp.add(f.fire[8]);
      }
      expect(ramp[0], closeTo(0.3125, 1e-12));
      expect(ramp[1], greaterThan(ramp[0]));
      expect(ramp[2], greaterThan(ramp[1]));
      expect(ramp[3], 1.0);
    });

    test('a puddle left right after ignition still flares up', () {
      final f = _field();
      _stand(f, _cell8, 8);
      _stand(f, _far, 2);

      expect(f.fire[8], greaterThan(0.5));
    });

    test('burns out linearly exactly burnoutSec after the sausage leaves', () {
      final f = _fullFireOnCell8();
      _stand(f, _far, 6);
      expect(f.fire[8], closeTo(0.5, 1e-12));

      _stand(f, _far, 5);
      expect(f.isBurning(8), isTrue);
      expect(f.fire[8], closeTo(1 / 12, 1e-12));

      f.tick(_step, dripX: _far);
      expect(f.isBurning(8), isFalse);
      expect(f.fire[8], 0);
    });

    test('after burning out, re-ignition needs a full stand again', () {
      final f = _fullFireOnCell8();
      _stand(f, _far, 12);
      _stand(f, _cell8, 7);
      expect(f.isBurning(8), isFalse);

      f.tick(_step, dripX: _cell8);
      expect(f.isBurning(8), isTrue);
    });

    test('returning to a dying puddle feeds it back to full fire', () {
      final f = _fullFireOnCell8();
      _stand(f, _far, 8);
      _stand(f, _cell8, 4);

      expect(f.fire[8], 1.0);
    });
  });

  group('heat multiplier', () {
    test(
      'a fully burning cell reaches the strength multiplier, never more',
      () {
        final f = _field();
        _stand(f, _cell8, 600, dt: 0.1);

        expect(f.heatMultiplierAt(8), 2.0);
        for (var i = 0; i < f.cellCount; i++) {
          expect(f.heatMultiplierAt(i), lessThanOrEqualTo(2.0));
        }
        expect(f.heatMultiplierAt(0), 1.0);
      },
    );

    test('stacking onto a flare is capped by combinedHeatMultiplierCap', () {
      final f = _fullFireOnCell8();

      expect(f.stackOnto(8, 3.4), 4.0);
      expect(f.stackOnto(8, 1.0), 2.0);
      expect(f.stackOnto(0, 3.4), 3.4);
    });

    test('nothing burns → multiplier 1 everywhere', () {
      final f = _field();

      for (var i = 0; i < f.cellCount; i++) {
        expect(f.heatMultiplierAt(i), 1.0);
      }
    });
  });

  group('time steps and input', () {
    test('dt = 0 changes nothing however often it is ticked', () {
      final f = _field();
      _stand(f, _cell8, 1000, dt: 0);

      expect(_burning(f), isEmpty);
      expect(f.fire, everyElement(0));
    });

    test('a dt spike keeps fire within [0, 1]', () {
      final f = _field()..tick(5, dripX: _cell8);
      expect(f.isBurning(8), isTrue);
      expect(f.fire, everyElement(inInclusiveRange(0, 1)));

      f.tick(100, dripX: _far);
      expect(f.isBurning(8), isFalse);
      expect(f.fire, everyElement(0));
    });

    test('a drip position off the grill is clamped to the edge cell', () {
      final f = _field();
      _stand(f, 5, 8);

      expect(_burning(f), [15]);
    });

    test('rejects NaN position, bad dt and invalid strength', () {
      final f = _field();

      expect(() => f.tick(_step, dripX: double.nan), throwsArgumentError);
      expect(() => f.tick(-0.1), throwsArgumentError);
      expect(() => f.tick(double.infinity), throwsArgumentError);
      expect(
        () => f.setStrength(
          const GreaseStrength(dripScale: 0, heatMultiplier: 2),
        ),
        throwsArgumentError,
      );
      expect(
        () => f.setStrength(
          const GreaseStrength(dripScale: 1, heatMultiplier: 0.9),
        ),
        throwsArgumentError,
      );
    });
  });

  group('determinism and reset', () {
    test('the same drip sequence yields identical state', () {
      final a = _field();
      final b = _field();
      for (final f in [a, b]) {
        for (var i = 0; i < 400; i++) {
          f.tick(_frame, dripX: 0.3 * (i % 90) / 90 - 0.1);
        }
      }

      expect(a.fire, b.fire);
      expect(_burning(a), _burning(b));
    });

    test('clear wipes fire and collected grease', () {
      final f = _fullFireOnCell8();
      _stand(f, 0.5, 6);
      f.clear();

      expect(_burning(f), isEmpty);
      expect(f.fire, everyElement(0));
      _stand(f, 0.5, 7);
      expect(_burning(f), isEmpty);
    });
  });
}
