/// Parametry jednej rundy (parówki) wyliczone przez `DifficultyCurve`.
final class RoundParams {
  const RoundParams({
    required this.targetMin,
    required this.targetMax,
    required this.timeLimitSec,
    required this.noiseSpeed,
    required this.linearDamping,
    required this.flare,
  });

  /// Złote okno wysmażenia `[targetMin, targetMax]`, zawsze `min < max`.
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

/// Harmonogram Flare-Upów w rundzie: wyłączone (wczesne parówki) albo
/// cykl Telegraph → Active co `intervalSec`.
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

  /// Odstęp między startami kolejnych Flare-Upów; `telegraphSec < intervalSec`.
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
