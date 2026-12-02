import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/simulation/game_event.dart';
import '../../core/simulation/run_observer.dart';

/// Order timer and doneness bar with its golden window (§2.6 item 2).
/// The streak is shown by the counter in the game field (D-028).
@immutable
final class HudUiState {
  const HudUiState({
    required this.secondsLeft,
    required this.doneness,
    required this.targetMin,
    required this.targetMax,
  });

  /// Never negative.
  final double secondsLeft;
  final double doneness;
  final double targetMin;
  final double targetMax;

  @override
  bool operator ==(Object other) =>
      other is HudUiState &&
      other.secondsLeft == secondsLeft &&
      other.doneness == doneness &&
      other.targetMin == targetMin &&
      other.targetMax == targetMax;

  @override
  int get hashCode => Object.hash(secondsLeft, doneness, targetMin, targetMax);

  @override
  String toString() =>
      'HudUiState(${secondsLeft}s, $doneness in [$targetMin, $targetMax])';
}

/// Mirrors the run after every tick; listeners hear only real changes.
final class HudPresenter implements RunObserver {
  /// [initial] fills the HUD before the first tick (menu).
  HudPresenter(RunReadout initial) : _state = ValueNotifier(_map(initial));

  final ValueNotifier<HudUiState> _state;

  ValueListenable<HudUiState> get state => _state;

  @override
  void onRunTick(RunReadout run, List<GameEvent> events) => refresh(run);

  /// Shows [run] right away, e.g. a restarted run before its first tick.
  void refresh(RunReadout run) => _state.value = _map(run);

  static HudUiState _map(RunReadout run) => HudUiState(
    secondsLeft: math.max(0, run.remainingSec),
    doneness: run.doneness,
    targetMin: run.params.targetMin,
    targetMax: run.params.targetMax,
  );

  void dispose() => _state.dispose();
}
