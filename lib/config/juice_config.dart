part of 'game_config.dart';

/// Visual feedback tuning (VFX, shake, hitstop) driven by `GameEvent`s and
/// sausage state (D-006, D-009). Look only — no game rules depend on it.
final class JuiceConfig {
  const JuiceConfig({
    required this.maxParticles,
    required this.maxEmitters,
    required this.trailBudgetShare,
    required this.flareSparkCount,
    required this.greaseSparkCount,
    required this.greaseFlashSizeM,
    required this.greaseFlamesPerSec,
    required this.sparkSpeedMps,
    required this.sparkLifetimeSec,
    required this.sparkStreakSec,
    required this.sparkWidthM,
    required this.sparkSideSpreadRad,
    required this.flareFlashSizeM,
    required this.burnFlamesPerSec,
    required this.burnFlameLifetimeSec,
    required this.burnFlameSizeM,
    required this.shakeAmplitudeM,
    required this.shakeDurationSec,
    required this.shakeFrequencyHz,
    required this.hitstopSec,
    required this.hitstopTimeScale,
    required this.squashAmount,
    required this.squashDurationSec,
    required this.burstStarSizeM,
    required this.burstStarDurationSec,
    required this.burstStarSpinTurns,
    required this.packBurstCount,
    required this.packBurstSpeedMps,
    required this.steamPerSecAtBaseHeat,
    required this.steamLifetimeSec,
    required this.smokePerSecWhenBurnt,
    required this.smokeLifetimeSec,
    required this.burntSmokeCount,
    required this.undercookedPuffCount,
    required this.goldenShimmerPeriodSec,
    required this.goldenShimmerOpacity,
    required this.leanRadPerMps,
    required this.maxLeanRad,
  });

  factory JuiceConfig._read(JsonSection s) => JuiceConfig(
    maxParticles: s.intWhere('maxParticles', _positive, '> 0'),
    maxEmitters: s.intWhere('maxEmitters', _positive, '> 0'),
    trailBudgetShare: s.doubleWhere(
      'trailBudgetShare',
      (v) => v > 0 && v <= 1,
      'in (0, 1]',
    ),
    flareSparkCount: s.intWhere('flareSparkCount', _nonNegative, '>= 0'),
    greaseSparkCount: s.intWhere('greaseSparkCount', _nonNegative, '>= 0'),
    greaseFlashSizeM: s.doubleWhere('greaseFlashSizeM', _nonNegative, '>= 0'),
    greaseFlamesPerSec: s.doubleWhere(
      'greaseFlamesPerSec',
      _nonNegative,
      '>= 0',
    ),
    sparkSpeedMps: s.doubleWhere('sparkSpeedMps', _nonNegative, '>= 0'),
    sparkLifetimeSec: s.doubleWhere('sparkLifetimeSec', _positive, '> 0'),
    sparkStreakSec: s.doubleWhere('sparkStreakSec', _nonNegative, '>= 0'),
    sparkWidthM: s.doubleWhere('sparkWidthM', _positive, '> 0'),
    // Wider than a quarter turn the "sideways" cone would point up/down.
    sparkSideSpreadRad: s.doubleWhere(
      'sparkSideSpreadRad',
      (v) => v >= 0 && v <= _quarterTurnRad,
      'in [0, $_quarterTurnRad]',
    ),
    flareFlashSizeM: s.doubleWhere('flareFlashSizeM', _nonNegative, '>= 0'),
    burnFlamesPerSec: s.doubleWhere('burnFlamesPerSec', _nonNegative, '>= 0'),
    burnFlameLifetimeSec: s.doubleWhere(
      'burnFlameLifetimeSec',
      _positive,
      '> 0',
    ),
    burnFlameSizeM: s.doubleWhere('burnFlameSizeM', _positive, '> 0'),
    shakeAmplitudeM: s.doubleWhere('shakeAmplitudeM', _nonNegative, '>= 0'),
    shakeDurationSec: s.doubleWhere('shakeDurationSec', _positive, '> 0'),
    shakeFrequencyHz: s.doubleWhere('shakeFrequencyHz', _positive, '> 0'),
    hitstopSec: s.doubleWhere(
      'hitstopSec',
      (v) => v >= 0 && v <= _hitstopLimitSec,
      'in [0, $_hitstopLimitSec]',
    ),
    hitstopTimeScale: s.doubleWhere(
      'hitstopTimeScale',
      (v) => v >= 0 && v < 1,
      'in [0, 1)',
    ),
    // 1 would squash the sprite to zero width.
    squashAmount: s.doubleWhere(
      'squashAmount',
      (v) => v >= 0 && v < 1,
      'in [0, 1)',
    ),
    squashDurationSec: s.doubleWhere('squashDurationSec', _positive, '> 0'),
    burstStarSizeM: s.doubleWhere('burstStarSizeM', _positive, '> 0'),
    burstStarDurationSec: s.doubleWhere(
      'burstStarDurationSec',
      _positive,
      '> 0',
    ),
    burstStarSpinTurns: s.doubleWhere(
      'burstStarSpinTurns',
      _nonNegative,
      '>= 0',
    ),
    packBurstCount: s.intWhere('packBurstCount', _nonNegative, '>= 0'),
    packBurstSpeedMps: s.doubleWhere('packBurstSpeedMps', _nonNegative, '>= 0'),
    steamPerSecAtBaseHeat: s.doubleWhere(
      'steamPerSecAtBaseHeat',
      _nonNegative,
      '>= 0',
    ),
    steamLifetimeSec: s.doubleWhere('steamLifetimeSec', _positive, '> 0'),
    smokePerSecWhenBurnt: s.doubleWhere(
      'smokePerSecWhenBurnt',
      _nonNegative,
      '>= 0',
    ),
    smokeLifetimeSec: s.doubleWhere('smokeLifetimeSec', _positive, '> 0'),
    burntSmokeCount: s.intWhere('burntSmokeCount', _nonNegative, '>= 0'),
    undercookedPuffCount: s.intWhere(
      'undercookedPuffCount',
      _nonNegative,
      '>= 0',
    ),
    goldenShimmerPeriodSec: s.doubleWhere(
      'goldenShimmerPeriodSec',
      _positive,
      '> 0',
    ),
    goldenShimmerOpacity: s.doubleWhere(
      'goldenShimmerOpacity',
      _unit,
      'in [0, 1]',
    ),
    leanRadPerMps: s.doubleWhere('leanRadPerMps', _nonNegative, '>= 0'),
    // A quarter turn would lay the sausage flat across the grill.
    maxLeanRad: s.doubleWhere(
      'maxLeanRad',
      (v) => v >= 0 && v < _quarterTurnRad,
      'in [0, $_quarterTurnRad)',
    ),
  );

