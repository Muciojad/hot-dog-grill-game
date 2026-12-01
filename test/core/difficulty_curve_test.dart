import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/difficulty/difficulty_curve.dart';

/// Values from the §4.1 contract — independent of the asset, so balance
/// changes in JSON do not break curve logic tests.
DifficultyConfig _config({
  int maxRoundForFullScale = 30,
  int breathWavePeriod = 5,
  double breathWaveAmplitude = 0.08,
}) => DifficultyConfig(
  maxRoundForFullScale: maxRoundForFullScale,
  breathWavePeriod: breathWavePeriod,
  breathWaveAmplitude: breathWaveAmplitude,
  targetMinRange: const Range(0.68, 0.87),
  targetMaxRange: const Range(1.00, 0.96),
  roundTimeLimitRangeSec: const Range(11.0, 5.5),
  noiseSpeedRange: const Range(0.35, 1.50),
  flareUpIntervalRangeSec: const Range(4.2, 1.6),
  flareUpTelegraphRangeSec: const Range(0.90, 0.35),
  linearDampingRange: const Range(4.5, 2.2),
);

DifficultyCurve _curve({
  int maxRoundForFullScale = 30,
  int breathWavePeriod = 5,
  double breathWaveAmplitude = 0.08,
  int flareUpStartRound = 3,
}) => DifficultyCurve(
  difficulty: _config(
    maxRoundForFullScale: maxRoundForFullScale,
    breathWavePeriod: breathWavePeriod,
    breathWaveAmplitude: breathWaveAmplitude,
  ),
  flareUpStartRound: flareUpStartRound,
);

FlaresEnabled _flares(RoundParams p) => p.flare as FlaresEnabled;

