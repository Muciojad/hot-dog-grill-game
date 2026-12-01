import 'controller_input_source.dart';

/// Collects frames arriving between game ticks (~50 Hz vs ~60 fps):
/// tilt from the latest frame, Push latched until the first [take].
final class InputLatch {
  double _tilt = 0;
  bool _push = false;

  void onFrame(ControllerFrame frame) {
    _tilt = frame.tiltX;
    _push = _push || frame.isPushTriggered;
  }

  /// Back to neutral, e.g. when the active input source changes.
  void clear() {
    _tilt = 0;
    _push = false;
  }

  /// Current state; consumes the latched Push.
  InputSnapshot take() {
    final snapshot = InputSnapshot(tilt: _tilt, push: _push);
    _push = false;
    return snapshot;
  }
}
