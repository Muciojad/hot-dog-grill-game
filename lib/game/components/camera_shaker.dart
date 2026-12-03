import 'dart:math' as math;

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import '../../config/game_config.dart';

/// Camera shake as sine `MoveEffect`s on the viewfinder. A new shake
/// replaces a running one, and the camera always ends exactly where it
/// rested, as each axis completes whole periods.
final class CameraShaker {
  CameraShaker(this._juice);

  /// The Y swing, relative to X, beating at half the X frequency so the
  /// shake does not move along one diagonal line.
  static const double _yAmplitudeShare = 0.7;

  final JuiceConfig _juice;
  final List<Effect> _running = [];
  Vector2? _rest;

  void shake(Viewfinder viewfinder) {
    if (_juice.shakeAmplitudeM <= 0) return;
    final rest = _rest ??= viewfinder.position.clone();
    for (final effect in _running) {
      effect.removeFromParent();
    }
    _running.clear();
    viewfinder.position = rest.clone();
    final duration = _juice.shakeDurationSec;
    final cycles = math.max(1, (duration * _juice.shakeFrequencyHz).round());
    final yCycles = math.max(1, (cycles / 2).round());
    // Both axes span exactly [duration]; summed per-frame deltas may drift
    // by float noise, so each axis snaps the camera back to rest at the end.
    void settle() => viewfinder.position = rest.clone();
    _running.addAll([
      _axis(
        Vector2(_juice.shakeAmplitudeM, 0),
        duration / cycles,
        cycles,
        settle,
      ),
      _axis(
        Vector2(0, _juice.shakeAmplitudeM * _yAmplitudeShare),
        duration / yCycles,
        yCycles,
        settle,
      ),
    ]);
    viewfinder.addAll(_running);
  }

  static MoveEffect _axis(
    Vector2 swing,
    double period,
    int cycles,
    void Function() onDone,
  ) => MoveEffect.by(
    swing,
    RepeatedEffectController(SineEffectController(period: period), cycles),
    onComplete: onDone,
  );
}
