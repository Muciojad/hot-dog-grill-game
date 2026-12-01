/// Raw IMU sample from a source (BLE parser, phone gyroscope):
/// accelerations in `g`, `gx` in rad/s, device time in ms.
final class ImuSample {
  const ImuSample({
    required this.timestampMs,
    required this.seqNum,
    required this.ax,
    required this.ay,
    required this.az,
    required this.gx,
  });

  final int timestampMs;
  final int seqNum;
  final double ax;
  final double ay;
  final double az;
  final double gx;

  /// `false` when any axis is NaN/∞ — such a sample is not processed.
  bool get isFinite => ax.isFinite && ay.isFinite && az.isFinite && gx.isFinite;
}
