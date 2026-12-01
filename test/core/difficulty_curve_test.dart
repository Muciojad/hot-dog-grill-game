import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/difficulty/difficulty_curve.dart';

/// Wartości z kontraktu §4.1 — niezależne od assetu, żeby zmiana balansu
/// w JSON nie psuła testów logiki krzywej.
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
  group('punkty kontrolne skali', () {
    test('parówka #1 → d = 0 i parametry z początku zakresów', () {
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

    test('parówka #15 → d w okolicy środka skali (lerp, ± amplituda fali)', () {
      final d = _curve().difficultyFor(15);

      expect(d, inInclusiveRange(14 / 29 - 0.08, 14 / 29 + 0.08));
    });

    test('bez fali #15 to czysty lerp zakresów z configu', () {
      final p = _curve(breathWaveAmplitude: 0).paramsFor(15);
      const t = 14 / 29;

      expect(p.targetMin, closeTo(0.68 + (0.87 - 0.68) * t, 1e-9));
      expect(p.timeLimitSec, closeTo(11.0 + (5.5 - 11.0) * t, 1e-9));
      expect(_flares(p).intervalSec, closeTo(4.2 + (1.6 - 4.2) * t, 1e-9));
    });

    test('parówka #30 → trudność bazowa pełna, fala tylko obniża d', () {
      final d = _curve().difficultyFor(30);

      // Policzone ręcznie: faza 4/5 → 0.08·sin(1.6π) ≈ −0.0760845.
      expect(d, closeTo(0.9239155, 1e-6));
      expect(d, inInclusiveRange(1 - 0.08, 1.0));
    });

    test('bez fali #30 → d dokładnie 1, a #29 jeszcze poniżej 1', () {
      final curve = _curve(breathWaveAmplitude: 0);

      expect(curve.difficultyFor(30), 1.0);
      expect(curve.difficultyFor(29), lessThan(1.0));
    });

    test('po pełnej skali parametry powtarzają się co okres fali', () {
      final curve = _curve();

      expect(curve.paramsFor(100), curve.paramsFor(30));
      expect(curve.paramsFor(35), curve.paramsFor(30));
      expect(curve.paramsFor(31 + 5 * 40), curve.paramsFor(31));
    });

    test('szczyt fali po pełnej skali jest przycięty do d = 1 (koniec zakresów)', () {
      final curve = _curve();
      // (round-1) % 5 == 1 → sin(2π/5) > 0.
      final p = curve.paramsFor(32);

      expect(curve.difficultyFor(32), 1.0);
      expect(p.targetMin, closeTo(0.87, 1e-9));
      expect(p.targetMax, closeTo(0.96, 1e-9));
      expect(p.timeLimitSec, closeTo(5.5, 1e-9));
      expect(_flares(p).intervalSec, closeTo(1.6, 1e-9));
      expect(_flares(p).telegraphSec, closeTo(0.35, 1e-9));
    });
  });

  group('trend i fala oddechu', () {
    test('średnia d w kolejnych okresach rośnie ściśle do pełnej skali', () {
      final curve = _curve();
      double meanOfPeriod(int k) {
        final rounds = List.generate(5, (i) => 1 + 5 * k + i);
        return rounds.map(curve.difficultyFor).reduce((a, b) => a + b) / 5;
      }

      // Okresy 0..4 obejmują parówki #1–#25 (przed pełną skalą).
      for (var k = 1; k <= 4; k++) {
        expect(meanOfPeriod(k), greaterThan(meanOfPeriod(k - 1)));
      }
    });

    test('fala daje parówkę „na oddech”: #4 łatwiejsza niż #3', () {
      final curve = _curve();

      // Fala spada z ≈ +0.047 do ≈ −0.047, a base rośnie tylko o 1/29.
      expect(curve.difficultyFor(4), lessThan(curve.difficultyFor(3)));
    });

    test('okres fali = 1 → fala zawsze 0, d to czysty trend', () {
      final withWave = _curve(breathWavePeriod: 1, breathWaveAmplitude: 0.3);
      final noWave = _curve(breathWavePeriod: 1, breathWaveAmplitude: 0);

      for (var r = 1; r <= 40; r++) {
        expect(withWave.difficultyFor(r), noWave.difficultyFor(r));
      }
    });

    test('amplituda 0 → d monotonicznie niemalejące', () {
      final curve = _curve(breathWaveAmplitude: 0);

      for (var r = 2; r <= 60; r++) {
        expect(
          curve.difficultyFor(r),
          greaterThanOrEqualTo(curve.difficultyFor(r - 1)),
        );
      }
    });
  });

  group('Flare-Upy', () {
    test('brak przed flareUpStartRound, włączone od niego włącznie', () {
      final curve = _curve();

      expect(curve.paramsFor(1).flare, isA<FlaresDisabled>());
      expect(curve.paramsFor(2).flare, isA<FlaresDisabled>());
      expect(curve.paramsFor(3).flare, isA<FlaresEnabled>());
      expect(curve.paramsFor(50).flare, isA<FlaresEnabled>());
    });

    test('flareUpStartRound = 1 → flare już od pierwszej parówki', () {
      final p = _curve(flareUpStartRound: 1).paramsFor(1);

      expect(_flares(p).intervalSec, closeTo(4.2, 1e-9));
      expect(_flares(p).telegraphSec, closeTo(0.90, 1e-9));
    });
  });

  group('niezmienniki', () {
    void expectInvariants(DifficultyCurve curve) {
      for (var r = 1; r <= 200; r++) {
        final d = curve.difficultyFor(r);
        final p = curve.paramsFor(r);
        expect(d, inInclusiveRange(0.0, 1.0), reason: 'd #$r');
        expect(p.targetMin, lessThan(p.targetMax), reason: 'okno #$r');
        expect(p.timeLimitSec, greaterThan(0), reason: 'czas #$r');
        if (p.flare case FlaresEnabled(:final intervalSec, :final telegraphSec)) {
          expect(telegraphSec, lessThan(intervalSec), reason: 'flare #$r');
        }
      }
    }

    test('domyślny config: d ∈ [0,1], okno i flare poprawne dla #1–#200', () {
      expectInvariants(_curve());
    });

    test('maksymalna amplituda 0.5 jest przycinana na obu końcach', () {
      final curve = _curve(breathWaveAmplitude: 0.5);
      expectInvariants(curve);

      // #5: base = 4/29 ≈ 0.14, fala = 0.5·sin(8π/5) ≈ −0.48 → clamp do 0;
      // #32: base = 1, fala = 0.5·sin(2π/5) > 0 → clamp do 1.
      expect(curve.difficultyFor(5), 0.0);
      expect(curve.difficultyFor(32), 1.0);
    });

    test('maxRoundForFullScale = 1 → zawsze pełna skala, bez dzielenia przez 0', () {
      final curve = _curve(maxRoundForFullScale: 1, breathWaveAmplitude: 0);

      expect(curve.difficultyFor(1), 1.0);
      expect(curve.difficultyFor(7), 1.0);
      expectInvariants(curve);
    });

    test('bardzo duży numer parówki → skończone d zgodne z fazą fali', () {
      final curve = _curve();
      const huge = 1 << 40; // (huge − 1) % 5 == 0 → faza jak #31.

      expect(curve.difficultyFor(huge), isNot(isNaN));
      expect(curve.paramsFor(huge), curve.paramsFor(31));
    });

    test('fromGameConfig na assecie: flare z sekcji heat, niezmienniki', () {
      final json = File('assets/config/grill_config.json').readAsStringSync();
      final config = switch (GameConfig.parse(json)) {
        ConfigParsed(:final config) => config,
        ConfigInvalid(:final error) => fail('asset niepoprawny: $error'),
      };
      final curve = DifficultyCurve.fromGameConfig(config);
      final start = config.heat.flareUpStartRound;

      if (start > 1) {
        expect(curve.paramsFor(start - 1).flare, isA<FlaresDisabled>());
      }
      expect(curve.paramsFor(start).flare, isA<FlaresEnabled>());
      expectInvariants(curve);
    });

    test('numer parówki < 1 → ArgumentError', () {
      final curve = _curve();

      expect(() => curve.difficultyFor(0), throwsArgumentError);
      expect(() => curve.paramsFor(-3), throwsArgumentError);
    });
  });
}
