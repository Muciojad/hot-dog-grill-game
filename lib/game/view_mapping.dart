import 'dart:math' as math;

import '../config/game_config.dart';
import '../core/simulation/flare_cycle.dart';

/// Flare-Up zone glow fed to the coal shader: telegraph and active levels
/// in `[0, 1]`; the shader fades them out across the zone itself.
typedef FlareGlow = ({double zoneCenter, double telegraph, double active});

/// How coal heat shows on screen: glow intensity per cell and the Flare-Up
/// zone levels. Look tuning only — no game rules.
final class CoalGlowLook {
  const CoalGlowLook({
    required this.restHeat,
    required this.fullHeat,
    required this.zoneHalfWidth,
    this.restLevel = 0.4,
    this.telegraphPeak = 1,
    this.telegraphBlinks = 3,
    this.telegraphPulseDepth = 0.35,
  });

  /// Normal coals glow at [restLevel]; a full Flare-Up at full intensity.
  CoalGlowLook.fromHeatConfig(HeatConfig heat)
    : this(
        restHeat: heat.baseHeat,
        fullHeat: heat.baseHeat * heat.flareUpHeatMultiplier,
        zoneHalfWidth: heat.flareUpZoneHalfWidthNorm,
      );

  static const FlareGlow _noFlare = (zoneCenter: 0, telegraph: 0, active: 0);

  final double restHeat;
  final double fullHeat;
  final double zoneHalfWidth;
  final double restLevel;

  /// Telegraph level at its end; the shader heats the zone by this weight
  /// up to just below its flame threshold, so a warning shows embers but
  /// no flames.
  final double telegraphPeak;
  final int telegraphBlinks;

  /// How deep the warning pulse dips, relative to the rising level.
  final double telegraphPulseDepth;

  /// `0` for cold (or invalid) heat, [restLevel] at [restHeat], `1` from
  /// [fullHeat] up; linear in between.
  double intensityFor(double heat) {
    if (!(heat > 0)) return 0;
    // Rest first: with a 1× flare multiplier the two heats coincide.
    if (heat <= restHeat) return restLevel * heat / restHeat;
    if (heat >= fullHeat) return 1;
    return restLevel +
        (1 - restLevel) * (heat - restHeat) / (fullHeat - restHeat);
  }

  /// Telegraph: the zone heats up towards [telegraphPeak] with a pulse that
  /// deepens as it rises; active: the zone burns at full level.
  FlareGlow flareGlow(FlarePhase phase) => switch (phase) {
    FlareIdle() => _noFlare,
    FlareTelegraph(:final zoneCenter, :final progress) => (
      zoneCenter: zoneCenter,
      telegraph: _telegraphLevel(progress),
      active: 0,
    ),
    FlareActive(:final zoneCenter) => (
      zoneCenter: zoneCenter,
      telegraph: 0,
      active: 1,
    ),
  };

  /// [p] is already clamped to `[0, 1]` by [FlarePhase.progress].
  double _telegraphLevel(double p) {
    final rise = p * p * (3 - 2 * p);
    final dip = 0.5 - 0.5 * math.cos(2 * math.pi * telegraphBlinks * p);
    return telegraphPeak * rise * (1 - telegraphPulseDepth * rise * dip);
  }
}

/// Opacity of the cooked and burnt sausage sprites layered over the raw one.
typedef SausageLayers = ({double cooked, double burnt});

/// Cross-fade raw → cooked → burnt driven by doneness (§2.3).
final class SausageLook {
  const SausageLook({this.burntWarningOpacity = 0.4});

  /// Burnt layer opacity reached at `targetMax`, the last safe doneness.
  final double burntWarningOpacity;

  /// Fully cooked on entering the golden window; burnt creeps in from the
  /// window's middle as a warning and shows fully past `targetMax`.
  SausageLayers layersFor(
    double doneness, {
    required double targetMin,
    required double targetMax,
  }) {
    if (!(doneness > 0)) return (cooked: 0, burnt: 0);
    final cooked = targetMin > 0 ? math.min(1.0, doneness / targetMin) : 1.0;
    final burntFrom = (targetMin + targetMax) / 2;
    final double burnt;
    if (doneness > targetMax) {
      burnt = 1;
    } else if (doneness <= burntFrom) {
      burnt = 0;
    } else {
      burnt =
          burntWarningOpacity *
          (doneness - burntFrom) /
          (targetMax - burntFrom);
    }
    return (cooked: cooked, burnt: burnt);
  }
}
