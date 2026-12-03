import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/difficulty/difficulty_curve.dart';

const _lowestMin = 0.65;
const _highestMax = 0.90;

/// Values from the §4.1 contract — independent of the asset, so balance
/// changes in JSON do not break curve logic tests.
DifficultyConfig _config({
  int maxRoundForFullScale = 30,
  int breathWavePeriod = 5,
  double breathWaveAmplitude = 0.08,
  Range<double> windowWidthMinRange = const Range(0.21, 0.04),
  Range<double> windowWidthMaxRange = const Range(0.25, 0.09),
}) => DifficultyConfig(
  maxRoundForFullScale: maxRoundForFullScale,
  breathWavePeriod: breathWavePeriod,
  breathWaveAmplitude: breathWaveAmplitude,
  windowBounds: const Range(_lowestMin, _highestMax),
  windowWidthMinRange: windowWidthMinRange,
  windowWidthMaxRange: windowWidthMaxRange,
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
  Range<double> windowWidthMinRange = const Range(0.21, 0.04),
  Range<double> windowWidthMaxRange = const Range(0.25, 0.09),
  math.Random? random,
}) => DifficultyCurve(
  difficulty: _config(
    maxRoundForFullScale: maxRoundForFullScale,
    breathWavePeriod: breathWavePeriod,
    breathWaveAmplitude: breathWaveAmplitude,
    windowWidthMinRange: windowWidthMinRange,
    windowWidthMaxRange: windowWidthMaxRange,
  ),
  flareUpStartRound: flareUpStartRound,
  random: random ?? math.Random(7),
);

/// Replays [values] cyclically from `nextDouble` and counts the draws.
final class _ScriptedRandom implements math.Random {
  _ScriptedRandom(this.values);

  final List<double> values;
  int draws = 0;

  @override
  double nextDouble() => values[draws++ % values.length];

  @override
  int nextInt(int max) => throw UnimplementedError();

  @override
  bool nextBool() => throw UnimplementedError();
}

FlaresEnabled _flares(RoundParams p) => p.flare as FlaresEnabled;

double _width(RoundParams p) => p.targetMax - p.targetMin;

/// Everything except the random golden window.
Object _deterministicPart(RoundParams p) =>
    (p.timeLimitSec, p.noiseSpeed, p.linearDamping, p.flare);

void _expectWidthInBand(RoundParams p, double low, double high, String why) {
  expect(_width(p), inInclusiveRange(low - 1e-9, high + 1e-9), reason: why);
}

