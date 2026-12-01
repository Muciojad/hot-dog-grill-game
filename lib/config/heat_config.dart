part of 'game_config.dart';

/// Grill heat field and Flare-Ups (§2.2).
final class HeatConfig {
  const HeatConfig({
    required this.cellCount,
    required this.baseCookRate,
    required this.baseHeat,
    required this.noiseAmplitude,
    required this.flareUpHeatMultiplier,
    required this.flareUpDurationSec,
    required this.flareUpZoneHalfWidthNorm,
    required this.flareUpStartRound,
  });

  factory HeatConfig._read(JsonSection s) => HeatConfig(
    // At least 2 cells so the heat field has any gradient at all.
    cellCount: s.intWhere('cellCount', (v) => v >= 2, '>= 2'),
    baseCookRate: s.doubleWhere('baseCookRate', _positive, '> 0'),
    baseHeat: s.doubleWhere('baseHeat', _positive, '> 0'),
    // Amplitude > baseHeat is allowed — it produces cold zones (0.0).
    noiseAmplitude: s.doubleWhere('noiseAmplitude', _nonNegative, '>= 0'),
    // A multiplier < 1 would cool the grill instead of flaring it.
    flareUpHeatMultiplier: s.doubleWhere(
      'flareUpHeatMultiplier',
      (v) => v >= 1,
      '>= 1',
    ),
    flareUpDurationSec: s.doubleWhere('flareUpDurationSec', _positive, '> 0'),
    // Half-width on the `[-1, 1]` grill; 1.0 = the zone may cover the whole grill.
    flareUpZoneHalfWidthNorm: s.doubleWhere(
      'flareUpZoneHalfWidthNorm',
      (v) => v > 0 && v <= 1,
      '(0, 1]',
    ),
    flareUpStartRound: s.intWhere('flareUpStartRound', (v) => v >= 1, '>= 1'),
  );

  final int cellCount;
  final double baseCookRate;

  /// Mean coal heat (1.0 = normal heat per §2.2).
  final double baseHeat;

  /// Noise deviation from [baseHeat]; heat is clamped to `>= 0`.
  final double noiseAmplitude;
  final double flareUpHeatMultiplier;
  final double flareUpDurationSec;

  /// Flare-Up zone radius in `x` units; the multiplier falls off
  /// from the zone center to its edge.
  final double flareUpZoneHalfWidthNorm;
  final int flareUpStartRound;
}
