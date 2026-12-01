/// Jedna ramka wejścia (§3): surowe IMU + wynik detekcji gestów.
///
/// Przyspieszenia `ax, ay, az` w `g`, `gx` w rad/s. Źródła bez IMU
/// (klawiatura/dotyk) wypełniają je zerami.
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

  /// Przechył lewo–prawo w `[-1, 1]`.
  final double tiltX;

  /// `true` tylko w ramce, w której wykryto początek impulsu Push.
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

/// Stan gry pokazywany na kontrolerze (matryca LED M5Stacka, §3).
enum ControllerFeedbackState { idle, cooking, sweetSpot, dangerOrBurnt }

/// Wspólny kontrakt wszystkich źródeł wejścia (BLE, żyroskop, wirtualne).
abstract interface class ControllerInputSource {
  /// Ramki w kolejności napływu; strumień broadcast.
  Stream<ControllerFrame> get frames;

  /// Opcjonalny feedback — źródła bez wyświetlacza ignorują wywołanie.
  Future<void> sendHapticOrLedState(ControllerFeedbackState state);

  /// Zwalnia zasoby (subskrypcje sensorów, połączenie BLE).
  Future<void> dispose();
}

/// Wejście odczytywane przez pętlę gry raz na tick.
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
