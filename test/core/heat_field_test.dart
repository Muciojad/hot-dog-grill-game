import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/simulation/heat_field.dart';

/// Values from the §4.1 contract — independent of the asset (balance changes
/// in JSON do not break field logic tests).
HeatConfig _config({
  double baseHeat = 1.0,
  double noiseAmplitude = 0.45,
  double flareUpDurationSec = 1.0,
  double zoneHalfWidth = 0.25,
}) => HeatConfig(
  cellCount: 16,
  baseCookRate: 0.16,
  baseHeat: baseHeat,
  noiseAmplitude: noiseAmplitude,
  flareUpHeatMultiplier: 3.4,
  flareUpDurationSec: flareUpDurationSec,
  flareUpZoneHalfWidthNorm: zoneHalfWidth,
  flareUpStartRound: 3,
);

HeatField _field({HeatConfig? config, int seed = 7}) =>
    HeatField(config: config ?? _config(), random: math.Random(seed));

/// interval 2 s, telegraph 0.5 s; with active 1 s: Idle [0,2) → Telegraph
/// [2,2.5) → Active [2.5,3.5) → Idle [3.5,4) → Telegraph from 4.0.
const _flares = FlaresEnabled(intervalSec: 2, telegraphSec: 0.5);

void _tickFor(HeatField field, double seconds, {double step = 0.25}) {
  for (var t = 0.0; t < seconds - 1e-12; t += step) {
    field.tick(step);
  }
}

