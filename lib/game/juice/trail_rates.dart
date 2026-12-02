/// Continuous emission rates (particles per second) that follow sausage
/// state rather than events: steam from the heat under it, warning smoke
/// from how burnt it looks.
final class TrailRates {
  const TrailRates({
    required this.steamPerSecAtBaseHeat,
    required this.baseHeat,
    required this.smokePerSecWhenBurnt,
  });

  final double steamPerSecAtBaseHeat;
  final double baseHeat;
  final double smokePerSecWhenBurnt;

  /// Proportional to [heat]; `0` for cold or invalid heat.
  double steamFor(double heat) {
    if (!(heat > 0) || !heat.isFinite || !(baseHeat > 0)) return 0;
    return steamPerSecAtBaseHeat * heat / baseHeat;
  }

  /// Proportional to the burnt layer opacity, clamped to `[0, 1]`.
  double smokeFor(double burntOpacity) {
    if (!(burntOpacity > 0)) return 0;
    return smokePerSecWhenBurnt * burntOpacity.clamp(0.0, 1.0);
  }
}
