/// Parameters of a single round (sausage) computed by `DifficultyCurve`.
final class RoundParams {
  const RoundParams({
    required this.targetMin,
    required this.targetMax,
    required this.timeLimitSec,
    required this.noiseSpeed,
    required this.linearDamping,
    required this.flare,
  });

  /// Golden doneness window `[targetMin, targetMax]`, always `min < max` and
  /// within `DifficultyConfig.windowBounds`.
  final double targetMin;
  final double targetMax;
  final double timeLimitSec;
  final double noiseSpeed;
  final double linearDamping;
  final FlareSchedule flare;

  @override
  bool operator ==(Object other) =>
      other is RoundParams &&
      other.targetMin == targetMin &&
      other.targetMax == targetMax &&
      other.timeLimitSec == timeLimitSec &&
      other.noiseSpeed == noiseSpeed &&
      other.linearDamping == linearDamping &&
      other.flare == flare;

  @override
  int get hashCode => Object.hash(
    targetMin,
    targetMax,
    timeLimitSec,
    noiseSpeed,
    linearDamping,
    flare,
  );

  @override
  String toString() =>
      'RoundParams(window: [$targetMin, $targetMax], time: $timeLimitSec, '
      'noise: $noiseSpeed, damping: $linearDamping, flare: $flare)';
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
