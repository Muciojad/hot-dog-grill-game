import 'dart:math' as math;

/// Flight of one spark with linear drag: the speed decays as
/// `v0 · e^(−drag · t)`, so sparks shoot out fast and settle in place.
final class SparkMotion {
  const SparkMotion({
    required this.vx,
    required this.vy,
    required this.drag,
  }) : assert(drag > 0);

  /// Launch at [angle] (radians, 0 = right, Flame's y down) and [speed].
  factory SparkMotion.launch(double angle, double speed, double drag) =>
      SparkMotion(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        drag: drag,
      );

  final double vx;
  final double vy;
  final double drag;

  /// Velocity factor at time [t].
  double decayAt(double t) => math.exp(-drag * t);

  /// Distance factor covered by time [t]: `(1 − e^(−drag·t)) / drag`.
  double travelAt(double t) => (1 - decayAt(t)) / drag;

  /// Offset from the launch point at [t].
  (double, double) offsetAt(double t) {
    final d = travelAt(t);
    return (vx * d, vy * d);
  }

  /// Tail of the streak: where the spark was [streakSec] ago (clamped to
  /// the launch point), so faster sparks draw longer streaks.
  (double, double) tailAt(double t, double streakSec) =>
      offsetAt(math.max(0, t - streakSec));
}

/// Launch angles: either sideways (left or right cone of half-angle
/// [spread] around the horizontal) or in any direction.
abstract final class SparkAim {
  /// [side] `true` = right, [unit] in `[0, 1)` picks the angle in the cone.
  static double sideways({
    required bool right,
    required double spread,
    required double unit,
  }) {
    final base = right ? 0.0 : math.pi;
    return base + (2 * unit - 1) * spread;
  }

  static double anyDirection(double unit) => unit * 2 * math.pi;
}
