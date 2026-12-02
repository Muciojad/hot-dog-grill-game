import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/persistence/best_score_book.dart';
import '../../core/simulation/frame_dt.dart';
import '../../core/simulation/game_event.dart';
import '../../core/simulation/run_observer.dart';
import '../../core/state/app_state.dart';

/// Owns the screen flow (§2.6): menu → playing → summary → playing.
///
/// Side effects run only on an accepted transition: [onPlay] once when
/// leaving the menu (locks the input choice), [onRetry] on every retry
/// (restarts the run in place). Retry is ignored for `retryLockSec` of loop
/// time after a failure, so Push spam cannot skip the summary. Each failed
/// run is counted against the best score once, before the summary shows.
final class AppFlowPresenter implements RunHost, RunObserver, LoopDriven {
  AppFlowPresenter({
    required this._onPlay,
    required this._onRetry,
    required this._retryLockSec,
    required this._bestScores,
  }) : _lastRecord = RecordResult(
         best: _bestScores.best,
         isNewRecord: false,
       );

  final VoidCallback _onPlay;
  final VoidCallback _onRetry;
  final double _retryLockSec;
  final BestScoreBook _bestScores;
  final ValueNotifier<AppState> _state = ValueNotifier(const StartMenu());
  double _retryLockLeftSec = 0;
  RecordResult _lastRecord;

  ValueListenable<AppState> get state => _state;

  /// Verdict for the latest failed run; already set when [state] turns into
  /// a [RunSummary].
  RecordResult get lastRecord => _lastRecord;

  @override
  bool get isRunning => _state.value is Playing;

  /// PLAY tapped in the start menu.
  void play() => _apply(const PlayRequested(), _onPlay);

  /// TAP TO RETRY on the summary screen.
  void retry() {
    if (_retryLockLeftSec > 0) return;
    _apply(const RetryRequested(), _onRetry);
  }

  @override
  void advance(double dtSec) {
    if (!dtSec.isFinite || dtSec <= 0) return;
    _retryLockLeftSec = math.max(0, _retryLockLeftSec - dtSec);
  }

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
        _apply(
          RunEnded(streak: run.streak, reason: event.reason),
          () {
            _lastRecord = _bestScores.record(run.streak);
            _retryLockLeftSec = _retryLockSec;
          },
        );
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