void main() {
  group('scale checkpoints', () {
    test('sausage #1 → d = 0 and params at range starts', () {
      final curve = _curve();
      final p = curve.paramsFor(1);

      expect(curve.difficultyFor(1), 0.0);
      expect(p.targetMin, closeTo(0.68, 1e-9));
      expect(p.targetMax, closeTo(1.00, 1e-9));
      expect(p.timeLimitSec, closeTo(11.0, 1e-9));
      expect(p.noiseSpeed, closeTo(0.35, 1e-9));
      expect(p.linearDamping, closeTo(4.5, 1e-9));
      expect(p.flare, isA<FlaresDisabled>());
    });

    test('sausage #15 → d near mid-scale (lerp ± wave amplitude)', () {
      final d = _curve().difficultyFor(15);

      expect(d, inInclusiveRange(14 / 29 - 0.08, 14 / 29 + 0.08));
    });

    test('without wave #15 is a pure lerp of config ranges', () {
      final p = _curve(breathWaveAmplitude: 0).paramsFor(15);
      const t = 14 / 29;

      expect(p.targetMin, closeTo(0.68 + (0.87 - 0.68) * t, 1e-9));
      expect(p.timeLimitSec, closeTo(11.0 + (5.5 - 11.0) * t, 1e-9));
      expect(_flares(p).intervalSec, closeTo(4.2 + (1.6 - 4.2) * t, 1e-9));
    });

    test('sausage #30 → full base difficulty, wave only lowers d', () {
      final d = _curve().difficultyFor(30);

      // Computed by hand: phase 4/5 → 0.08·sin(1.6π) ≈ −0.0760845.
      expect(d, closeTo(0.9239155, 1e-6));
      expect(d, inInclusiveRange(1 - 0.08, 1.0));
    });

    test('without wave #30 → d exactly 1, #29 still below 1', () {
      final curve = _curve(breathWaveAmplitude: 0);

      expect(curve.difficultyFor(30), 1.0);
      expect(curve.difficultyFor(29), lessThan(1.0));
    });

    test('past full scale params repeat every wave period', () {
      final curve = _curve();

      expect(curve.paramsFor(100), curve.paramsFor(30));
      expect(curve.paramsFor(35), curve.paramsFor(30));
      expect(curve.paramsFor(31 + 5 * 40), curve.paramsFor(31));
    });

    test('wave peak past full scale is clamped to d = 1 (range ends)', () {
      final curve = _curve();
      // (round - 1) % 5 == 1 → sin(2π/5) > 0.
      final p = curve.paramsFor(32);

      expect(curve.difficultyFor(32), 1.0);
      expect(p.targetMin, closeTo(0.87, 1e-9));
      expect(p.targetMax, closeTo(0.96, 1e-9));
      expect(p.timeLimitSec, closeTo(5.5, 1e-9));
      expect(_flares(p).intervalSec, closeTo(1.6, 1e-9));
      expect(_flares(p).telegraphSec, closeTo(0.35, 1e-9));
    });
  });

  group('trend and breath wave', () {
    test('mean d per period strictly increases up to full scale', () {
      final curve = _curve();
      double meanOfPeriod(int k) {
        final rounds = List.generate(5, (i) => 1 + 5 * k + i);
        return rounds.map(curve.difficultyFor).reduce((a, b) => a + b) / 5;
      }

      // Periods 0..4 cover sausages #1–#25 (before full scale).
      for (var k = 1; k <= 4; k++) {
        expect(meanOfPeriod(k), greaterThan(meanOfPeriod(k - 1)));
      }
    });

    test('wave yields a "breather" sausage: #4 easier than #3', () {
      final curve = _curve();

      // Wave drops from ≈ +0.047 to ≈ −0.047 while base rises by only 1/29.
      expect(curve.difficultyFor(4), lessThan(curve.difficultyFor(3)));
    });

    test('wave period = 1 → wave always 0, d is pure trend', () {
      final withWave = _curve(breathWavePeriod: 1, breathWaveAmplitude: 0.3);
      final noWave = _curve(breathWavePeriod: 1, breathWaveAmplitude: 0);

      for (var r = 1; r <= 40; r++) {
        expect(withWave.difficultyFor(r), noWave.difficultyFor(r));
      }
    });

    test('amplitude 0 → d monotonically non-decreasing', () {
      final curve = _curve(breathWaveAmplitude: 0);

      for (var r = 2; r <= 60; r++) {
        expect(
          curve.difficultyFor(r),
          greaterThanOrEqualTo(curve.difficultyFor(r - 1)),
        );
      }
    });
  });

  group('Flare-Ups', () {
    test('disabled before flareUpStartRound, enabled from it inclusive', () {
      final curve = _curve();

      expect(curve.paramsFor(1).flare, isA<FlaresDisabled>());
      expect(curve.paramsFor(2).flare, isA<FlaresDisabled>());
      expect(curve.paramsFor(3).flare, isA<FlaresEnabled>());
      expect(curve.paramsFor(50).flare, isA<FlaresEnabled>());
    });

    test('flareUpStartRound = 1 → flares from the first sausage', () {
      final p = _curve(flareUpStartRound: 1).paramsFor(1);

      expect(_flares(p).intervalSec, closeTo(4.2, 1e-9));
      expect(_flares(p).telegraphSec, closeTo(0.90, 1e-9));
    });
  });

  group('invariants', () {
    void expectInvariants(DifficultyCurve curve) {
      for (var r = 1; r <= 200; r++) {
        final d = curve.difficultyFor(r);
        final p = curve.paramsFor(r);
        expect(d, inInclusiveRange(0.0, 1.0), reason: 'd #$r');
        expect(p.targetMin, lessThan(p.targetMax), reason: 'window #$r');
        expect(p.timeLimitSec, greaterThan(0), reason: 'time #$r');
        if (p.flare case FlaresEnabled(:final intervalSec, :final telegraphSec)) {
          expect(telegraphSec, lessThan(intervalSec), reason: 'flare #$r');
        }
      }
    }

    test('default config: d ∈ [0,1], valid window and flare for #1–#200', () {
      expectInvariants(_curve());
    });

    test('max amplitude 0.5 is clamped at both ends', () {
      final curve = _curve(breathWaveAmplitude: 0.5);
      expectInvariants(curve);

      // #5: base = 4/29 ≈ 0.14, wave = 0.5·sin(8π/5) ≈ −0.48 → clamp to 0;
      // #32: base = 1, wave = 0.5·sin(2π/5) > 0 → clamp to 1.
      expect(curve.difficultyFor(5), 0.0);
      expect(curve.difficultyFor(32), 1.0);
    });

    test('maxRoundForFullScale = 1 → always full scale, no division by 0', () {
      final curve = _curve(maxRoundForFullScale: 1, breathWaveAmplitude: 0);

      expect(curve.difficultyFor(1), 1.0);
      expect(curve.difficultyFor(7), 1.0);
      expectInvariants(curve);
    });

    test('huge sausage number → finite d matching the wave phase', () {
      final curve = _curve();
      const huge = 1 << 40; // (huge − 1) % 5 == 0 → same phase as #31.

      expect(curve.difficultyFor(huge), isNot(isNaN));
      expect(curve.paramsFor(huge), curve.paramsFor(31));
    });

    test('fromGameConfig on asset: flare from heat section, invariants', () {
      final json = File('assets/config/grill_config.json').readAsStringSync();
      final config = switch (GameConfig.parse(json)) {
        ConfigParsed(:final config) => config,
        ConfigInvalid(:final error) => fail('invalid asset: $error'),
      };
      final curve = DifficultyCurve.fromGameConfig(config);
      final start = config.heat.flareUpStartRound;

      if (start > 1) {
        expect(curve.paramsFor(start - 1).flare, isA<FlaresDisabled>());
      }
      expect(curve.paramsFor(start).flare, isA<FlaresEnabled>());
      expectInvariants(curve);
    });

    test('sausage number < 1 → ArgumentError', () {
      final curve = _curve();

      expect(() => curve.difficultyFor(0), throwsArgumentError);
      expect(() => curve.paramsFor(-3), throwsArgumentError);
    });
  });
}
