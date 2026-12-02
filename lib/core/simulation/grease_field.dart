import 'dart:collection';
import 'dart:math' as math;

import '../../config/game_config.dart';
import '../difficulty/round_params.dart';
import 'grid.dart';

/// Grease puddles on the heat-field cells (§2.2, D-034): standing over a cell
/// fills it with grease until it ignites; a burning cell ramps up to full
/// fire and burns out [GreaseConfig.burnoutSec] after the sausage leaves.
///
/// Deterministic — state depends only on drip positions and `dt`.
final class GreaseField {
  GreaseField({
    required this._config,
    required int cellCount,
    required double sausageHalfWidth,
  }) : _halfWidth = sausageHalfWidth,
       _fuel = List<double>.filled(cellCount, 0),
       _ramp = List<double>.filled(cellCount, 0),
       _burnLeft = List<double>.filled(cellCount, 0),
       _fire = List<double>.filled(cellCount, 0) {
    if (!(sausageHalfWidth >= 0) || sausageHalfWidth.isInfinite) {
      throw ArgumentError.value(sausageHalfWidth, 'sausageHalfWidth', '>= 0');
    }
    _fireView = UnmodifiableListView(_fire);
  }

  final GreaseConfig _config;
  final double _halfWidth;

  /// Standing-seconds (scaled by drip) collected by each unlit cell.
  final List<double> _fuel;

  /// Fire build-up `[0, 1]` since ignition.
  final List<double> _ramp;

  /// Seconds of burning left once the sausage is gone; `> 0` = burning.
  final List<double> _burnLeft;
  final List<double> _fire;
  late final UnmodifiableListView<double> _fireView;

  GreaseStrength _strength = GreaseStrength.inert;
  double? _ignitedAt;

  int get cellCount => _fire.length;

  /// Fire intensity per cell, `0` (no fire) to `1` (full fire).
  List<double> get fire => _fireView;

  bool isBurning(int index) => _burnLeft[index] > 0;

  /// Mean `x` of the cells that ignited during the last [tick], or `null`.
  double? get ignitedAt => _ignitedAt;

  void setStrength(GreaseStrength strength) {
    final drip = strength.dripScale;
    final heat = strength.heatMultiplier;
    if (!(drip > 0) || drip.isInfinite) {
      throw ArgumentError.value(drip, 'dripScale', 'must be finite and > 0');
    }
    if (!(heat >= 1) || heat.isInfinite) {
      throw ArgumentError.value(heat, 'heatMultiplier', 'must be >= 1');
    }
    _strength = strength;
  }

  /// [dripX] = sausage center dripping this frame, `null` when nothing drips.
  void tick(double dt, {double? dripX}) {
    if (!(dt >= 0) || dt.isInfinite) {
      throw ArgumentError.value(dt, 'dt', 'must be finite and >= 0');
    }
    if (dripX != null && dripX.isNaN) {
      throw ArgumentError.value(dripX, 'dripX', 'must not be NaN');
    }
    final covered = dripX == null ? null : _coveredCells(dripX);
    var ignited = 0;
    var ignitedSum = 0.0;
    for (var i = 0; i < _fire.length; i++) {
      final under = covered != null && i >= covered.$1 && i <= covered.$2;
      if (isBurning(i)) {
        _tickBurning(i, dt, under: under);
      } else if (_tickUnlit(i, dt, under: under)) {
        ignited++;
        ignitedSum += gridCellCenterX(i, _fire.length);
      }
      _fire[i] = isBurning(i)
          ? math.min(_ramp[i], _burnLeft[i] / _config.burnoutSec)
          : 0;
    }
    _ignitedAt = ignited == 0 ? null : ignitedSum / ignited;
  }

  /// Heat multiplier of cell [index] alone.
  double heatMultiplierAt(int index) =>
      1 + (_strength.heatMultiplier - 1) * _fire[index];

  /// Stacks the cell's grease fire onto [otherMultiplier] (a Flare-Up) under
  /// the combined cap.
  double stackOnto(int index, double otherMultiplier) => math.min(
    otherMultiplier * heatMultiplierAt(index),
    _config.combinedHeatMultiplierCap,
  );

  /// Wipes all grease (new run).
  void clear() {
    _fuel.fillRange(0, _fuel.length, 0);
    _ramp.fillRange(0, _ramp.length, 0);
    _burnLeft.fillRange(0, _burnLeft.length, 0);
    _fire.fillRange(0, _fire.length, 0);
    _ignitedAt = null;
  }

  /// Returns whether the cell ignited.
  bool _tickUnlit(int i, double dt, {required bool under}) {
    if (!under) {
      _fuel[i] = math.max(0, _fuel[i] - dt * _config.soakDecayPerSec);
      return false;
    }
    _fuel[i] += dt * _strength.dripScale;
    if (_fuel[i] < _config.igniteAfterSec) return false;
    _fuel[i] = 0;
    _ramp[i] = 0;
    _burnLeft[i] = _config.burnoutSec;
    return true;
  }

  void _tickBurning(int i, double dt, {required bool under}) {
    _ramp[i] = math.min(1, _ramp[i] + dt / _config.fireRampSec);
    if (under) {
      _burnLeft[i] = _config.burnoutSec;
      return;
    }
    _burnLeft[i] = math.max(0, _burnLeft[i] - dt);
    if (_burnLeft[i] == 0) _ramp[i] = 0;
  }

  /// Inclusive index range of cells under the sausage: every cell whose
  /// center lies within its half-width, plus the cell holding its center
  /// (so a sausage on a cell border drips on both neighbours).
  (int, int) _coveredCells(double x) {
    final n = _fire.length;
    final cx = x.clamp(-1.0, 1.0);
    final holding = ((cx + 1) / 2 * n).floor().clamp(0, n - 1);
    final first = ((cx - _halfWidth + 1) / 2 * n - 0.5).ceil();
    final last = ((cx + _halfWidth + 1) / 2 * n - 0.5).floor();
    return (
      math.max(0, math.min(first, holding)),
      math.min(n - 1, math.max(last, holding)),
    );
  }
}
