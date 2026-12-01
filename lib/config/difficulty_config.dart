part of 'game_config.dart';

/// Krzywa trudności (§2.5): każdy `Range` to wartości dla `d = 0` i `d = 1`.
///
/// Fala „oddechu” (`breathWaveAmplitude`) może chwilowo wypchnąć okno poza
/// `[0, 1]` — przycina to `DifficultyCurve` (R-006), nie parser (D-010).
final class DifficultyConfig {
  const DifficultyConfig({
    required this.maxRoundForFullScale,
    required this.breathWavePeriod,
    required this.breathWaveAmplitude,
    required this.targetMinRange,
    required this.targetMaxRange,
    required this.roundTimeLimitRangeSec,
    required this.noiseSpeedRange,
    required this.flareUpIntervalRangeSec,
    required this.flareUpTelegraphRangeSec,
    required this.linearDampingRange,
  });

  factory DifficultyConfig._read(JsonSection s) {
    final config = DifficultyConfig(
      maxRoundForFullScale: s.intWhere(
        'maxRoundForFullScale',
        (v) => v >= 1,
        '>= 1',
      ),
      breathWavePeriod: s.intWhere('breathWavePeriod', (v) => v >= 1, '>= 1'),
      breathWaveAmplitude: s.doubleWhere(
        'breathWaveAmplitude',
        (v) => v >= 0 && v <= 0.5,
        'in [0, 0.5]',
      ),
      targetMinRange: s.rangeWhere('targetMinRange', _unit, 'in [0, 1]'),
      targetMaxRange: s.rangeWhere('targetMaxRange', _unit, 'in [0, 1]'),
      roundTimeLimitRangeSec: s.rangeWhere(
        'roundTimeLimitRangeSec',
        _positive,
        '> 0',
      ),
      noiseSpeedRange: s.rangeWhere('noiseSpeedRange', _nonNegative, '>= 0'),
      flareUpIntervalRangeSec: s.rangeWhere(
        'flareUpIntervalRangeSec',
        _positive,
        '> 0',
      ),
      flareUpTelegraphRangeSec: s.rangeWhere(
        'flareUpTelegraphRangeSec',
        _positive,
        '> 0',
      ),
      linearDampingRange: s.rangeWhere(
        'linearDampingRange',
        _nonNegative,
        '>= 0',
      ),
    );
    config._checkCrossFieldRules(s);
    return config;
  }

  final int maxRoundForFullScale;
  final int breathWavePeriod;
  final double breathWaveAmplitude;
  final Range<double> targetMinRange;
  final Range<double> targetMaxRange;
  final Range<double> roundTimeLimitRangeSec;
  final Range<double> noiseSpeedRange;
  final Range<double> flareUpIntervalRangeSec;
  final Range<double> flareUpTelegraphRangeSec;
  final Range<double> linearDampingRange;

  /// Okno sukcesu musi mieć niezerową szerokość, a telegraph musi zmieścić się
  /// w interwale Flare-Upów — na obu końcach skali trudności.
  void _checkCrossFieldRules(JsonSection s) {
    s.requireThat(
      _strictlyBelow(targetMinRange, targetMaxRange),
      'targetMinRange',
      targetMinRange,
      '< targetMaxRange at both ends',
    );
    s.requireThat(
      _strictlyBelow(flareUpTelegraphRangeSec, flareUpIntervalRangeSec),
      'flareUpTelegraphRangeSec',
      flareUpTelegraphRangeSec,
      '< flareUpIntervalRangeSec at both ends',
    );
  }

  static bool _strictlyBelow(Range<double> low, Range<double> high) =>
      low.start < high.start && low.end < high.end;
}
