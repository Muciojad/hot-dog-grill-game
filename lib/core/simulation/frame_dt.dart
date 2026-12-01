/// Frame `dt` fed to the simulation and physics (D-019): spikes (tab
/// switch, debugger pause) are capped at [maxDt]; negative or non-finite
/// values mean no step at all.
double clampFrameDt(double dt, double maxDt) =>
    dt.isFinite && dt > 0 ? (dt < maxDt ? dt : maxDt) : 0;
