part of 'game_config.dart';

/// Difficulty curve (§2.5): each `Range` holds the values for `d = 0` and `d = 1`.
///
/// The "breath" wave (`breathWaveAmplitude`) may briefly push the window out of
/// `[0, 1]` — `DifficultyCurve` clamps it (R-006), not the parser (D-010).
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

  /// The success window must have non-zero width and the telegraph must fit
  /// within the Flare-Up interval — at both ends of the difficulty scale.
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
