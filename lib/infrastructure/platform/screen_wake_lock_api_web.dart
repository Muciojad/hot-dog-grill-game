import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'screen_wake_lock_api.dart';

ScreenWakeLockApi createScreenWakeLockApi() => _WebScreenWakeLock();

/// `navigator.wakeLock` (Chrome/Edge, Safari 16.4+, Firefox 126+); needs a
/// secure context (HTTPS or localhost).
final class _WebScreenWakeLock implements ScreenWakeLockApi {
  late final StreamController<void> _visible = StreamController.broadcast(
    onListen: _listenVisibility,
    onCancel: _stopVisibility,
  );
  JSFunction? _handler;

  static JSObject? get _document =>
      globalContext.getProperty<JSObject?>('document'.toJS);

  static JSObject? get _wakeLock => globalContext
      .getProperty<JSObject?>('navigator'.toJS)
      ?.getProperty<JSObject?>('wakeLock'.toJS);

  @override
  bool get isSupported => _wakeLock != null;

  @override
  Future<ReleaseWakeLock> request() async {
    final wakeLock = _wakeLock;
    if (wakeLock == null) throw UnsupportedError('navigator.wakeLock');
    final sentinel = await wakeLock
        .callMethod<JSPromise<JSObject>>('request'.toJS, 'screen'.toJS)
        .toDart;
    return () async {
      await sentinel.callMethod<JSPromise<JSAny?>>('release'.toJS).toDart;
    };
  }

  @override
  Stream<void> get becameVisible => _visible.stream;

  void _listenVisibility() {
    final handler = ((JSAny? _) {
      final state = _document?.getProperty<JSString?>('visibilityState'.toJS);
      if (state?.toDart == 'visible') _visible.add(null);
    }).toJS;
    _handler = handler;
    _document?.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'visibilitychange'.toJS,
      handler,
    );
  }

  void _stopVisibility() {
    final handler = _handler;
    if (handler == null) return;
    _document?.callMethod<JSAny?>(
      'removeEventListener'.toJS,
      'visibilitychange'.toJS,
      handler,
    );
    _handler = null;
  }
}
