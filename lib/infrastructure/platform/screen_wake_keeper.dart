import 'dart:async';

import 'screen_wake_lock_api.dart';
import 'screen_wake_lock_api_stub.dart'
    if (dart.library.js_interop) 'screen_wake_lock_api_web.dart';

/// Keeps the screen on from app start until the app goes away (R-038); a
/// refused first request is retried on each user gesture.
///
/// The platform drops the lock whenever the page is hidden, so it is asked
/// for again each time the page becomes visible. A refused request is only
/// reported: the game runs on, the screen may just dim. A lock the system
/// drops while the page stays visible (e.g. low battery) is not noticed
/// until the next visibility change.
final class ScreenWakeKeeper {
  ScreenWakeKeeper(this._api, {required this._onError}) {
    _visibleSub = _api.becameVisible.listen((_) => _onVisible());
  }

  factory ScreenWakeKeeper.forPlatform({
    required void Function(Object error) onError,
  }) => ScreenWakeKeeper(createScreenWakeLockApi(), onError: onError);

  final ScreenWakeLockApi _api;
  final void Function(Object error) _onError;
  late final StreamSubscription<void> _visibleSub;
  ReleaseWakeLock? _held;
  bool _wanted = false;
  bool _requesting = false;
  bool _askAgain = false;
  bool _disposed = false;

  bool get isHeld => _held != null;

  /// Asks for the lock unless it is held or being asked for already.
  void keepOn() {
    _wanted = true;
    unawaited(_acquire());
  }

  void _onVisible() {
    // Hiding the page normally released the old lock already; releasing it
    // again is harmless and never leaves a second lock behind.
    final old = _held;
    _held = null;
    if (old != null) unawaited(_releaseQuietly(old));
    if (_requesting) {
      _askAgain = true;
    } else {
      unawaited(_acquire());
    }
  }

  Future<void> _acquire() async {
    if (!_wanted || _disposed || _requesting || isHeld) return;
    if (!_api.isSupported) return;
    _requesting = true;
    try {
      final release = await _api.request();
      if (_disposed) {
        await _releaseQuietly(release);
      } else {
        _held = release;
      }
    } on Object catch (e) {
      _onError(e);
    } finally {
      _requesting = false;
    }
    // The page was hidden and shown during the request: its answer may be
    // stale, so ask once more.
    if (_askAgain) {
      _askAgain = false;
      final stale = _held;
      _held = null;
      if (stale != null) await _releaseQuietly(stale);
      await _acquire();
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _visibleSub.cancel();
    final held = _held;
    _held = null;
    if (held != null) await _releaseQuietly(held);
  }

  Future<void> _releaseQuietly(ReleaseWakeLock release) async {
    try {
      await release();
    } on Object catch (e) {
      _onError(e);
    }
  }
}
