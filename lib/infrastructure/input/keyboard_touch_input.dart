import 'dart:async';

import '../../config/game_config.dart';
import '../../core/input/controller_input_source.dart';
import '../../core/input/virtual_input_sink.dart';

/// Virtual controller — the default fallback on Web/desktop (§3 item 3).
///
/// Tilt approaches its target at a constant `virtualTiltRampPerSec` rate (also
/// when returning to 0, without overshoot). Push is held until the next
/// frame; presses during `pushCooldownMs` are dropped, just like in
/// `ImuGestureDetector` — cadence complies with the Anti-Cheat rule (D-018).
/// Frame IMU fields are zero.
final class KeyboardTouchInput
    implements ControllerInputSource, VirtualInputSink, FrameDrivenInput {
  KeyboardTouchInput(this._config);

  /// `seqNum` wraps like the uint16 in BLE frames (§3).
  static const int _seqModulo = 1 << 16;
  static const double _msPerSec = 1000;

  final InputConfig _config;
  final StreamController<ControllerFrame> _frames =
      StreamController<ControllerFrame>.broadcast();

  double _target = 0;
  double _tilt = 0;
  double _elapsedMs = 0;
  int _seqNum = 0;
  bool _pushPending = false;
  double _cooldownLeftMs = 0;
  bool _disposed = false;

  @override
  Stream<ControllerFrame> get frames => _frames.stream;

  @override
  void setTiltTarget(double target) {
    if (_disposed) return;
    _target = target.isFinite ? target.clamp(-1.0, 1.0) : 0;
  }

  @override
  void releaseTilt() => setTiltTarget(0);

  /// Push waits for the next [advance]; cooldown counts from the frame that
  /// carried the Push (as in `ImuGestureDetector`), so a `dt` spike cannot
  /// shrink the gap between Push frames below `pushCooldownMs`.
  @override
  void pressPush() {
    if (_disposed || _pushPending || _cooldownLeftMs > 0) return;
    _pushPending = true;
  }

  @override
  void advance(double dtSec) {
    if (_disposed || !dtSec.isFinite || dtSec <= 0) return;
    final dtMs = dtSec * _msPerSec;
    _elapsedMs += dtMs;
    _cooldownLeftMs = (_cooldownLeftMs - dtMs).clamp(0, double.infinity);
    _tilt = _stepTowardTarget(_config.virtualTiltRampPerSec * dtSec);
    _frames.add(_nextFrame());
  }

  double _stepTowardTarget(double maxStep) {
    final delta = _target - _tilt;
    if (delta.abs() <= maxStep) return _target;
    return _tilt + (delta > 0 ? maxStep : -maxStep);
  }

  ControllerFrame _nextFrame() {
    final frame = ControllerFrame(
      timestampMs: _elapsedMs.round(),
      seqNum: _seqNum,
      ax: 0,
      ay: 0,
      az: 0,
      gx: 0,
      tiltX: _tilt,
      isPushTriggered: _pushPending,
    );
    _seqNum = (_seqNum + 1) % _seqModulo;
    if (_pushPending) _cooldownLeftMs = _config.pushCooldownMs.toDouble();
    _pushPending = false;
    return frame;
  }

  /// No display or vibration — feedback is ignored.
  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async {}

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _frames.close();
  }
}
