import 'dart:math' as math;

import '../../config/game_config.dart';
import '../difficulty/difficulty_curve.dart';
import '../state/round_state.dart';
import 'game_event.dart';
import 'heat_field.dart';
import 'round_rules.dart';
import 'run_observer.dart';
import 'sausage_cook_model.dart';

export 'game_event.dart';
export 'run_observer.dart';

/// Run orchestrator (§2.3–§2.5, D-006): each frame combines the difficulty
/// curve, heat field, cooking and round rules, and returns effects as [GameEvent]s.
///
/// The sausage position comes from physics (Forge2D) outside. Events flow
/// only through [tick] — including `SausageSpawned` after construction and [restart].
/// One [tick] changes the round state at most once; `dt` overflow past the
/// spawn/pack animation boundary is discarded (the game loop clamps `dt` anyway).
final class RunSession implements RunReadout {
  RunSession({
    required this._curve,
    required this._heat,
    required this._cook,
    required this._timing,
    required this._sausageHalfWidth,
  }) {
    restart();
  }

  /// Builds dependencies from the full config; [random] drives noise, flares
  /// and golden windows (one stream, so a seed replays the whole run).
  factory RunSession.fromGameConfig(GameConfig config, math.Random random) =>
      RunSession(
        curve: DifficultyCurve.fromGameConfig(config, random),
        heat: HeatField(
          config: config.heat,
          random: random,
          grease: GreaseField(
            config: config.grease,
            cellCount: config.heat.cellCount,
            sausageHalfWidth: config.physics.sausageHalfWidthX,
          ),
        ),
        cook: SausageCookModel(baseCookRate: config.heat.baseCookRate),
        timing: config.round,
        sausageHalfWidth: config.physics.sausageHalfWidthX,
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
  double _sausageHeat = 0;
  late RoundParams _params;
  late RoundRules _rules;

  @override
  RoundState get roundState => _state;
  @override
  int get round => _round;
  @override
  int get streak => _streak;
  @override
  double get doneness => _cook.doneness;
  @override
  RoundParams get params => _params;
  @override
  double get remainingSec => _rules.remainingSec;
  List<double> get heatCells => _heat.cells;

  /// Grease fire `[0, 1]` per heat cell (same order as [heatCells]).
  List<double> get greaseFire => _heat.greaseFire;
  FlarePhase get flarePhase => _heat.flarePhase;

  /// Heat the sausage cooked with in the last [tick]; `0` when it did not
  /// cook (not `Grilling`, or the round ended before cooking).
  @override
  double get sausageHeat => _sausageHeat;

  /// New run from sausage #1 (also after a failure — retry).
  void restart() {
    _pending.clear();
    _round = 0;
    _streak = 0;
    _heat.clearGrease();
    _beginNextRound();
  }

  /// [dt] `>= 0`, [sausageX] sausage center in `x ∈ [-1, 1]`, [push] = `Push`
  /// gesture in this frame. Order in `Grilling`: push → cook → tick (D-015).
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
    _sausageHeat = 0;
    if (_state is Failed) {
      // Coals and puddles burn on behind the failure reveal; nothing drips
      // and the run emits nothing.
      _heat.tick(dt);
      return events;
    }

    final flareBefore = _heat.flarePhase;
    // Only a sausage lying on the grill drips (not landing, not flying off).
    _heat.tick(dt, dripX: _state is Grilling ? sausageX : null);
    _emitFlareStart(flareBefore, _heat.flarePhase, events);
    final ignitedAt = _heat.greaseIgnitedAt;
    if (ignitedAt != null) events.add(GreaseIgnited(ignitedAt));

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
      _sausageHeat = _heat.sampleSausage(sausageX, _sausageHalfWidth);
      _cook.cook(_sausageHeat, dt);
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

  /// `LeftGoldenWindow` only after a prior entry — a raw → burnt jump
  /// within one frame emits neither event of the pair.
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
    _heat.startRound(
      noiseSpeed: _params.noiseSpeed,
      flare: _params.flare,
      grease: _params.grease,
    );
    _state = const Spawning();
    _phaseElapsedSec = 0;
    _grade = CookGrade.raw;
    _pending.add(SausageSpawned(_round));
  }

  /// New phase = type change or a reset counter. Compares only the state
  /// before and after `tick`, so at most one event per frame (for the final
  /// phase); phases skipped by a large `dt` are dropped — the game loop
  /// clamps `dt` well below `telegraphSec`.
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
