part of 'game_config.dart';

/// Difficulty curve (§2.5): each `Range` holds the values for `d = 0` and `d = 1`
/// (except [DifficultyConfig.windowBounds], a fixed interval).
///
/// The "breath" wave (`breathWaveAmplitude`) may briefly push `d` out of
/// `[0, 1]` — `DifficultyCurve` clamps it (R-006), not the parser (D-010).
final class DifficultyConfig {
  const DifficultyConfig({
    required this.maxRoundForFullScale,
    required this.breathWavePeriod,
    required this.breathWaveAmplitude,
    required this.windowBounds,
    required this.windowWidthMinRange,
    required this.windowWidthMaxRange,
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
      windowBounds: s.rangeWhere('windowBounds', _unit, 'in [0, 1]'),
      windowWidthMinRange: s.rangeWhere(
        'windowWidthMinRange',
        _unitWidth,
        'in (0, 1]',
      ),
      windowWidthMaxRange: s.rangeWhere(
        'windowWidthMaxRange',
        _unitWidth,
        'in (0, 1]',
      ),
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

  /// Fixed `[lowest targetMin, highest targetMax]` of every golden window —
  /// not driven by `d`, so never `lerp` it.
  final Range<double> windowBounds;

  /// Golden window width band at difficulty `d` is
  /// `[windowWidthMinRange.lerp(d), windowWidthMaxRange.lerp(d)]`.
  final Range<double> windowWidthMinRange;
  final Range<double> windowWidthMaxRange;
  final Range<double> roundTimeLimitRangeSec;
  final Range<double> noiseSpeedRange;
  final Range<double> flareUpIntervalRangeSec;
  final Range<double> flareUpTelegraphRangeSec;
  final Range<double> linearDampingRange;

  /// The window bounds must be non-empty, the width band must not be inverted
  /// and its widest window must fit within the bounds; the telegraph must fit
  /// within the Flare-Up interval — at both ends of the difficulty scale.
  void _checkCrossFieldRules(JsonSection s) {
    s.requireThat(
      windowBounds.start < windowBounds.end,
      'windowBounds',
      windowBounds,
      'start < end',
    );
    s.requireThat(
      windowWidthMinRange.start <= windowWidthMaxRange.start &&
          windowWidthMinRange.end <= windowWidthMaxRange.end,
      'windowWidthMinRange',
      windowWidthMinRange,
      '<= windowWidthMaxRange at both ends',
    );
    final span = windowBounds.end - windowBounds.start;
    s.requireThat(
      windowWidthMaxRange.start <= span && windowWidthMaxRange.end <= span,
      'windowWidthMaxRange',
      windowWidthMaxRange,
      '<= windowBounds width at both ends',
    );
    s.requireThat(
      _strictlyBelow(flareUpTelegraphRangeSec, flareUpIntervalRangeSec),
      'flareUpTelegraphRangeSec',
      flareUpTelegraphRangeSec,
      '< flareUpIntervalRangeSec at both ends',
    );
  }

  static bool _unitWidth(num v) => v > 0 && v <= 1;

  static bool _strictlyBelow(Range<double> low, Range<double> high) =>
      low.start < high.start && low.end < high.end;
}
