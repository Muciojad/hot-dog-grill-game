import 'dart:math' as math;

import '../config/game_config.dart';

/// How coal heat shows on screen: glow opacity per cell and the Flare-Up
/// zone highlight. Look tuning only — no game rules.
final class CoalGlowLook {
  const CoalGlowLook({
    required this.restHeat,
    required this.fullHeat,
    required this.zoneHalfWidth,
    this.restOpacity = 0.4,
    this.telegraphBlinks = 3,
  });

  /// Normal coals glow at [restOpacity]; a full Flare-Up at full opacity.
  CoalGlowLook.fromHeatConfig(HeatConfig heat)
    : this(
        restHeat: heat.baseHeat,
        fullHeat: heat.baseHeat * heat.flareUpHeatMultiplier,
        zoneHalfWidth: heat.flareUpZoneHalfWidthNorm,
      );

  final double restHeat;
  final double fullHeat;
  final double zoneHalfWidth;
  final double restOpacity;
  final int telegraphBlinks;

  /// `0` for cold (or invalid) heat, [restOpacity] at [restHeat], `1` from
  /// [fullHeat] up; linear in between.
  double opacityFor(double heat) {
    if (!(heat > 0)) return 0;
    // Rest first: with a 1× flare multiplier the two heats coincide.
    if (heat <= restHeat) return restOpacity * heat / restHeat;
    if (heat >= fullHeat) return 1;
    return restOpacity +
        (1 - restOpacity) * (heat - restHeat) / (fullHeat - restHeat);
  }

  /// How much a cell centred at [cellX] belongs to the flare zone: `1` at
  /// [zoneCenter], fading smoothly to `0` at the zone edge.
  double zoneWeight(double cellX, double zoneCenter) {
    if (!(zoneHalfWidth > 0)) return 0;
    final distance = (cellX - zoneCenter).abs() / zoneHalfWidth;
    if (!(distance < 1)) return 0;
    final w = 1 - distance;
    return w * w * (3 - 2 * w);
  }

  /// Warning blink in `[0, 1]`: [telegraphBlinks] pulses over the telegraph,
  /// dark at its start and end.
  double telegraphPulse(double progress) {
    if (progress.isNaN) return 0;
    final p = progress.clamp(0.0, 1.0);
    return 0.5 - 0.5 * math.cos(2 * math.pi * telegraphBlinks * p);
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
