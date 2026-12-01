import '../../config/game_config.dart';
import '../simulation/frame_dt.dart';

enum InputKind { bleController, phoneGyro, virtual }

/// Platform facts probed once at startup by the infrastructure layer.
final class InputCapabilities {
  const InputCapabilities({
    required this.hasGyro,
    required this.isMobile,
    required this.bleAvailable,
  });

  final bool hasGyro;
  final bool isMobile;
  final bool bleAvailable;
}

/// Picks the active input source (D-005, D-021).
///
/// The player chooses only in the start menu; [lock] ends that phase. After
/// it, the source can still change, but only by a forced, one-way fallback
/// (BLE disconnected, gyroscope silent) — never toward BLE. Time comes from
/// [advance] called by the game loop (D-019).
final class InputSourceSelector implements LoopDriven {
  InputSourceSelector(InputCapabilities capabilities, InputConfig config)
    : _bleAvailable = capabilities.bleAvailable,
      _timeoutMs = config.gyroSampleTimeoutMs,
      _fallback = capabilities.isMobile && capabilities.hasGyro
          ? InputKind.phoneGyro
          : InputKind.virtual;

  static const double _msPerSec = 1000;

  final bool _bleAvailable;
  final int _timeoutMs;

  /// Source used without BLE; degrades from gyro to virtual, never back.
  InputKind _fallback;
  bool _bleConnected = false;
  bool _locked = false;
  double _gyroSilenceMs = 0;

  InputKind get active => _bleConnected ? InputKind.bleController : _fallback;

  /// Whether the "connect controller" option should be shown.
  bool get canOfferBle => _bleAvailable && !_locked;

  /// Leaving the start menu — no more voluntary source changes.
  void lock() => _locked = true;

  void onBleConnected() {
    if (_locked || !_bleAvailable) return;
    _bleConnected = true;
  }

  /// The gyroscope gets a fresh timeout window, so returning from BLE does not
  /// fall back instantly because of samples missed while BLE was active.
  void onBleDisconnected() {
    if (!_bleConnected) return;
    _bleConnected = false;
    _gyroSilenceMs = 0;
  }

  /// Call for every frame emitted by the phone sensor source — frames come
  /// from the accelerometer, so this tracks the sensor that drives tilt/Push.
  void onPhoneSensorFrame() => _gyroSilenceMs = 0;

  @override
  void advance(double dtSec) {
    if (!dtSec.isFinite || dtSec <= 0 || active != InputKind.phoneGyro) return;
    _gyroSilenceMs += dtSec * _msPerSec;
    if (_gyroSilenceMs > _timeoutMs) _fallback = InputKind.virtual;
  }
}
