part of 'game_config.dart';

/// Pole ciepła rusztu i Flare-Upy (§2.2).
final class HeatConfig {
  const HeatConfig({
    required this.cellCount,
    required this.baseCookRate,
    required this.flareUpHeatMultiplier,
    required this.flareUpDurationSec,
    required this.flareUpStartRound,
  });

  factory HeatConfig._read(JsonSection s) => HeatConfig(
    // Min. 2 komórki, żeby pole ciepła miało jakikolwiek gradient.
    cellCount: s.intWhere('cellCount', (v) => v >= 2, '>= 2'),
    baseCookRate: s.doubleWhere('baseCookRate', _positive, '> 0'),
    // Mnożnik < 1 chłodziłby ruszt zamiast go podpalać.
    flareUpHeatMultiplier: s.doubleWhere(
      'flareUpHeatMultiplier',
      (v) => v >= 1,
      '>= 1',
    ),
    flareUpDurationSec: s.doubleWhere('flareUpDurationSec', _positive, '> 0'),
    flareUpStartRound: s.intWhere('flareUpStartRound', (v) => v >= 1, '>= 1'),
  );

  final int cellCount;
  final double baseCookRate;
  final double flareUpHeatMultiplier;
  final double flareUpDurationSec;
  final int flareUpStartRound;
}
