/// Surowa próbka IMU od źródła (parser BLE, żyroskop telefonu):
/// przyspieszenia w `g`, `gx` w rad/s, czas urządzenia w ms.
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

  /// `false`, gdy którakolwiek oś to NaN/∞ — takiej próbki nie przetwarzamy.
  bool get isFinite => ax.isFinite && ay.isFinite && az.isFinite && gx.isFinite;
}
