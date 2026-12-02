import '../core/input/virtual_input_sink.dart';

/// On-screen tilt and Push buttons → the virtual controller (FLAME_GUIDELINES
/// §6). Both tilt buttons held cancel out; none held lets the tilt ease back.
final class TouchControls {
  TouchControls(this._sink);

  final VirtualInputSink _sink;
  bool _left = false;
  bool _right = false;

  void holdLeft(bool held) {
    _left = held;
    _sync();
  }

  void holdRight(bool held) {
    _right = held;
    _sync();
  }

  void push() => _sink.pressPush();

  void _sync() {
    if (!_left && !_right) {
      _sink.releaseTilt();
      return;
    }
    _sink.setTiltTarget((_right ? 1.0 : 0.0) - (_left ? 1.0 : 0.0));
  }
}
