/// Model without its own clock, advanced by the game loop once per tick
/// with the clamped `dt` (D-019).
abstract interface class LoopDriven {
  void advance(double dtSec);
}

/// Frame `dt` fed to the simulation and physics (D-019): spikes (tab
/// switch, debugger pause) are capped at [maxDt]; negative or non-finite
/// values mean no step at all.
double clampFrameDt(double dt, double maxDt) =>
    dt.isFinite && dt > 0 ? (dt < maxDt ? dt : maxDt) : 0;