void main() {
  group('scale checkpoints', () {
    test('sausage #1 → d = 0, params at range starts, widest window band', () {
      final curve = _curve();
      final p = curve.paramsFor(1);

      expect(curve.difficultyFor(1), 0.0);
      _expectWidthInBand(p, 0.21, 0.25, 'd = 0 band');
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

      _expectWidthInBand(
        p,
        0.21 + (0.04 - 0.21) * t,
        0.25 + (0.09 - 0.25) * t,
        'mid-scale band',
      );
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

    test('past full scale d and non-window params repeat every period', () {
      final curve = _curve();

      for (final (a, b) in [(100, 30), (35, 30), (31 + 5 * 40, 31)]) {
        expect(curve.difficultyFor(a), curve.difficultyFor(b));
        expect(
          _deterministicPart(curve.paramsFor(a)),
          _deterministicPart(curve.paramsFor(b)),
        );
      }
    });

    test('wave peak past full scale is clamped to d = 1 (range ends)', () {
      final curve = _curve();
      // (round - 1) % 5 == 1 → sin(2π/5) > 0.
      final p = curve.paramsFor(32);

      expect(curve.difficultyFor(32), 1.0);
      _expectWidthInBand(p, 0.04, 0.09, 'd = 1 band');
      expect(p.timeLimitSec, closeTo(5.5, 1e-9));
      expect(_flares(p).intervalSec, closeTo(1.6, 1e-9));
      expect(_flares(p).telegraphSec, closeTo(0.35, 1e-9));
    });
  });

  group('golden window', () {
    test('never starts below 0.65 nor ends above 0.90 (#1–#200, 5 seeds)', () {
      for (var seed = 0; seed < 5; seed++) {
        final curve = _curve(random: math.Random(seed));
        for (var r = 1; r <= 200; r++) {
          final p = curve.paramsFor(r);
          expect(p.targetMin, greaterThanOrEqualTo(_lowestMin), reason: '#$r');
          expect(p.targetMax, lessThanOrEqualTo(_highestMax), reason: '#$r');
        }
      }
    });

    test('1000 draws at d = 0 and d = 1 stay in their width bands', () {
      final curve = _curve(breathWaveAmplitude: 0);

      for (var i = 0; i < 1000; i++) {
        _expectWidthInBand(curve.paramsFor(1), 0.21, 0.25, 'd = 0 #$i');
        _expectWidthInBand(curve.paramsFor(30), 0.04, 0.09, 'd = 1 #$i');
      }
    });

    test('draws of 0 → narrowest window at the lowest position', () {
      final p = _curve(random: _ScriptedRandom([0])).paramsFor(1);

      expect(p.targetMin, closeTo(0.65, 1e-12));
      expect(p.targetMax, closeTo(0.86, 1e-12));
    });

    test('draws near 1 → widest window ending at the highest bound', () {
      const almostOne = 1 - 1e-12;
      final curve = _curve(
        breathWaveAmplitude: 0,
        random: _ScriptedRandom([almostOne]),
      );
      final p = curve.paramsFor(30);

      expect(_width(p), closeTo(0.09, 1e-9));
      expect(p.targetMax, closeTo(0.90, 1e-9));
      expect(p.targetMax, lessThanOrEqualTo(_highestMax));
    });

    test('widest window equal to the bounds → exactly [0.65, 0.90]', () {
      final curve = _curve(
        breathWaveAmplitude: 0,
        windowWidthMinRange: const Range(0.25, 0.25),
        windowWidthMaxRange: const Range(0.25, 0.25),
      );

      for (var r = 1; r <= 50; r++) {
        final p = curve.paramsFor(r);
        expect(p.targetMin, closeTo(0.65, 1e-12), reason: '#$r');
        expect(p.targetMax, closeTo(0.90, 1e-12), reason: '#$r');
        expect(p.targetMax, lessThanOrEqualTo(_highestMax), reason: '#$r');
      }
    });

    test(
      'degenerate band (min == max) → fixed width, position still varies',
      () {
        final curve = _curve(
          breathWaveAmplitude: 0,
          windowWidthMinRange: const Range(0.10, 0.10),
          windowWidthMaxRange: const Range(0.10, 0.10),
        );
        final windows = List.generate(20, (_) => curve.paramsFor(1));

        for (final p in windows) {
          expect(_width(p), closeTo(0.10, 1e-9));
        }
        expect(windows.map((p) => p.targetMin).toSet().length, greaterThan(1));
      },
    );

    test('band narrows with d: mid-band width strictly falls until #30', () {
      final curve = _curve(
        breathWaveAmplitude: 0,
        random: _ScriptedRandom([0.5]),
      );
      final widths = [for (var r = 1; r <= 35; r++) _width(curve.paramsFor(r))];

      for (var i = 1; i < 30; i++) {
        expect(widths[i], lessThan(widths[i - 1]), reason: '#${i + 1}');
      }
      for (var i = 30; i < 35; i++) {
        expect(widths[i], closeTo(widths[29], 1e-12), reason: '#${i + 1}');
      }
    });

    test('width is drawn first, position second', () {
      // Width 0 → 0.21, position ~1 → top of the 0.04 slack.
      final narrowHigh = _curve(random: _ScriptedRandom([0, 1 - 1e-12]))
          .paramsFor(1);
      // Width ~1 → 0.25 (whole bounds), position 0.
      final wideLow = _curve(random: _ScriptedRandom([1 - 1e-12, 0]))
          .paramsFor(1);

      expect(narrowHigh.targetMin, closeTo(0.69, 1e-9));
      expect(narrowHigh.targetMax, closeTo(0.90, 1e-9));
      expect(wideLow.targetMin, closeTo(0.65, 1e-9));
      expect(wideLow.targetMax, closeTo(0.90, 1e-9));
    });

    test('500 draws at mid-scale (#15, no wave) stay in the lerped band', () {
      final curve = _curve(breathWaveAmplitude: 0);
      const t = 14 / 29;

      for (var i = 0; i < 500; i++) {
        _expectWidthInBand(
          curve.paramsFor(15),
          0.21 + (0.04 - 0.21) * t,
          0.25 + (0.09 - 0.25) * t,
          'mid-scale #$i',
        );
      }
    });

    test('exactly two draws per sausage, regardless of the band', () {
      final random = _ScriptedRandom([0.3, 0.7]);
      final curve = _curve(random: random);

      for (var r = 1; r <= 40; r++) {
        curve.paramsFor(r);
        expect(random.draws, 2 * r, reason: '#$r');
      }
    });

    test('same seed → identical windows; another seed → different ones', () {
      List<RoundParams> run(int seed) {
        final curve = _curve(random: math.Random(seed));
        return [for (var r = 1; r <= 40; r++) curve.paramsFor(r)];
      }

      expect(run(42), run(42));
      expect(run(42), isNot(run(43)));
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
    void expectInvariants(DifficultyCurve curve, Range<double> bounds) {
      for (var r = 1; r <= 200; r++) {
        final d = curve.difficultyFor(r);
        final p = curve.paramsFor(r);
        expect(d, inInclusiveRange(0.0, 1.0), reason: 'd #$r');
        expect(p.targetMin, lessThan(p.targetMax), reason: 'window #$r');
        expect(p.targetMin, greaterThanOrEqualTo(bounds.start), reason: '#$r');
        expect(p.targetMax, lessThanOrEqualTo(bounds.end), reason: '#$r');
        expect(p.timeLimitSec, greaterThan(0), reason: 'time #$r');
        if (p.flare case FlaresEnabled(
          :final intervalSec,
          :final telegraphSec,
        )) {
          expect(telegraphSec, lessThan(intervalSec), reason: 'flare #$r');
        }
      }
    }

    const testBounds = Range(_lowestMin, _highestMax);

    test('default config: d ∈ [0,1], valid window and flare for #1–#200', () {
      expectInvariants(_curve(), testBounds);
    });

    test('max amplitude 0.5 is clamped at both ends', () {
      final curve = _curve(breathWaveAmplitude: 0.5);
      expectInvariants(curve, testBounds);

      // #5: base = 4/29 ≈ 0.14, wave = 0.5·sin(8π/5) ≈ −0.48 → clamp to 0;
      // #32: base = 1, wave = 0.5·sin(2π/5) > 0 → clamp to 1.
      expect(curve.difficultyFor(5), 0.0);
      expect(curve.difficultyFor(32), 1.0);
    });

    test('maxRoundForFullScale = 1 → always full scale, no division by 0', () {
      final curve = _curve(maxRoundForFullScale: 1, breathWaveAmplitude: 0);

      expect(curve.difficultyFor(1), 1.0);
      expect(curve.difficultyFor(7), 1.0);
      expectInvariants(curve, testBounds);
    });

    test('huge sausage number → finite d matching the wave phase', () {
      final curve = _curve();
      const huge = 1 << 40; // (huge − 1) % 5 == 0 → same phase as #31.

      expect(curve.difficultyFor(huge), isNot(isNaN));
      expect(curve.difficultyFor(huge), curve.difficultyFor(31));
      expect(
        _deterministicPart(curve.paramsFor(huge)),
        _deterministicPart(curve.paramsFor(31)),
      );
    });

    test('fromGameConfig on asset: flare from heat section, invariants', () {
      final json = File('assets/config/grill_config.json').readAsStringSync();
      final config = switch (GameConfig.parse(json)) {
        ConfigParsed(:final config) => config,
        ConfigInvalid(:final error) => fail('invalid asset: $error'),
      };
      final curve = DifficultyCurve.fromGameConfig(config, math.Random(3));
      final start = config.heat.flareUpStartRound;

      if (start > 1) {
        expect(curve.paramsFor(start - 1).flare, isA<FlaresDisabled>());
      }
      expect(curve.paramsFor(start).flare, isA<FlaresEnabled>());
      expectInvariants(curve, config.difficulty.windowBounds);
    });

    test('sausage number < 1 → ArgumentError', () {
      final curve = _curve();

      expect(() => curve.difficultyFor(0), throwsArgumentError);
      expect(() => curve.paramsFor(-3), throwsArgumentError);
    });
  });
}
