import '../simulation/frame_dt.dart';

/// Virtual controller intents (keyboard, drag, "PACK!" button).
/// The UI and the game's `KeyboardEvents` know only this interface.
abstract interface class VirtualInputSink {
  /// Target tilt in `[-1, 1]`; out-of-range values are clamped,
  /// NaN/±Inf treated as 0. The current tilt approaches the target smoothly.
  void setTiltTarget(double target);

  /// Control released — tilt smoothly returns to 0.
  void releaseTilt();

  /// One-shot Push impulse (Space / "PACK!").
  void pressPush();
}

/// Source without its own clock: frames are produced when the game loop
/// advances time (`HotdogForgeGame.update(dt)`, D-019) — no timers in the input layer.
abstract interface class FrameDrivenInput implements LoopDriven {
  /// Advances time by [dtSec] seconds and emits one frame; `dtSec ≤ 0`
  /// or infinite/NaN — no state change and no frame.
  @override
  void advance(double dtSec);
}
