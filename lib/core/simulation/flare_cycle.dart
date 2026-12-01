import 'dart:math' as math;

import '../difficulty/round_params.dart';

/// Flare-Up cycle phase (§2.2): Idle → Telegraph → Active → Idle …
sealed class FlarePhase {
  const FlarePhase({required this.elapsedSec, required this.durationSec});

  final double elapsedSec;

  /// `double.infinity` for Idle when Flare-Ups are disabled.
  final double durationSec;

  double get remainingSec => durationSec - elapsedSec;
}

final class FlareIdle extends FlarePhase {
  const FlareIdle({required super.elapsedSec, required super.durationSec});

  @override
  String toString() => 'FlareIdle($elapsedSec / $durationSec)';
}

/// Phase with a fire zone centered at [zoneCenter] (`x ∈ [-1, 1]`).
sealed class FlareZonePhase extends FlarePhase {
  const FlareZonePhase({
    required this.zoneCenter,
    required super.elapsedSec,
    required super.durationSec,
  });

  final double zoneCenter;

  /// Phase progress `[0, 1]` — for warning pulses / flame VFX.
  double get progress => (elapsedSec / durationSec).clamp(0.0, 1.0);
}

/// Warning blink of the zone — heat not yet affected.
final class FlareTelegraph extends FlareZonePhase {
  const FlareTelegraph({
    required super.zoneCenter,
    required super.elapsedSec,
    required super.durationSec,
  });

  @override
  String toString() =>
      'FlareTelegraph(@$zoneCenter, $elapsedSec / $durationSec)';
}

/// Flare burst — heat in the zone is scaled by the Flare-Up multiplier.
final class FlareActive extends FlareZonePhase {
  const FlareActive({
    required super.zoneCenter,
    required super.elapsedSec,
    required super.durationSec,
  });

  @override
  String toString() => 'FlareActive(@$zoneCenter, $elapsedSec / $durationSec)';
}

/// Deterministic Flare-Up clock. Telegraph starts every `intervalSec`
/// (the first one `intervalSec` after round start); when `telegraph + active`
/// does not fit in the interval, the next flare waits for the previous one
/// to end — phases never overlap.
final class FlareCycle {
  FlareCycle({
    required this._activeDurationSec,
    required this._heatMultiplier,
    required this._zoneHalfWidth,
    required this._random,
  });

  final double _activeDurationSec;
  final double _heatMultiplier;
  final double _zoneHalfWidth;
  final math.Random _random;

  /// `null` = Flare-Ups disabled in the current round.
  FlaresEnabled? _enabled;
  FlarePhase _phase = _idleForever;

  static const FlarePhase _idleForever = FlareIdle(
    elapsedSec: 0,
    durationSec: double.infinity,
  );

  FlarePhase get phase => _phase;

  /// Resets the clock to round start. Phase durations must be `> 0` — otherwise
  /// [tick] would loop forever on zero-length boundaries.
  void start(FlareSchedule schedule) {
    if (schedule case FlaresEnabled(:final intervalSec, :final telegraphSec)) {
      _checkPositive(intervalSec, 'intervalSec');
      _checkPositive(telegraphSec, 'telegraphSec');
      _checkPositive(_activeDurationSec, 'activeDurationSec');
    }
    _enabled = switch (schedule) {
      FlaresDisabled() => null,
      final FlaresEnabled enabled => enabled,
    };
    _phase = switch (schedule) {
      FlaresDisabled() => _idleForever,
      FlaresEnabled(:final intervalSec) => FlareIdle(
        elapsedSec: 0,
        durationSec: intervalSec,
      ),
    };
  }

  /// Walks through every phase boundary that fits within [dt].
  ///
  /// Whole cycles that fit within [dt] are skipped without allocation, but
  /// each still consumes one zone draw — the state is identical to many
  /// small steps. Cost still grows linearly with `dt / cycle`, so the
  /// game loop clamps `dt` (standard §4).
  void tick(double dt) {
    if (!(dt >= 0) || dt.isInfinite) {
      throw ArgumentError.value(dt, 'dt', 'must be finite and >= 0');
    }
    var left = dt;
    while (_phase.remainingSec <= left) {
      left -= _phase.remainingSec;
      _phase = _next();
      left = _skipFullCycles(left);
    }
    _phase = _advanced(_phase, left);
  }

  /// At the start of the gap after Active (Idle, `elapsed == 0`) an
  /// Idle → Telegraph → Active cycle lasts exactly `max(interval, telegraph +
  /// active)`; skips as many such cycles as fit entirely within [left].
  double _skipFullCycles(double left) {
    final enabled = _enabled;
    final phase = _phase;
    if (enabled == null || phase is! FlareIdle || phase.elapsedSec != 0) {
      return left;
    }
    final cycleSec =
        phase.durationSec + enabled.telegraphSec + _activeDurationSec;
    final cycles = (left / cycleSec).floor();
    for (var i = 0; i < cycles; i++) {
      _drawZoneCenter();
    }
    return left - cycles * cycleSec;
  }

  /// Heat multiplier at [x]: `1` outside the Active phase and outside the zone,
  /// up to [_heatMultiplier] at the zone center (soft smoothstep edge).
  double heatMultiplierAt(double x) {
    final phase = _phase;
    if (phase is! FlareActive) return 1;
    final distance = (x - phase.zoneCenter).abs() / _zoneHalfWidth;
    if (distance >= 1) return 1;
    final w = 1 - distance;
    final smooth = w * w * (3 - 2 * w);
    return 1 + (_heatMultiplier - 1) * smooth;
  }

  FlarePhase _next() {
    final enabled = _enabled;
    if (enabled == null) return _idleForever;
    return switch (_phase) {
      FlareIdle() => FlareTelegraph(
        zoneCenter: _drawZoneCenter(),
        elapsedSec: 0,
        durationSec: enabled.telegraphSec,
      ),
      FlareTelegraph(:final zoneCenter) => FlareActive(
        zoneCenter: zoneCenter,
        elapsedSec: 0,
        durationSec: _activeDurationSec,
      ),
      FlareActive() => FlareIdle(
        elapsedSec: 0,
        durationSec: math.max(
          0,
          enabled.intervalSec - enabled.telegraphSec - _activeDurationSec,
        ),
      ),
    };
  }

  double _drawZoneCenter() => _random.nextDouble() * 2 - 1;

  static void _checkPositive(double value, String name) {
    if (!(value > 0) || value.isInfinite) {
      throw ArgumentError.value(value, name, 'must be finite and > 0');
    }
  }

  static FlarePhase _advanced(FlarePhase phase, double dt) {
    final elapsed = phase.elapsedSec + dt;
    return switch (phase) {
      FlareIdle(:final durationSec) => FlareIdle(
        elapsedSec: elapsed,
        durationSec: durationSec,
      ),
      FlareTelegraph(:final zoneCenter, :final durationSec) => FlareTelegraph(
        zoneCenter: zoneCenter,
        elapsedSec: elapsed,
        durationSec: durationSec,
      ),
      FlareActive(:final zoneCenter, :final durationSec) => FlareActive(
        zoneCenter: zoneCenter,
        elapsedSec: elapsed,
        durationSec: durationSec,
      ),
    };
  }
}
