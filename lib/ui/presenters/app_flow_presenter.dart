import 'package:flutter/foundation.dart';

import '../../core/simulation/game_event.dart';
import '../../core/simulation/run_observer.dart';
import '../../core/state/app_state.dart';

/// Owns the screen flow (§2.6): menu → playing → summary → playing.
///
/// Side effects run only on an accepted transition: [onPlay] once when
/// leaving the menu (locks the input choice), [onRetry] on every retry
/// (restarts the run in place).
final class AppFlowPresenter implements RunHost, RunObserver {
  AppFlowPresenter({required this._onPlay, required this._onRetry});

  final VoidCallback _onPlay;
  final VoidCallback _onRetry;
  final ValueNotifier<AppState> _state = ValueNotifier(const StartMenu());

  ValueListenable<AppState> get state => _state;

  @override
  bool get isRunning => _state.value is Playing;

  /// PLAY tapped in the start menu.
  void play() => _apply(const PlayRequested(), _onPlay);

  /// TAP TO RETRY on the summary screen.
  void retry() => _apply(const RetryRequested(), _onRetry);

  @override
  void onIdlePush() => switch (_state.value) {
    StartMenu() => play(),
    RunSummary() => retry(),
    Playing() => null,
  };

  @override
  void onRunTick(RunReadout run, List<GameEvent> events) {
    for (final event in events) {
      if (event is RunFailed) {
        _apply(RunEnded(streak: run.streak, reason: event.reason));
        return;
      }
    }
  }

  void _apply(AppEvent event, [VoidCallback? effect]) {
    final current = _state.value;
    final next = current.on(event);
    if (identical(next, current)) return;
    effect?.call();
    _state.value = next;
  }

  void dispose() => _state.dispose();
}
