import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/persistence/best_score_book.dart';
import '../../core/simulation/frame_dt.dart';
import '../../core/simulation/game_event.dart';
import '../../core/simulation/round_rules.dart';
import '../../core/simulation/run_observer.dart';
import '../../core/state/app_state.dart';

/// Owns the screen flow (§2.6): menu → playing → summary → playing.
///
/// Side effects run only on an accepted transition: [onPlay] once when
/// leaving the menu (locks the input choice), [onRetry] on every retry
/// (restarts the run in place). Retry is ignored for `retryLockSec` of loop
/// time after the summary shows, so Push spam cannot skip it. A failure
/// first plays out in [RunEnding] for `failRevealSec` of loop time (the run
/// keeps ticking, input is ignored by it). Each failed run is counted
/// against the best score once, before the summary shows.
final class AppFlowPresenter implements RunHost, RunObserver, LoopDriven {
  AppFlowPresenter({
    required this._onPlay,
    required this._onRetry,
    required this._retryLockSec,
    required this._failRevealSec,
    required this._bestScores,
  }) : _lastRecord = RecordResult(
         best: _bestScores.best,
         isNewRecord: false,
       );

  // Float leftovers like 1.0 − 0.99 − 0.01 must not cost an extra frame.
  static const double _roundingSlackSec = 1e-9;

  final VoidCallback _onPlay;
  final VoidCallback _onRetry;
  final double _retryLockSec;
  final double _failRevealSec;
  final BestScoreBook _bestScores;
  final ValueNotifier<AppState> _state = ValueNotifier(const StartMenu());
  final ValueNotifier<bool> _retryReady = ValueNotifier(true);
  double _retryLockLeftSec = 0;
  double _revealLeftSec = 0;
  RecordResult _lastRecord;

  ValueListenable<AppState> get state => _state;

  /// `false` while the summary ignores retry; already `false` when [state]
  /// turns into a [RunSummary] with a lock.
  ValueListenable<bool> get retryReady => _retryReady;

  /// Verdict for the latest failed run; already set when [state] turns into
  /// a [RunSummary].
  RecordResult get lastRecord => _lastRecord;

  /// The run also ticks during [RunEnding], so the failure keeps animating.
  @override
  bool get isRunning => switch (_state.value) {
    Playing() || RunEnding() => true,
    StartMenu() || RunSummary() => false,
  };

  /// PLAY tapped in the start menu.
  void play() => _apply(const PlayRequested(), _onPlay);

  /// Retry tapped on the summary screen.
  void retry() {
    if (_retryLockLeftSec > 0) return;
    _apply(const RetryRequested(), _onRetry);
  }

  @override
  void advance(double dtSec) {
    if (!dtSec.isFinite || dtSec <= 0) return;
    _retryLockLeftSec = math.max(0, _retryLockLeftSec - dtSec);
    if (_retryLockLeftSec == 0) _retryReady.value = true;
    if (_state.value case RunEnding(:final streak)) {
      _revealLeftSec -= dtSec;
      if (_revealLeftSec <= _roundingSlackSec) {
        _apply(const FailRevealFinished(), () => _onSummary(streak));
      }
    }
  }

  @override
  void onConfirmKey() => switch (_state.value) {
    StartMenu() => play(),
    RunSummary() => retry(),
    Playing() || RunEnding() => null,
  };

  @override
  void onRunTick(RunReadout run, List<GameEvent> events) {
    for (final event in events) {
      if (event is RunFailed) {
        _onRunFailed(run.streak, event.reason);
        return;
      }
    }
  }

  void _onRunFailed(int streak, FailReason reason) {
    if (_failRevealSec > 0) {
      _apply(
        FailRevealStarted(streak: streak, reason: reason),
        () => _revealLeftSec = _failRevealSec,
      );
    } else {
      _apply(
        RunEnded(streak: streak, reason: reason),
        () => _onSummary(streak),
      );
    }
  }

  void _onSummary(int streak) {
    _lastRecord = _bestScores.record(streak);
    _retryLockLeftSec = _retryLockSec;
    _retryReady.value = _retryLockSec <= 0;
  }

  void _apply(AppEvent event, [VoidCallback? effect]) {
    final current = _state.value;
    final next = current.on(event);
    if (identical(next, current)) return;
    effect?.call();
    _state.value = next;
  }

  void dispose() {
    _state.dispose();
    _retryReady.dispose();
  }
}
