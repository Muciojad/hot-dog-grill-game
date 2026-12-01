import 'dart:math' as math;

import '../../config/game_config.dart';
import 'round_params.dart';

export 'round_params.dart';

/// Numer parówki (1-based) → trudność `d ∈ [0, 1]` → `RoundParams` (§2.5).
///
/// `d = clamp(base + A·sin(2π·phase), 0, 1)`, gdzie `base` rośnie liniowo
/// od 0 (#1) do 1 (`maxRoundForFullScale`), a fala „oddechu” działa także
/// po pełnej skali. Parametry to liniowy lerp zakresów z configu — tabela
/// §2.5 jest orientacyjna. Przycinanie fali do `[0, 1]` żyje tutaj (D-010).
final class DifficultyCurve {
  const DifficultyCurve({
    required DifficultyConfig difficulty,
    required this._flareUpStartRound,
  }) : _config = difficulty;

  /// Wygodny konstruktor z pełnego configu gry.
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

  /// Faza liczona modulo okres: parówki odległe o pełne okresy mają bitowo
  /// identyczną falę (brak dryfu `sin` dla dużych `n`), więc po pełnej skali
  /// także identyczne `RoundParams`.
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
