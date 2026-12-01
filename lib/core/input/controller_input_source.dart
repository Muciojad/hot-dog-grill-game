/// A single input frame (§3): raw IMU + gesture detection result.
///
/// Accelerations `ax, ay, az` in `g`, `gx` in rad/s. Sources without an IMU
/// (keyboard/touch) fill them with zeros.
final class ControllerFrame {
  const ControllerFrame({
    required this.timestampMs,
    required this.seqNum,
    required this.ax,
    required this.ay,
    required this.az,
    required this.gx,
    required this.tiltX,
    required this.isPushTriggered,
  });

  final int timestampMs;
  final int seqNum;
  final double ax;
  final double ay;
  final double az;
  final double gx;

  /// Left–right tilt in `[-1, 1]`.
  final double tiltX;

  /// `true` only in the frame where the start of a Push impulse was detected.
  final bool isPushTriggered;

  @override
  bool operator ==(Object other) =>
      other is ControllerFrame &&
      other.timestampMs == timestampMs &&
      other.seqNum == seqNum &&
      other.ax == ax &&
      other.ay == ay &&
      other.az == az &&
      other.gx == gx &&
      other.tiltX == tiltX &&
      other.isPushTriggered == isPushTriggered;

  @override
  int get hashCode =>
      Object.hash(timestampMs, seqNum, ax, ay, az, gx, tiltX, isPushTriggered);

  @override
  String toString() =>
      'ControllerFrame(#$seqNum @${timestampMs}ms, tilt: $tiltX, '
      'push: $isPushTriggered)';
}

/// Game state shown on the controller (M5Stack LED matrix, §3).
enum ControllerFeedbackState { idle, cooking, sweetSpot, dangerOrBurnt }

/// Common contract for all input sources (BLE, gyroscope, virtual).
abstract interface class ControllerInputSource {
  /// Frames in arrival order; a broadcast stream.
  Stream<ControllerFrame> get frames;

  /// Optional feedback — sources without a display ignore the call.
  Future<void> sendHapticOrLedState(ControllerFeedbackState state);

  /// Releases resources (sensor subscriptions, BLE connection).
  Future<void> dispose();
}

/// What the game loop reads input through, once per tick.
abstract interface class InputSnapshotReader {
  /// Input for this tick; consumes the latched Push.
  InputSnapshot take();
}

/// Input read by the game loop once per tick.
final class InputSnapshot {
  const InputSnapshot({required this.tilt, required this.push});

  static const neutral = InputSnapshot(tilt: 0, push: false);

  final double tilt;
  final bool push;

  @override
  bool operator ==(Object other) =>
      other is InputSnapshot && other.tilt == tilt && other.push == push;

  @override
  int get hashCode => Object.hash(tilt, push);

  @override
  String toString() => 'InputSnapshot(tilt: $tilt, push: $push)';
}