  static const double _quarterTurnRad = 1.5707963267948966;

  // A longer freeze stalls the run instead of punctuating a pack.
  static const double _hitstopLimitSec = 0.5;

  /// Live particles across all emitters; bursts are trimmed to what is left.
  final int maxParticles;

  /// Live particle systems at once; further emissions are skipped.
  final int maxEmitters;

  /// Part of both limits steam and warning smoke may use; the rest stays
  /// free for Flare-Up sparks and pack bursts.
  final double trailBudgetShare;

  /// Procedural sparks (D-033): streaks fired sideways out of a Flare-Up,
  /// [sparkSpeedMps] is the fastest one; the streak is as long as the
  /// distance covered in [sparkStreakSec].
  final int flareSparkCount;

  /// Sparks when grease under the sausage ignites.
  final int greaseSparkCount;

  /// Additive flash at a grease ignition; `0` disables it.
  final double greaseFlashSizeM;

  /// Flames per second over one fully burning grease cell.
  final double greaseFlamesPerSec;
  final double sparkSpeedMps;
  final double sparkLifetimeSec;
  final double sparkStreakSec;
  final double sparkWidthM;

  /// Half-angle of the left and right cones the sparks fly in.
  final double sparkSideSpreadRad;

  /// Additive flash over the zone when a Flare-Up bursts; `0` disables it.
  final double flareFlashSizeM;

  /// Flames on a sausage that burnt, while the failure plays out.
  final double burnFlamesPerSec;
  final double burnFlameLifetimeSec;
  final double burnFlameSizeM;

  /// Camera shake on a Flare-Up burst and on a timeout failure.
  final double shakeAmplitudeM;
  final double shakeDurationSec;
  final double shakeFrequencyHz;

  /// Freeze on a successful pack, in real (unscaled) seconds; the simulation
  /// slows down together with the picture (D-019). `0` disables it.
  final double hitstopSec;
  final double hitstopTimeScale;

  /// Squash & stretch of the flying sausage: the scale swings to
  /// `(1 + amount, 1 - amount)` and back.
  final double squashAmount;
  final double squashDurationSec;

  /// `burst_star` flash where the packed sausage lands (D-009).
  final double burstStarSizeM;
  final double burstStarDurationSec;
  final double burstStarSpinTurns;
  final int packBurstCount;
  final double packBurstSpeedMps;

  /// Steam rate scales with the heat under the sausage relative to the
  /// base coal heat.
  final double steamPerSecAtBaseHeat;
  final double steamLifetimeSec;

  /// Warning smoke rate scales with the burnt sprite layer's opacity.
  final double smokePerSecWhenBurnt;
  final double smokeLifetimeSec;

  /// Black smoke burst on a burnt failure; steam puff on an undercooked one.
  final int burntSmokeCount;
  final int undercookedPuffCount;

  /// Golden pulse on the sausage while doneness is in the golden window.
  final double goldenShimmerPeriodSec;
  final double goldenShimmerOpacity;

  /// Sprite lean from the rolling velocity `vx`, clamped to [maxLeanRad].
  final double leanRadPerMps;
  final double maxLeanRad;
}
