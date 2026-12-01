import 'controller_input_source.dart';

/// Zbiera ramki napływające między tickami gry (~50 Hz vs ~60 fps):
/// tilt z ostatniej ramki, Push zapamiętany do pierwszego [take].
final class InputLatch {
  double _tilt = 0;
  bool _push = false;

  void onFrame(ControllerFrame frame) {
    _tilt = frame.tiltX;
    _push = _push || frame.isPushTriggered;
  }

  /// Bieżący stan; zużywa zapamiętany Push.
  InputSnapshot take() {
    final snapshot = InputSnapshot(tilt: _tilt, push: _push);
    _push = false;
    return snapshot;
  }
}
