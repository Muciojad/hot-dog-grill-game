import 'dart:async';

import 'controller_input_source.dart';
import 'input_latch.dart';
import 'input_source_selector.dart';

/// Feeds the [InputLatch] only with frames of the currently active source.
///
/// All sources stay subscribed; the active one is checked per frame, so a
/// selector fallback takes effect without resubscribing. Phone sensor frames
/// always reset the selector's watchdog — it measures sensor silence, not
/// whether the gyro is in use.
final class ActiveInputRouter {
  ActiveInputRouter({
    required this._selector,
    required this._latch,
    required Map<InputKind, ControllerInputSource> sources,
  }) {
    _subscriptions = [
      for (final MapEntry(key: kind, value: source) in sources.entries)
        source.frames.listen((frame) => _onFrame(kind, frame)),
    ];
  }

  final InputSourceSelector _selector;
  final InputLatch _latch;
  late final List<StreamSubscription<ControllerFrame>> _subscriptions;
  bool _disposed = false;

  void _onFrame(InputKind kind, ControllerFrame frame) {
    if (kind == InputKind.phoneGyro) _selector.onPhoneSensorFrame();
    if (kind == _selector.active) _latch.onFrame(frame);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await Future.wait([for (final s in _subscriptions) s.cancel()]);
  }
}
