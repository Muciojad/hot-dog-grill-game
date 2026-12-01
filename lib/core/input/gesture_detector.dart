import 'dart:math' as math;

import '../../config/game_config.dart';
import 'controller_input_source.dart';
import 'imu_sample.dart';

/// Detects Tilt and Push from consecutive IMU samples (§2.4).
///
/// The `Imu` prefix avoids clashing with the `GestureDetector` widget.
/// Time comes solely from sample `timestampMs`. Time going backwards (device
/// reboot, uint32 wrap after ~49 days) counts as `dt` 0 — we lose one
/// sample's worth of elapsed time, then counting resumes from the new base.
///
/// Push is the acceleration magnitude deviating from 1 g in either direction;
/// with a threshold ≥ 1 g free fall (magnitude → 0) cannot trigger it — only
/// a deliberate shove does (intended, D-018).
final class ImuGestureDetector {
  ImuGestureDetector(this._config);

  /// Acceleration vector magnitude at rest (gravity), in `g`.
  static const double _restMagnitudeG = 1;

  final InputConfig _config;

  int? _lastTimestampMs;
  double _tilt = 0;
  double _cooldownLeftMs = 0;

  /// Push is possible only after a sample below the threshold — guards against
  /// a phantom Push on connect and multiple Pushes from a single impulse.
  bool _armed = false;

  /// Forgets the previous session's state (new connection, source switch):
  /// the next sample initialises the filter and Push must be re-armed.
  void reset() {
    _lastTimestampMs = null;
    _tilt = 0;
    _cooldownLeftMs = 0;
    _armed = false;
  }

  /// Frame for [sample], or `null` when the sample has infinite/NaN values
  /// (dropped, detector state unchanged).
  ControllerFrame? process(ImuSample sample) {
    if (!sample.isFinite) return null;
    final isFirst = _lastTimestampMs == null;
    final dtMs = _advanceClock(sample.timestampMs);
    _tilt = _filterTilt(_targetTilt(sample.ax), dtMs, isFirst: isFirst);
    final push = _detectPush(sample, dtMs);
    return ControllerFrame(
      timestampMs: sample.timestampMs,
      seqNum: sample.seqNum,
      ax: sample.ax,
      ay: sample.ay,
      az: sample.az,
      gx: sample.gx,
      tiltX: _tilt,
      isPushTriggered: push,
    );
  }

  int _advanceClock(int timestampMs) {
    final last = _lastTimestampMs;
    _lastTimestampMs = timestampMs;
    if (last == null) return 0;
    return math.max(0, timestampMs - last);
  }

  double _targetTilt(double ax) {
    final raw = (ax / _config.tiltFullScaleG).clamp(-1.0, 1.0);
    final deadZone = _config.tiltDeadZone;
    final magnitude = raw.abs();
    if (magnitude <= deadZone) return 0;
    return raw.sign * (magnitude - deadZone) / (1 - deadZone);
  }

  double _filterTilt(double target, int dtMs, {required bool isFirst}) {
    final tau = _config.tiltFilterTimeConstantMs;
    if (isFirst || tau == 0) return target;
    final alpha = 1 - math.exp(-dtMs / tau);
    return _tilt + alpha * (target - _tilt);
  }

  bool _detectPush(ImuSample s, int dtMs) {
    _cooldownLeftMs = math.max(0, _cooldownLeftMs - dtMs);
    final magnitude = math.sqrt(s.ax * s.ax + s.ay * s.ay + s.az * s.az);
    final isImpulse =
        (magnitude - _restMagnitudeG).abs() > _config.pushThresholdG;
    if (!isImpulse) {
      _armed = true;
      return false;
    }
    final fires = _armed && _cooldownLeftMs == 0;
    // An impulse started during cooldown also disarms — it won't fire once cooldown ends.
    _armed = false;
    if (fires) _cooldownLeftMs = _config.pushCooldownMs.toDouble();
    return fires;
  }
}
