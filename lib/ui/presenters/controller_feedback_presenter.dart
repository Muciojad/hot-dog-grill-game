import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/feedback/feedback_policy.dart';
import '../../core/feedback/haptics.dart';
import '../../core/input/controller_feedback_sink.dart';
import '../../core/input/controller_input_source.dart';
import '../../core/input/input_source_selector.dart';
import '../../core/simulation/frame_dt.dart';
import '../../core/simulation/game_event.dart';
import '../../core/simulation/run_observer.dart';
import '../../core/state/app_state.dart';

/// Keeps the controller LED in step with the game (§3) and vibrates the
/// phone on run events (D-006).
///
/// The LED state is sent only when it or the active input changes, so a
/// controller connected mid-menu still gets the current state. The phone
/// does not vibrate while the BLE controller is played (user decision).
final class ControllerFeedbackPresenter implements RunObserver, LoopDriven {
  ControllerFeedbackPresenter({
    required this._flow,
    required this._run,
    required this._policy,
    required this._sink,
    required this._haptics,
  });

  final ValueListenable<AppState> _flow;
  final FeedbackPolicy _policy;
  final ControllerFeedbackSink _sink;
  final HapticsPort _haptics;
  RunReadout _run;
  ControllerFeedbackState? _sentState;
  InputKind? _sentTo;
  bool _sending = false;
  ControllerFeedbackState? _queued;

  @override
  void onRunTick(RunReadout run, List<GameEvent> events) {
    _run = run;
    if (events.isNotEmpty && _sink.activeInput != InputKind.bleController) {
      HapticDirector.cuesFor(events).forEach(_haptics.play);
    }
    _publish();
  }

  /// Covers what has no run tick: screen changes and input switches.
  @override
  void advance(double dtSec) => _publish();

  void _publish() {
    final state = _policy.stateFor(_flow.value, _run);
    final target = _sink.activeInput;
    if (state == _sentState && target == _sentTo) return;
    _sentState = state;
    _sentTo = target;
    _dispatch(state);
  }

  /// One write at a time, so a slow write cannot land after a newer one;
  /// states published meanwhile collapse into the latest.
  void _dispatch(ControllerFeedbackState state) {
    if (_sending) {
      _queued = state;
      return;
    }
    _sending = true;
    unawaited(_send(state));
  }

  Future<void> _send(ControllerFeedbackState state) async {
    try {
      await _sink.sendFeedback(state);
    } on Object catch (e) {
      // Sent again on the next tick unless a newer state went out meanwhile.
      if (_sentState == state) _sentState = null;
      debugPrint('Controller feedback failed: $e');
    } finally {
      _sending = false;
      final next = _queued;
      _queued = null;
      if (next != null) _dispatch(next);
    }
  }
}
