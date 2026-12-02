part of 'game_config.dart';

/// Dripping grease that ignites under a standing sausage (§2.2, D-034).
///
/// `dripScaleRange` and `heatMultiplierRange` are difficulty ranges
/// (`d = 0` → `d = 1`); their `d = 1` ends are the run-progress caps.
final class GreaseConfig {
  const GreaseConfig({
    required this.igniteAfterSec,
    required this.soakDecayPerSec,
    required this.fireRampSec,
    required this.burnoutSec,
    required this.dripScaleRange,
    required this.heatMultiplierRange,
    required this.combinedHeatMultiplierCap,
  });

  factory GreaseConfig._read(JsonSection s) {
    final config = GreaseConfig(
      igniteAfterSec: s.doubleWhere('igniteAfterSec', _positive, '> 0'),
      soakDecayPerSec: s.doubleWhere('soakDecayPerSec', _nonNegative, '>= 0'),
      fireRampSec: s.doubleWhere('fireRampSec', _positive, '> 0'),
      burnoutSec: s.doubleWhere('burnoutSec', _positive, '> 0'),
      dripScaleRange: s.rangeWhere('dripScaleRange', _positive, '> 0'),
      // A multiplier < 1 would cool the grill instead of burning it.
      heatMultiplierRange: s.rangeWhere(
        'heatMultiplierRange',
        (v) => v >= 1,
        '>= 1',
      ),
      combinedHeatMultiplierCap: s.doubleWhere(
        'combinedHeatMultiplierCap',
        (v) => v >= 1,
        '>= 1',
      ),
    );
    config._checkCap(s);
    return config;
  }

  /// Standing time (at drip scale 1) before a cell under the sausage ignites.
  final double igniteAfterSec;

  /// How fast unlit grease soaks away, in standing-seconds per second.
  final double soakDecayPerSec;

  /// Time for a freshly ignited cell to reach full fire.
  final double fireRampSec;

  /// Time a burning cell keeps burning after the sausage leaves it.
  final double burnoutSec;
  final Range<double> dripScaleRange;
  final Range<double> heatMultiplierRange;

  /// Ceiling of flare × grease on one cell.
  final double combinedHeatMultiplierCap;

  /// The cap must never weaken burning grease on its own.
  void _checkCap(JsonSection s) {
    final strongest = heatMultiplierRange.start > heatMultiplierRange.end
        ? heatMultiplierRange.start
        : heatMultiplierRange.end;
    s.requireThat(
      combinedHeatMultiplierCap >= strongest,
      'combinedHeatMultiplierCap',
      combinedHeatMultiplierCap,
      '>= heatMultiplierRange at both ends',
    );
  }

  /// Nor a Flare-Up on its own.
  void _checkAgainst(HeatConfig heat, JsonSection s) => s.requireThat(
    combinedHeatMultiplierCap >= heat.flareUpHeatMultiplier,
    'combinedHeatMultiplierCap',
    combinedHeatMultiplierCap,
    '>= heat.flareUpHeatMultiplier',
  );
}
