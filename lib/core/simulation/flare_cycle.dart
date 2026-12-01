import 'dart:math' as math;

import '../difficulty/round_params.dart';

/// Faza cyklu Flare-Upu (§2.2): Idle → Telegraph → Active → Idle …
sealed class FlarePhase {
  const FlarePhase({required this.elapsedSec, required this.durationSec});

  final double elapsedSec;

  /// `double.infinity` dla Idle, gdy Flare-Upy są wyłączone.
  final double durationSec;

  double get remainingSec => durationSec - elapsedSec;
}

final class FlareIdle extends FlarePhase {
  const FlareIdle({required super.elapsedSec, required super.durationSec});

  @override
  String toString() => 'FlareIdle($elapsedSec / $durationSec)';
}

/// Faza ze strefą ognia wycentrowaną w [zoneCenter] (`x ∈ [-1, 1]`).
sealed class FlareZonePhase extends FlarePhase {
  const FlareZonePhase({
    required this.zoneCenter,
    required super.elapsedSec,
    required super.durationSec,
  });

  final double zoneCenter;

  /// Postęp fazy `[0, 1]` — do pulsowania ostrzeżenia / VFX płomienia.
  double get progress => (elapsedSec / durationSec).clamp(0.0, 1.0);
}

/// Ostrzegawcze mruganie strefy — ciepło jeszcze bez zmian.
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

/// Buchnięcie — ciepło w strefie mnożone przez mnożnik Flare-Upu.
final class FlareActive extends FlareZonePhase {
  const FlareActive({
    required super.zoneCenter,
    required super.elapsedSec,
    required super.durationSec,
  });

  @override
  String toString() => 'FlareActive(@$zoneCenter, $elapsedSec / $durationSec)';
}

/// Deterministyczny zegar Flare-Upów. Telegraph startuje co `intervalSec`
/// (pierwszy po `intervalSec` od startu rundy); gdy `telegraph + active`
/// nie mieści się w interwale, kolejny flare czeka na koniec poprzedniego —
/// fazy nigdy się nie nakładają.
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

  /// `null` = Flare-Upy wyłączone w bieżącej rundzie.
  FlaresEnabled? _enabled;
  FlarePhase _phase = _idleForever;

  static const FlarePhase _idleForever = FlareIdle(
    elapsedSec: 0,
    durationSec: double.infinity,
  );

  FlarePhase get phase => _phase;

  /// Resetuje zegar na początek rundy. Czasy faz muszą być `> 0` — inaczej
  /// [tick] kręciłby się w nieskończoność na granicach zerowej długości.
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

  /// Przechodzi przez wszystkie granice faz mieszczące się w [dt].
  ///
  /// Pełne cykle mieszczące się w [dt] są przeskakiwane bez alokacji, ale
  /// zużywają po jednym losowaniu strefy — stan jest identyczny jak przy
  /// wielu małych krokach. Koszt nadal rośnie liniowo z `dt / cykl`, więc
  /// pętla gry clampuje `dt` (standard §4).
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

  /// Na początku przerwy po Active (Idle, `elapsed == 0`) cykl
  /// Idle → Telegraph → Active trwa dokładnie `max(interval, telegraph +
  /// active)`; przeskakuje tyle takich cykli, ile w całości mieści [left].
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

  /// Mnożnik ciepła w punkcie [x]: `1` poza fazą Active i poza strefą,
  /// do [_heatMultiplier] w środku strefy (miękka krawędź smoothstep).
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
