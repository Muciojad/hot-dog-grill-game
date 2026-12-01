import 'dart:async';

import '../../config/game_config.dart';
import '../../core/input/controller_input_source.dart';
import '../../core/input/virtual_input_sink.dart';

/// Wirtualny kontroler — domyślny fallback na Web/desktopie (§3 pkt 3).
///
/// Tilt zbliża się do celu ze stałym tempem `virtualTiltRampPerSec` (także
/// przy powrocie do 0, bez przestrzelenia). Push jest trzymany do najbliższej
/// ramki; naciśnięcia w trakcie `pushCooldownMs` przepadają, tak jak
/// w `ImuGestureDetector` — kadencja zgodna z regułą Anti-Cheat (D-018).
/// Pola IMU ramek są zerowe.
final class KeyboardTouchInput
    implements ControllerInputSource, VirtualInputSink, FrameDrivenInput {
  KeyboardTouchInput(this._config);

  /// `seqNum` zawija się jak uint16 w ramkach BLE (§3).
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

  /// Push czeka na najbliższe [advance]; cooldown liczy się od ramki, w której
  /// Push wyszedł (jak w `ImuGestureDetector`), więc skok `dt` nie skraca
  /// odstępu między ramkami z Pushem poniżej `pushCooldownMs`.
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

  /// Brak wyświetlacza i wibracji — feedback ignorowany.
  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async {}

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _frames.close();
  }
}