void main() {
  group('value ranges', () {
    test('cells stay in [base-amp, base+amp] without flares', () {
      final field = _field()
        ..startRound(noiseSpeed: 1.5, flare: const FlaresDisabled());
      for (var i = 0; i < 400; i++) {
        field.tick(0.05);
        for (final h in field.cells) {
          expect(h, inInclusiveRange(0.55 - 1e-12, 1.45 + 1e-12));
        }
      }
    });

    test('cells never exceed (base+amp)·multiplier with flares', () {
      final field = _field()..startRound(noiseSpeed: 1.5, flare: _flares);
      var sawActive = false;
      for (var i = 0; i < 400; i++) {
        field.tick(0.05);
        sawActive |= field.flarePhase is FlareActive;
        for (final h in field.cells) {
          expect(h, inInclusiveRange(0.55 - 1e-12, 1.45 * 3.4 + 1e-12));
        }
      }
      expect(sawActive, isTrue);
    });

    test('amplitude above base clamps heat to 0, never negative', () {
      final field = _field(config: _config(noiseAmplitude: 3.0))
        ..startRound(noiseSpeed: 1.0, flare: const FlaresDisabled());
      var sawZero = false;
      for (var i = 0; i < 400; i++) {
        field.tick(0.05);
        expect(field.cells.every((h) => h >= 0), isTrue);
        sawZero |= field.cells.any((h) => h == 0);
      }
      expect(sawZero, isTrue);
    });
  });

  group('determinism', () {
    test('same seed and dt sequence → bitwise identical state', () {
      final a = _field(seed: 42)..startRound(noiseSpeed: 0.85, flare: _flares);
      final b = _field(seed: 42)..startRound(noiseSpeed: 0.85, flare: _flares);
      for (var i = 0; i < 300; i++) {
        a.tick(0.016);
        b.tick(0.016);
        expect(a.cells, b.cells);
        expect(a.flarePhase.toString(), b.flarePhase.toString());
      }
    });

    test('different seed → different heat map', () {
      expect(_field(seed: 1).cells, isNot(_field(seed: 2).cells));
    });

    test('different seed → different flare zone', () {
      double zoneFor(int seed) {
        final field = _field(seed: seed)
          ..startRound(noiseSpeed: 0, flare: _flares);
        _tickFor(field, 2.0);
        return (field.flarePhase as FlareTelegraph).zoneCenter;
      }

      expect(zoneFor(1), isNot(zoneFor(2)));
    });

    test('dt spanning many full cycles matches small steps', () {
      // 101.3 s ≈ 50 cycles of 2 s — exercises the full-cycle skip path.
      final big = _field()..startRound(noiseSpeed: 1.0, flare: _flares);
      final small = _field()..startRound(noiseSpeed: 1.0, flare: _flares);

      big.tick(101.3);
      for (var i = 0; i < 10130; i++) {
        small.tick(0.01);
      }

      expect(big.flarePhase.runtimeType, small.flarePhase.runtimeType);
      expect(
        big.flarePhase.elapsedSec,
        closeTo(small.flarePhase.elapsedSec, 1e-6),
      );
      expect(
        (big.flarePhase as FlareZonePhase).zoneCenter,
        (small.flarePhase as FlareZonePhase).zoneCenter,
      );
    });

    test('one large dt equals many small steps', () {
      final big = _field()..startRound(noiseSpeed: 1.0, flare: _flares);
      final small = _field()..startRound(noiseSpeed: 1.0, flare: _flares);

      big.tick(10.3);
      for (var i = 0; i < 1030; i++) {
        small.tick(0.01);
      }

      expect(big.flarePhase, isA<FlareZonePhase>());
      expect(small.flarePhase, isA<FlareZonePhase>());
      final p = big.flarePhase as FlareZonePhase;
      final q = small.flarePhase as FlareZonePhase;
      expect(p.runtimeType, q.runtimeType);
      expect(p.zoneCenter, q.zoneCenter);
      expect(p.elapsedSec, closeTo(q.elapsedSec, 1e-9));
      for (var i = 0; i < 16; i++) {
        expect(big.cells[i], closeTo(small.cells[i], 1e-9));
      }
    });
  });

  group('noise drift', () {
    test('zero noiseSpeed and no flares → static field', () {
      final field = _field()
        ..startRound(noiseSpeed: 0, flare: const FlaresDisabled());
      final before = List<double>.of(field.cells);
      _tickFor(field, 5);
      expect(field.cells, before);
    });

    test('positive noiseSpeed moves hot zones', () {
      final field = _field()
        ..startRound(noiseSpeed: 0.35, flare: const FlaresDisabled());
      final before = List<double>.of(field.cells);
      field.tick(0.5);
      expect(field.cells, isNot(before));
    });
  });

  group('heatAt / sampleSausage', () {
    late HeatField field;
    setUp(() => field = _field()..startRound(noiseSpeed: 0, flare: _flares));

    test('cell center returns exact cell value', () {
      for (var i = 0; i < 16; i++) {
        expect(field.heatAt(field.cellCenterX(i)), field.cells[i]);
      }
    });

    test('midpoint between centers is the mean of both cells', () {
      final x = (field.cellCenterX(4) + field.cellCenterX(5)) / 2;
      expect(
        field.heatAt(x),
        closeTo((field.cells[4] + field.cells[5]) / 2, 1e-12),
      );
    });

    test('edges and off-grill x clamp to outermost cells', () {
      expect(field.heatAt(-1), field.cells.first);
      expect(field.heatAt(-5), field.cells.first);
      expect(field.heatAt(1), field.cells.last);
      expect(field.heatAt(5), field.cells.last);
    });

    test('NaN x is rejected', () {
      expect(() => field.heatAt(double.nan), throwsArgumentError);
    });

    test('sampleSausage averages both ends and the middle', () {
      const x = 0.3;
      const h = 0.08;
      final expected =
          (field.heatAt(x - h) + field.heatAt(x) + field.heatAt(x + h)) / 3;
      expect(field.sampleSausage(x, h), closeTo(expected, 1e-12));
    });

    test('sampleSausage at the wall uses clamped samples', () {
      final expected = (field.cells.first * 2 + field.heatAt(-0.92)) / 3;
      expect(field.sampleSausage(-1, 0.08), closeTo(expected, 1e-12));
    });

    test('cells view is read-only', () {
      expect(() => field.cells[0] = 9, throwsUnsupportedError);
    });
  });

  group('flare cycle', () {
    // Without noise heat = baseHeat, so the flare effect is easy to read.
    HeatField flat() =>
        _field(config: _config(noiseAmplitude: 0))
          ..startRound(noiseSpeed: 1, flare: _flares);

    test('full cycle Idle → Telegraph → Active → Idle → Telegraph', () {
      final field = flat();
      expect(field.flarePhase, isA<FlareIdle>());
      _tickFor(field, 1.75);
      expect(field.flarePhase, isA<FlareIdle>());
      _tickFor(field, 0.25); // t = 2.0
      expect(field.flarePhase, isA<FlareTelegraph>());
      final zone = (field.flarePhase as FlareTelegraph).zoneCenter;
      _tickFor(field, 0.5); // t = 2.5
      expect(field.flarePhase, isA<FlareActive>());
      expect((field.flarePhase as FlareActive).zoneCenter, zone);
      _tickFor(field, 1.0); // t = 3.5
      expect(field.flarePhase, isA<FlareIdle>());
      _tickFor(field, 0.25); // t = 3.75
      expect(field.flarePhase, isA<FlareIdle>());
      _tickFor(field, 0.25); // t = 4.0
      expect(field.flarePhase, isA<FlareTelegraph>());
    });

    test('telegraph does not change heat', () {
      final field = flat();
      _tickFor(field, 2.25);
      expect(field.flarePhase, isA<FlareTelegraph>());
      expect(field.cells.every((h) => h == 1.0), isTrue);
    });

    test('active heats only the zone, peaking near its center', () {
      final field = flat();
      _tickFor(field, 3.0);
      final active = field.flarePhase as FlareActive;
      for (var i = 0; i < 16; i++) {
        final distance = (field.cellCenterX(i) - active.zoneCenter).abs();
        final h = field.cells[i];
        if (distance >= 0.25) {
          expect(h, 1.0, reason: 'cell $i outside zone');
        } else {
          expect(h, greaterThan(1.0), reason: 'cell $i inside zone');
          expect(h, lessThanOrEqualTo(3.4));
        }
      }
    });

    test('soft edge: heat falls off monotonically from zone center', () {
      final field = _field(config: _config(noiseAmplitude: 0, zoneHalfWidth: 1))
        ..startRound(noiseSpeed: 0, flare: _flares);
      _tickFor(field, 3.0);
      final c = (field.flarePhase as FlareActive).zoneCenter;
      final byDistance = List<int>.generate(16, (i) => i)
        ..sort(
          (a, b) => (field.cellCenterX(a) - c).abs().compareTo(
            (field.cellCenterX(b) - c).abs(),
          ),
        );
      for (var j = 1; j < byDistance.length; j++) {
        expect(
          field.cells[byDistance[j]],
          lessThanOrEqualTo(field.cells[byDistance[j - 1]]),
        );
      }
    });

    test('progress runs 0 → 1 within a phase', () {
      final field = flat();
      _tickFor(field, 2.25);
      expect((field.flarePhase as FlareTelegraph).progress, closeTo(0.5, 1e-9));
    });

    test('telegraph + active longer than interval → no overlap, queued', () {
      // interval 1, telegraph 0.5, active 1 → Idle [0,1) T [1,1.5)
      // A [1.5,2.5) T from 2.5 (not from 2.0).
      final field = _field(config: _config(noiseAmplitude: 0))
        ..startRound(
          noiseSpeed: 0,
          flare: const FlaresEnabled(intervalSec: 1, telegraphSec: 0.5),
        );
      _tickFor(field, 2.25);
      expect(field.flarePhase, isA<FlareActive>());
      _tickFor(field, 0.25); // t = 2.5
      expect(field.flarePhase, isA<FlareTelegraph>());
    });

    test('disabled flares never telegraph or activate', () {
      final field = _field()
        ..startRound(noiseSpeed: 1.5, flare: const FlaresDisabled());
      for (var i = 0; i < 2000; i++) {
        field.tick(0.05);
        expect(field.flarePhase, isA<FlareIdle>());
      }
      field.tick(1e6);
      expect(field.flarePhase, isA<FlareIdle>());
    });

    test('huge dt with flares enabled finishes and lands in a valid phase', () {
      final field = _field()..startRound(noiseSpeed: 1, flare: _flares);
      final watch = Stopwatch()..start();
      field.tick(1e6);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      // Phase did not overflow: 0 <= elapsed < duration.
      expect(field.flarePhase.elapsedSec, greaterThanOrEqualTo(0));
      expect(field.flarePhase.remainingSec, greaterThan(0));
    });

    test('telegraph longer than interval chains flares without overlap', () {
      // interval 0.5 < telegraph 1 → Idle [0,0.5) T [0.5,1.5) A [1.5,2.5)
      // T from 2.5 (zero gap).
      final field = _field(config: _config(noiseAmplitude: 0))
        ..startRound(
          noiseSpeed: 0,
          flare: const FlaresEnabled(intervalSec: 0.5, telegraphSec: 1),
        );
      _tickFor(field, 1.25);
      expect(field.flarePhase, isA<FlareTelegraph>());
      _tickFor(field, 1.0); // t = 2.25
      expect(field.flarePhase, isA<FlareActive>());
      _tickFor(field, 0.25); // t = 2.5
      expect(field.flarePhase, isA<FlareTelegraph>());
      expect(field.flarePhase.elapsedSec, 0);
    });

    test('single dt landing exactly on a phase boundary enters next phase', () {
      final a = flat()..tick(2.0);
      expect(a.flarePhase, isA<FlareTelegraph>());
      expect(a.flarePhase.elapsedSec, 0);

      final b = flat()..tick(2.5);
      expect(b.flarePhase, isA<FlareActive>());
      expect(b.flarePhase.elapsedSec, 0);

      final c = flat()..tick(3.5);
      expect(c.flarePhase, isA<FlareIdle>());
    });

    test('startRound during Active removes the flare heat at once', () {
      final field = flat();
      _tickFor(field, 3.0);
      expect(field.flarePhase, isA<FlareActive>());
      expect(field.cells.any((h) => h > 1.0), isTrue);
      field.startRound(noiseSpeed: 1, flare: _flares);
      expect(field.flarePhase, isA<FlareIdle>());
      expect(field.cells.every((h) => h == 1.0), isTrue);
    });

    test('startRound resets the flare clock mid-cycle', () {
      final field = flat();
      _tickFor(field, 2.25);
      expect(field.flarePhase, isA<FlareTelegraph>());
      field.startRound(noiseSpeed: 1, flare: _flares);
      expect(field.flarePhase, isA<FlareIdle>());
      expect(field.flarePhase.elapsedSec, 0);
      expect(field.cells.every((h) => h == 1.0), isTrue);
    });
  });

  group('input validation', () {
    test('dt = 0 leaves state unchanged', () {
      final field = _field()..startRound(noiseSpeed: 1, flare: _flares);
      _tickFor(field, 1);
      final cells = List<double>.of(field.cells);
      final phase = field.flarePhase.toString();
      field.tick(0);
      expect(field.cells, cells);
      expect(field.flarePhase.toString(), phase);
    });

    for (final dt in [-0.01, double.nan, double.infinity]) {
      test('dt = $dt is rejected', () {
        expect(() => _field().tick(dt), throwsArgumentError);
      });
    }

    test('negative noiseSpeed is rejected', () {
      expect(
        () =>
            _field().startRound(noiseSpeed: -1, flare: const FlaresDisabled()),
        throwsArgumentError,
      );
    });

    for (final interval in [0.0, double.nan, double.infinity]) {
      test('flare intervalSec = $interval is rejected', () {
        expect(
          () => _field().startRound(
            noiseSpeed: 1,
            flare: FlaresEnabled(intervalSec: interval, telegraphSec: 0.5),
          ),
          throwsArgumentError,
        );
      });
    }

    test('zero flareUpDurationSec is rejected when flares start', () {
      final field = _field(config: _config(flareUpDurationSec: 0));
      expect(
        () => field.startRound(noiseSpeed: 1, flare: _flares),
        throwsArgumentError,
      );
    });

    test('zero-length telegraph is rejected (would loop forever)', () {
      expect(
        () => _field().startRound(
          noiseSpeed: 1,
          flare: const FlaresEnabled(intervalSec: 1, telegraphSec: 0),
        ),
        throwsArgumentError,
      );
    });
  });

  group('burning grease', () {
    const strength = GreaseStrength(dripScale: 1, heatMultiplier: 2);
    const cell8 = 0.0625;

    GreaseField grease({int cellCount = 16}) => GreaseField(
      config: const GreaseConfig(
        igniteAfterSec: 1.0,
        soakDecayPerSec: 2.0,
        fireRampSec: 0.4,
        burnoutSec: 1.5,
        dripScaleRange: Range(1.0, 1.43),
        heatMultiplierRange: Range(1.5, 2.0),
        combinedHeatMultiplierCap: 4.0,
      ),
      cellCount: cellCount,
      sausageHalfWidth: 0.09,
    );

    HeatField greasyField({HeatConfig? config}) =>
        HeatField(
          config: config ?? _config(noiseAmplitude: 0),
          random: math.Random(7),
          grease: grease(),
        )..startRound(
          noiseSpeed: 0,
          flare: const FlaresDisabled(),
          grease: strength,
        );

    /// Ignition after 1.0 s, full fire 0.4 s later.
    void standOnCell8(HeatField field) {
      for (var i = 0; i < 12; i++) {
        field.tick(0.125, dripX: cell8);
      }
    }

    test('full fire multiplies the cell heat; other cells stay flat', () {
      final field = greasyField();
      standOnCell8(field);

      expect(field.cells[8], 2.0);
      expect(field.cells[0], 1.0);
      expect(field.sampleSausage(cell8, 0.09), greaterThan(1.0));
    });

    test('reports the ignition position for one tick', () {
      final field = greasyField();
      for (var i = 0; i < 7; i++) {
        field.tick(0.125, dripX: cell8);
        expect(field.greaseIgnitedAt, isNull);
      }
      field.tick(0.125, dripX: cell8);
      expect(field.greaseIgnitedAt, cell8);
      field.tick(0.125, dripX: cell8);
      expect(field.greaseIgnitedAt, isNull);
    });

    test('without drip the heat equals a field without grease', () {
      final plain = _field()..startRound(noiseSpeed: 1, flare: _flares);
      final greasy = HeatField(
        config: _config(),
        random: math.Random(7),
        grease: grease(),
      )..startRound(noiseSpeed: 1, flare: _flares, grease: strength);
      for (var i = 0; i < 200; i++) {
        plain.tick(0.05);
        greasy.tick(0.05);
        expect(greasy.cells, plain.cells);
      }
    });

    test('flare × grease never exceeds the combined cap', () {
      final field = HeatField(
        config: _config(),
        random: math.Random(7),
        grease: grease(),
      )..startRound(noiseSpeed: 1.5, flare: _flares, grease: strength);
      for (var i = 0; i < 2000; i++) {
        field.tick(0.02, dripX: cell8);
        for (final h in field.cells) {
          expect(h, lessThanOrEqualTo(1.45 * 4.0 + 1e-12));
        }
      }
    });

    test('dt spikes with flares and grease stay under the combined cap', () {
      final field = HeatField(
        config: _config(),
        random: math.Random(7),
        grease: grease(),
      )..startRound(noiseSpeed: 1.5, flare: _flares, grease: strength);
      for (var i = 0; i < 40; i++) {
        field.tick(i.isEven ? 5 : 0.3, dripX: cell8);
        for (final h in field.cells) {
          expect(h, lessThanOrEqualTo(1.45 * 4.0 + 1e-12));
        }
      }
    });

    test('clearGrease puts the heat back immediately', () {
      final field = greasyField();
      standOnCell8(field);
      field.clearGrease();

      expect(field.cells, everyElement(1.0));
    });

    test('rejects a grease field with a different cell count', () {
      expect(
        () => HeatField(
          config: _config(),
          random: math.Random(7),
          grease: grease(cellCount: 8),
        ),
        throwsArgumentError,
      );
    });
  });
}
