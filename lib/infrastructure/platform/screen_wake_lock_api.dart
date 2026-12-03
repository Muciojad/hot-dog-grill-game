/// Gives the held screen wake lock back to the platform.
typedef ReleaseWakeLock = Future<void> Function();

/// Seam over the platform's screen wake lock (Screen Wake Lock API on Web).
abstract interface class ScreenWakeLockApi {
  bool get isSupported;

  /// Asks for the lock; throws when the platform refuses (hidden page,
  /// battery saver, missing permission).
  Future<ReleaseWakeLock> request();

  /// Fires each time the page becomes visible again. The platform drops the
  /// lock while the page is hidden.
  Stream<void> get becameVisible;
}
