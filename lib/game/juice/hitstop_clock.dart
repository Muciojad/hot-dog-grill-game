/// Hitstop timing. It runs on real (unscaled) frame time, so even a time
/// scale of `0` ends on schedule.
final class HitstopClock {
  HitstopClock({required this.slowScale})
    : assert(slowScale >= 0 && slowScale < 1);

  final double slowScale;
  double _remainingSec = 0;

  bool get isActive => _remainingSec > 0;

  /// Scale for the world and the simulation this frame.
  double get timeScale => isActive ? slowScale : 1;

  /// Overlapping hitstops do not add up: the longer remainder wins.
  void trigger(double durationSec) {
    if (durationSec > _remainingSec) _remainingSec = durationSec;
  }

  void advance(double realDt) {
    if (!(realDt > 0)) return;
    final left = _remainingSec - realDt;
    _remainingSec = left > _roundingSlackSec ? left : 0;
  }

  // Float leftovers like 0.07 − 0.05 − 0.02 must not cost an extra frame.
  static const double _roundingSlackSec = 1e-9;
}
