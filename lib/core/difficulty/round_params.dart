/// Parameters of a single round (sausage) computed by `DifficultyCurve`.
final class RoundParams {
  const RoundParams({
    required this.targetMin,
    required this.targetMax,
    required this.timeLimitSec,
    required this.noiseSpeed,
    required this.linearDamping,
    required this.flare,
    this.grease = GreaseStrength.inert,
  });

  /// Golden doneness window `[targetMin, targetMax]`, always `min < max` and
  /// within `DifficultyConfig.windowBounds`.
  final double targetMin;
  final double targetMax;
  final double timeLimitSec;
  final double noiseSpeed;
  final double linearDamping;
  final FlareSchedule flare;
  final GreaseStrength grease;

  @override
  bool operator ==(Object other) =>
      other is RoundParams &&
      other.targetMin == targetMin &&
      other.targetMax == targetMax &&
      other.timeLimitSec == timeLimitSec &&
      other.noiseSpeed == noiseSpeed &&
      other.linearDamping == linearDamping &&
      other.flare == flare &&
      other.grease == grease;

  @override
  int get hashCode => Object.hash(
    targetMin,
    targetMax,
    timeLimitSec,
    noiseSpeed,
    linearDamping,
    flare,
    grease,
  );

  @override
  String toString() =>
      'RoundParams(window: [$targetMin, $targetMax], time: $timeLimitSec, '
      'noise: $noiseSpeed, damping: $linearDamping, flare: $flare, '
      'grease: $grease)';
}

/// Grease drip speed and fire strength for a round (D-034).
final class GreaseStrength {
  const GreaseStrength({required this.dripScale, required this.heatMultiplier});

  /// Grease still collects and ignites, but its fire adds no heat (×1).
  static const inert = GreaseStrength(dripScale: 1, heatMultiplier: 1);

  /// Multiplies standing time towards ignition (`> 0`).
  final double dripScale;

  /// Heat multiplier of a fully burning cell (`>= 1`).
  final double heatMultiplier;

  @override
  bool operator ==(Object other) =>
      other is GreaseStrength &&
      other.dripScale == dripScale &&
      other.heatMultiplier == heatMultiplier;

  @override
  int get hashCode => Object.hash(dripScale, heatMultiplier);

  @override
  String toString() => 'GreaseStrength(drip: $dripScale, ×$heatMultiplier)';
}

/// Flare-Up schedule for a round: disabled (early sausages) or a
/// Telegraph → Active cycle every `intervalSec`.
sealed class FlareSchedule {
  const FlareSchedule();
}

final class FlaresDisabled extends FlareSchedule {
  const FlaresDisabled();

  @override
  bool operator ==(Object other) => other is FlaresDisabled;

  @override
  int get hashCode => (FlaresDisabled).hashCode;

  @override
  String toString() => 'FlaresDisabled';
}

final class FlaresEnabled extends FlareSchedule {
  const FlaresEnabled({required this.intervalSec, required this.telegraphSec});

  /// Time between consecutive Flare-Up starts; `telegraphSec < intervalSec`.
  final double intervalSec;
  final double telegraphSec;

  @override
  bool operator ==(Object other) =>
      other is FlaresEnabled &&
      other.intervalSec == intervalSec &&
      other.telegraphSec == telegraphSec;

  @override
  int get hashCode => Object.hash(intervalSec, telegraphSec);

  @override
  String toString() =>
      'FlaresEnabled(interval: $intervalSec, telegraph: $telegraphSec)';
}
