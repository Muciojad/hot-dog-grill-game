import 'dart:async';

import 'controller_input_source.dart';
import 'input_latch.dart';
import 'input_source_selector.dart';

/// Feeds the [InputLatch] only with frames of the currently active source.
///
/// All sources stay subscribed; the active one is checked per frame, so a
/// selector fallback takes effect without resubscribing. Phone sensor frames
/// always reset the selector's watchdog — it measures sensor silence, not
/// whether the gyro is in use. The game reads input through [take], which
/// drops state latched from a source that is no longer active.
final class ActiveInputRouter {
  ActiveInputRouter({
    required this._selector,
    required this._latch,
    required Map<InputKind, ControllerInputSource> sources,
  }) : _latchedKind = _selector.active {
    _subscriptions = [
      for (final MapEntry(key: kind, value: source) in sources.entries)
        source.frames.listen(
          (frame) => _onFrame(kind, frame),
          // A failing source just goes silent; the selector's fallbacks
          // (watchdog, BLE disconnect) decide what happens next.
          onError: (Object _) {},
        ),
    ];
  }

  final InputSourceSelector _selector;
  final InputLatch _latch;
  late final List<StreamSubscription<ControllerFrame>> _subscriptions;

  /// Source whose frames the latch currently holds.
  InputKind _latchedKind;
  bool _disposed = false;

  /// Input for this tick; consumes the latched Push.
  InputSnapshot take() {
    _dropStaleState(_selector.active);
    return _latch.take();
  }

  void _onFrame(InputKind kind, ControllerFrame frame) {
    if (kind == InputKind.phoneGyro) _selector.onPhoneSensorFrame();
    if (kind != _selector.active) return;
    _dropStaleState(kind);
    _latch.onFrame(frame);
  }

  void _dropStaleState(InputKind active) {
    if (active == _latchedKind) return;
    _latch.clear();
    _latchedKind = active;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await Future.wait([for (final s in _subscriptions) s.cancel()]);
  }
}
