import 'dart:math' as math;

import '../../config/game_config.dart';
import '../difficulty/difficulty_curve.dart';
import '../state/round_state.dart';
import 'game_event.dart';
import 'heat_field.dart';
import 'round_rules.dart';
import 'sausage_cook_model.dart';

export 'game_event.dart';

/// Orkiestrator runu (§2.3–§2.5, D-006): co klatkę składa krzywą trudności,
/// pole ciepła, wysmażanie i reguły rundy, a efekty zwraca jako [GameEvent].
///
/// Pozycję parówki podaje fizyka (Forge2D) z zewnątrz. Zdarzenia płyną
/// wyłącznie przez [tick] — także `SausageSpawned` po konstrukcji i [restart].
/// Jeden [tick] zmienia stan rundy co najwyżej raz; nadwyżka `dt` za granicą
/// spawnu/animacji pakowania przepada (pętla gry i tak clampuje `dt`).
final class RunSession {
  RunSession({
    required this._curve,
    required this._heat,
    required this._cook,
    required this._timing,
    required this._sausageHalfWidth,
  }) {
    restart();
  }

  /// Składa zależności z pełnego configu; [random] steruje szumem i flare.
  factory RunSession.fromGameConfig(GameConfig config, math.Random random) =>
      RunSession(
        curve: DifficultyCurve.fromGameConfig(config),
        heat: HeatField(config: config.heat, random: random),
        cook: SausageCookModel(baseCookRate: config.heat.baseCookRate),
        timing: config.round,
        sausageHalfWidth: config.physics.sausageHalfWidthNorm,
      );

  final DifficultyCurve _curve;
  final HeatField _heat;
  final SausageCookModel _cook;
  final RoundConfig _timing;
  final double _sausageHalfWidth;
  final List<GameEvent> _pending = [];

  RoundState _state = const Spawning();
  int _round = 0;
  int _streak = 0;
  double _phaseElapsedSec = 0;
  CookGrade _grade = CookGrade.raw;
  late RoundParams _params;
  late RoundRules _rules;

  RoundState get roundState => _state;
  int get round => _round;
  int get streak => _streak;
  double get doneness => _cook.doneness;
  RoundParams get params => _params;
  double get remainingSec => _rules.remainingSec;
  List<double> get heatCells => _heat.cells;
  FlarePhase get flarePhase => _heat.flarePhase;

  /// Nowy run od parówki #1 (również po porażce — retry).
  void restart() {
    _pending.clear();
    _round = 0;
    _streak = 0;
    _beginNextRound();
  }

  /// [dt] `>= 0`, [sausageX] środek parówki w `x ∈ [-1, 1]`, [push] = gest
  /// `Push` w tej klatce. Kolejność w `Grilling`: push → cook → tick (D-015).
  List<GameEvent> tick(
    double dt, {
    required double sausageX,
    bool push = false,
  }) {
    if (!(dt >= 0) || dt.isInfinite) {
      throw ArgumentError.value(dt, 'dt', 'must be finite and >= 0');
    }
    if (!sausageX.isFinite) {
      throw ArgumentError.value(sausageX, 'sausageX', 'must be finite');
    }
    final events = <GameEvent>[];
    _drainPendingInto(events);
    if (_state is Failed) return events;

    final flareBefore = _heat.flarePhase;
    _heat.tick(dt);
    _emitFlareStart(flareBefore, _heat.flarePhase, events);

    switch (_state) {
      case Spawning():
        _tickSpawning(dt);
      case Grilling():
        _tickGrilling(dt, sausageX, push, events);
      case Packing():
        _tickPacking(dt, events);
      case Failed():
        break;
    }
    return events;
  }

  void _tickSpawning(double dt) {
    _phaseElapsedSec += dt;
    if (_phaseElapsedSec < _timing.spawnDurationSec) return;
    _phaseElapsedSec = 0;
    _state = _state.on(const SpawnCompleted());
  }

  void _tickGrilling(
    double dt,
    double sausageX,
    bool push,
    List<GameEvent> events,
  ) {
    if (push) _rules.push(_cook.doneness);
    if (_rules.outcome is RoundOngoing) {
      _cook.cook(_heat.sampleSausage(sausageX, _sausageHalfWidth), dt);
      _rules.tick(dt, _cook.doneness);
      _emitGradeChange(events);
    }
    switch (_rules.outcome) {
      case RoundOngoing():
        break;
      case RoundPacked():
        _streak++;
        _phaseElapsedSec = 0;
        _state = _state.on(const PackAccepted());
        events.add(Packed(_streak));
      case RoundFailed(:final reason):
        _state = _state.on(RoundLost(reason));
        events.add(RunFailed(reason));
    }
  }

  void _tickPacking(double dt, List<GameEvent> events) {
    _phaseElapsedSec += dt;
    if (_phaseElapsedSec < _timing.packAnimationSec) return;
    _beginNextRound();
    _drainPendingInto(events);
  }

  void _drainPendingInto(List<GameEvent> events) {
    events.addAll(_pending);
    _pending.clear();
  }

  /// `LeftGoldenWindow` tylko po wcześniejszym wejściu — skok raw → burnt
  /// w jednej klatce nie emituje żadnego z pary.
  void _emitGradeChange(List<GameEvent> events) {
    final grade = SausageCookModel.gradeOf(
      _cook.doneness,
      _params.targetMin,
      _params.targetMax,
    );
    if (_grade == CookGrade.raw && grade == CookGrade.ideal) {
      events.add(const EnteredGoldenWindow());
    } else if (_grade == CookGrade.ideal && grade == CookGrade.burnt) {
      events.add(const LeftGoldenWindow());
    }
    _grade = grade;
  }

  void _beginNextRound() {
    _round++;
    _params = _curve.paramsFor(_round);
    _rules = RoundRules(_params);
    _cook.reset();
    _heat.startRound(noiseSpeed: _params.noiseSpeed, flare: _params.flare);
    _state = const Spawning();
    _phaseElapsedSec = 0;
    _grade = CookGrade.raw;
    _pending.add(SausageSpawned(_round));
  }

  /// Nowa faza = zmiana typu albo cofnięty licznik. Porównuje tylko stan
  /// przed i po `tick`, więc najwyżej jedno zdarzenie na klatkę (dla fazy
  /// końcowej); fazy przeskoczone dużym `dt` są pomijane — pętla gry
  /// clampuje `dt` znacznie poniżej `telegraphSec`.
  static void _emitFlareStart(
    FlarePhase before,
    FlarePhase after,
    List<GameEvent> events,
  ) {
    final started =
        after.runtimeType != before.runtimeType ||
        after.elapsedSec < before.elapsedSec;
    if (!started) return;
    switch (after) {
      case FlareTelegraph(:final zoneCenter):
        events.add(FlareTelegraphStarted(zoneCenter));
      case FlareActive(:final zoneCenter):
        events.add(FlareActiveStarted(zoneCenter));
      case FlareIdle():
        break;
    }
  }
}
