import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart';

import '../../config/game_config.dart';
import '../../core/input/controller_input_source.dart';
import '../../core/input/gesture_detector.dart';
import '../../core/input/imu_sample.dart';

/// Phone motion sensors as a controller (§3 item 2), portrait-up only.
///
/// Each accelerometer event becomes one [ImuSample] carrying the latest
/// gyroscope reading. Axes are remapped so that lowering the right edge of
/// the phone gives positive tilt, like the M5Stack: Android/W3C report the
/// reaction to gravity, so that pose yields negative `x`.
final class PhoneGyroInput implements ControllerInputSource {
  PhoneGyroInput(
    InputConfig config, {
    required Stream<AccelerometerEvent> accelerometer,
    required Stream<GyroscopeEvent> gyroscope,
  }) : _detector = ImuGestureDetector(config) {
    // Sensor errors (e.g. desktop browser without DeviceMotion) are ignored:
    // the silence is handled by the InputSourceSelector watchdog.
    _gyroSub = gyroscope.listen(_onGyro, onError: (Object _) {});
    _accelSub = accelerometer.listen(_onAccel, onError: (Object _) {});
  }

  /// 50 Hz — the same cadence as the BLE Notify frames.
  factory PhoneGyroInput.fromDevice(InputConfig config) => PhoneGyroInput(
    config,
    accelerometer: accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ),
    gyroscope: gyroscopeEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ),
  );

  static const double standardGravity = 9.80665;

  /// `seqNum` wraps like the uint16 in BLE frames (§3).
  static const int _seqModulo = 1 << 16;

  final ImuGestureDetector _detector;
  final StreamController<ControllerFrame> _frames =
      StreamController<ControllerFrame>.broadcast();
  late final StreamSubscription<AccelerometerEvent> _accelSub;
  late final StreamSubscription<GyroscopeEvent> _gyroSub;

  /// Rotation rate around the phone's long axis — the axis of the tilt
  /// gesture in portrait, so it carries the hand-motion variance.
  double _tiltAxisRate = 0;
  int _seqNum = 0;
  bool _disposed = false;

  @override
  Stream<ControllerFrame> get frames => _frames.stream;

  /// A non-finite reading is skipped — stored, it would make every following
  /// sample non-finite and drop all frames until the next gyro event.
  void _onGyro(GyroscopeEvent e) {
    if (e.y.isFinite) _tiltAxisRate = e.y;
  }

  void _onAccel(AccelerometerEvent e) {
    if (_disposed) return;
    final frame = _detector.process(
      ImuSample(
        timestampMs: e.timestamp.millisecondsSinceEpoch,
        seqNum: _seqNum,
        ax: -e.x / standardGravity,
        ay: e.y / standardGravity,
        az: e.z / standardGravity,
        gx: _tiltAxisRate,
      ),
    );
    if (frame == null) return;
    _seqNum = (_seqNum + 1) % _seqModulo;
    _frames.add(frame);
  }

  /// No LED matrix; vibration feedback is not in scope.
  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async {}

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await Future.wait([_accelSub.cancel(), _gyroSub.cancel()]);
    await _frames.close();
  }
}
