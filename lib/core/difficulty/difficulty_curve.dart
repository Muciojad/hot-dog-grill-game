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
final class DifficultyCurve {
  const DifficultyCurve({
    required DifficultyConfig difficulty,
    required this._flareUpStartRound,
  }) : _config = difficulty;

  /// Convenience constructor from the full game config.
  DifficultyCurve.fromGameConfig(GameConfig config)
    : this(
        difficulty: config.difficulty,
        flareUpStartRound: config.heat.flareUpStartRound,
      );

  final DifficultyConfig _config;
  final int _flareUpStartRound;

  double difficultyFor(int round) {
    _checkRound(round);
    final d = _baseDifficulty(round) + _breathWave(round);
    return d.clamp(0.0, 1.0);
  }

  RoundParams paramsFor(int round) {
    final d = difficultyFor(round);
    return RoundParams(
      targetMin: _config.targetMinRange.lerp(d),
      targetMax: _config.targetMaxRange.lerp(d),
      timeLimitSec: _config.roundTimeLimitRangeSec.lerp(d),
      noiseSpeed: _config.noiseSpeedRange.lerp(d),
      linearDamping: _config.linearDampingRange.lerp(d),
      flare: _flareFor(round, d),
    );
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
