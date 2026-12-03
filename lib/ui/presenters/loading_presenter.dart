import 'package:flutter/foundation.dart';

/// What the loading screen waits for; [weight] is the step's share of the
/// bar, a rough guess of how long it takes.
enum LoadStep {
  config(2),
  audio(2),
  input(1),
  uiImages(1),
  game(3),
  gameWarmUp(2),
  uiWarmUp(1);

  const LoadStep(this.weight);

  final int weight;

  static final int totalWeight = values.fold(0, (sum, s) => sum + s.weight);
}

sealed class LoadingUiState {
  const LoadingUiState();
}

/// [fraction] of the work done, `0`–`1`; `1` means the game is ready.
final class LoadingProgress extends LoadingUiState {
  const LoadingProgress(this.fraction);

  final double fraction;

  bool get done => fraction >= 1;

  @override
  bool operator ==(Object other) =>
      other is LoadingProgress && other.fraction == fraction;

  @override
  int get hashCode => fraction.hashCode;
}

/// Loading stopped; [detail] is shown for the player to read out.
final class LoadingFailed extends LoadingUiState {
  const LoadingFailed(this.detail);

  final String detail;

  @override
  bool operator ==(Object other) =>
      other is LoadingFailed && other.detail == detail;

  @override
  int get hashCode => detail.hashCode;
}

/// Sums the finished [LoadStep]s into the loading bar; steps may finish in
/// any order, each counts once.
final class LoadingPresenter {
  final ValueNotifier<LoadingUiState> _state = ValueNotifier(
    const LoadingProgress(0),
  );
  final Set<LoadStep> _done = {};

  ValueListenable<LoadingUiState> get state => _state;

  void stepDone(LoadStep step) {
    if (_state.value is LoadingFailed || !_done.add(step)) return;
    final weight = _done.fold(0, (sum, s) => sum + s.weight);
    _state.value = LoadingProgress(weight / LoadStep.totalWeight);
  }

  void failed(Object error) => _state.value = LoadingFailed('$error');

  void dispose() => _state.dispose();
}
