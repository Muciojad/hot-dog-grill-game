import 'dart:math' as math;

import '../../config/game_config.dart';
import 'round_params.dart';

export 'round_params.dart';

/// Sausage number (1-based) → difficulty `d ∈ [0, 1]` → `RoundParams` (§2.5).
///
/// `d = clamp(base + A·sin(2π·phase), 0, 1)`, where `base` grows linearly
/// from 0 (#1) to 1 (`maxRoundForFullScale`), and the "breath" wave keeps
/// running past full scale. Params are a linear lerp of the config ranges —
/// the §2.5 table is indicative. Clamping the wave to `[0, 1]` lives here (D-010).
///
/// The golden window is drawn from [math.Random] on every [paramsFor] call
/// (D-034): its width from the band narrowing with `d`, its position anywhere
/// within `windowBounds`.
final class DifficultyCurve {
  DifficultyCurve({
    required DifficultyConfig difficulty,
    required this._flareUpStartRound,
    required this._random,
    this._grease,
  }) : _config = difficulty;

  /// Convenience constructor from the full game config.
  DifficultyCurve.fromGameConfig(GameConfig config, math.Random random)
    : this(
        difficulty: config.difficulty,
        flareUpStartRound: config.heat.flareUpStartRound,
        random: random,
        grease: config.grease,
      );

  final DifficultyConfig _config;
  final int _flareUpStartRound;
  final math.Random _random;

  /// `null` → every round gets [GreaseStrength.inert].
  final GreaseConfig? _grease;

  double difficultyFor(int round) {
    _checkRound(round);
    final d = _baseDifficulty(round) + _breathWave(round);
    return d.clamp(0.0, 1.0);
  }

  /// Not idempotent: every call draws a new golden window from the injected
  /// `Random`. Call once per round and keep the result — extra calls shift the
  /// random stream and break seeded replay (R-026).
  RoundParams paramsFor(int round) {
    final d = difficultyFor(round);
    final (targetMin, targetMax) = _drawWindow(d);
    return RoundParams(
      targetMin: targetMin,
      targetMax: targetMax,
      timeLimitSec: _config.roundTimeLimitRangeSec.lerp(d),
      noiseSpeed: _config.noiseSpeedRange.lerp(d),
      linearDamping: _config.linearDampingRange.lerp(d),
      flare: _flareFor(round, d),
      grease: _greaseFor(d),
    );
  }

  /// No random draws — grease never shifts the replay stream.
  GreaseStrength _greaseFor(double d) {
    final grease = _grease;
    if (grease == null) return GreaseStrength.inert;
    return GreaseStrength(
      dripScale: grease.dripScaleRange.lerp(d),
      heatMultiplier: grease.heatMultiplierRange.lerp(d),
    );
  }

  /// Always exactly two draws in a fixed order (width, then position), so a
  /// seeded run replays the same windows (R-026). Clamping guards against
  /// floating-point overshoot past the bounds.
  (double, double) _drawWindow(double d) {
    final bounds = _config.windowBounds;
    final narrowest = _config.windowWidthMinRange.lerp(d);
    final widest = _config.windowWidthMaxRange.lerp(d);
    final width = narrowest + (widest - narrowest) * _random.nextDouble();
    final slack = math.max(0.0, bounds.end - bounds.start - width);
    final targetMin = bounds.start + slack * _random.nextDouble();
    return (targetMin, math.min(targetMin + width, bounds.end));
  }

  double _baseDifficulty(int round) {
    final fullScale = _config.maxRoundForFullScale;
    if (fullScale <= 1) return 1;
    return ((round - 1) / (fullScale - 1)).clamp(0.0, 1.0);
  }

  /// Phase is computed modulo the period: sausages whole periods apart get a
  /// bit-identical wave (no `sin` drift for large `n`), and therefore identical
  /// `RoundParams` past full scale.
  double _breathWave(int round) {
    final period = _config.breathWavePeriod;
    final phase = ((round - 1) % period) / period;
    return _config.breathWaveAmplitude * math.sin(2 * math.pi * phase);
  }

  FlareSchedule _flareFor(int round, double d) {
    if (round < _flareUpStartRound) return const FlaresDisabled();
    return FlaresEnabled(
      intervalSec: _config.flareUpIntervalRangeSec.lerp(d),
      telegraphSec: _config.flareUpTelegraphRangeSec.lerp(d),
    );
  }

  static void _checkRound(int round) {
    if (round < 1) {
      throw ArgumentError.value(round, 'round', 'must be >= 1');
    }
  }
}
