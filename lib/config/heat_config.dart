part of 'game_config.dart';

/// Pole ciepła rusztu i Flare-Upy (§2.2).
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
    // Min. 2 komórki, żeby pole ciepła miało jakikolwiek gradient.
    cellCount: s.intWhere('cellCount', (v) => v >= 2, '>= 2'),
    baseCookRate: s.doubleWhere('baseCookRate', _positive, '> 0'),
    baseHeat: s.doubleWhere('baseHeat', _positive, '> 0'),
    // Amplituda > baseHeat jest dozwolona — daje strefy wygaszone (0.0).
    noiseAmplitude: s.doubleWhere('noiseAmplitude', _nonNegative, '>= 0'),
    // Mnożnik < 1 chłodziłby ruszt zamiast go podpalać.
    flareUpHeatMultiplier: s.doubleWhere(
      'flareUpHeatMultiplier',
      (v) => v >= 1,
      '>= 1',
    ),
    flareUpDurationSec: s.doubleWhere('flareUpDurationSec', _positive, '> 0'),
    // Połowa szerokości rusztu `[-1, 1]`; 1.0 = strefa może objąć cały ruszt.
    flareUpZoneHalfWidthNorm: s.doubleWhere(
      'flareUpZoneHalfWidthNorm',
      (v) => v > 0 && v <= 1,
      '(0, 1]',
    ),
    flareUpStartRound: s.intWhere('flareUpStartRound', (v) => v >= 1, '>= 1'),
  );

  final int cellCount;
  final double baseCookRate;

  /// Średni żar węgielków (1.0 = normalny żar wg §2.2).
  final double baseHeat;

  /// Odchylenie szumu od [baseHeat]; ciepło przycinane do `>= 0`.
  final double noiseAmplitude;
  final double flareUpHeatMultiplier;
  final double flareUpDurationSec;

  /// Promień strefy Flare-Upu w jednostkach `x`; mnożnik maleje
  /// od środka do krawędzi strefy.
  final double flareUpZoneHalfWidthNorm;
  final int flareUpStartRound;
}
