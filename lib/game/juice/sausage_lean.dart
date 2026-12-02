/// Sprite lean in radians from the rolling velocity (§2.1: rolling shows
/// through `vx`); positive `vx` leans with a positive angle.
final class SausageLean {
  const SausageLean({required this.radPerMps, required this.maxRad});

  final double radPerMps;
  final double maxRad;

  double angleFor(double vx) {
    if (!vx.isFinite) return 0;
    return (vx * radPerMps).clamp(-maxRad, maxRad);
  }
}
