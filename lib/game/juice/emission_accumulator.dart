/// Turns a continuous emission rate into whole particles per frame, carrying
/// the fraction over so low rates still emit at the right average.
final class EmissionAccumulator {
  double _carry = 0;

  /// Particles to emit this frame; a non-positive or invalid rate or `dt`
  /// emits nothing, and a stopped rate drops the carried fraction so a
  /// later restart does not puff immediately.
  int take(double ratePerSec, double dt) {
    if (!(ratePerSec > 0) || !ratePerSec.isFinite) {
      _carry = 0;
      return 0;
    }
    if (!(dt > 0) || !dt.isFinite) return 0;
    _carry += ratePerSec * dt;
    final whole = _carry.floor();
    _carry -= whole;
    return whole;
  }
}
