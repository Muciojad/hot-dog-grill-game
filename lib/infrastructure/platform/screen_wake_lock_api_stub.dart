import 'screen_wake_lock_api.dart';

/// Non-Web platforms have no Screen Wake Lock API yet (native Android would
/// need a plugin).
ScreenWakeLockApi createScreenWakeLockApi() => const _NoScreenWakeLock();

final class _NoScreenWakeLock implements ScreenWakeLockApi {
  const _NoScreenWakeLock();

  @override
  bool get isSupported => false;

  @override
  Future<ReleaseWakeLock> request() =>
      Future.error(UnsupportedError('Screen wake lock'));

  @override
  Stream<void> get becameVisible => const Stream.empty();
}
