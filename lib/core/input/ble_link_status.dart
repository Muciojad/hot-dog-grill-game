enum BleFailure { permissionDenied, notFound, connectionFailed }

/// Connection state of the M5Stack controller, shown by the menu.
sealed class BleLinkStatus {
  const BleLinkStatus();
}

final class BleIdle extends BleLinkStatus {
  const BleIdle();
}

final class BleConnecting extends BleLinkStatus {
  const BleConnecting();
}

final class BleConnected extends BleLinkStatus {
  const BleConnected();
}

/// The link dropped after a successful connection — no automatic retry (D-021).
final class BleDisconnected extends BleLinkStatus {
  const BleDisconnected();
}

final class BleFailed extends BleLinkStatus {
  const BleFailed(this.reason);

  final BleFailure reason;

  @override
  bool operator ==(Object other) =>
      other is BleFailed && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'BleFailed($reason)';
}
