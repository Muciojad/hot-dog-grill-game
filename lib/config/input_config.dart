part of 'game_config.dart';

/// Device axis of a three-axis IMU.
enum ImuAxis { x, y, z }

/// Gesture detection parameters for raw IMU data (§2.4, §3). Accelerations in `g`.
final class InputConfig {
  const InputConfig({
    required this.tiltFullScaleG,
    required this.tiltDeadZone,
    required this.tiltFilterTimeConstantMs,
    required this.pushThresholdG,
    required this.pushCooldownMs,
    required this.virtualTiltRampPerSec,
    required this.gyroSampleTimeoutMs,
    required this.bleTiltAxis,
    required this.bleTiltInverted,
  });

  factory InputConfig._read(JsonSection s) => InputConfig(
    tiltFullScaleG: s.doubleWhere('tiltFullScaleG', _positive, '> 0'),
    tiltDeadZone: s.doubleWhere(
      'tiltDeadZone',
      (v) => v >= 0 && v < 1,
      'in [0, 1)',
    ),
    tiltFilterTimeConstantMs: s.intWhere(
      'tiltFilterTimeConstantMs',
      _nonNegative,
      '>= 0',
    ),
    pushThresholdG: s.doubleWhere('pushThresholdG', _positive, '> 0'),
    pushCooldownMs: s.intWhere('pushCooldownMs', _nonNegative, '>= 0'),
    virtualTiltRampPerSec: s.doubleWhere(
      'virtualTiltRampPerSec',
      _positive,
      '> 0',
    ),
    gyroSampleTimeoutMs: s.intWhere('gyroSampleTimeoutMs', (v) => v > 0, '> 0'),
    bleTiltAxis: s.oneOf('bleTiltAxis', {
      for (final axis in ImuAxis.values) axis.name: axis,
    }),
    bleTiltInverted: s.boolAt('bleTiltInverted'),
  );

  /// Tilt (`ax` component) at which the output reaches ±1.
  final double tiltFullScaleG;

  /// Fraction of the scale around zero where tilt = 0 (output rescaled to ±1).
  final double tiltDeadZone;

  /// Time constant of the tilt low-pass filter; 0 = no filter.
  final int tiltFilterTimeConstantMs;

  /// Deviation `|‖a‖ − 1 g|` that, when strictly exceeded, is a Push impulse.
  final double pushThresholdG;

  /// Time after a Push during which further impulses are ignored.
  final int pushCooldownMs;

  /// Rate (tilt units per second) at which the virtual controller
  /// (keyboard/touch) moves tilt toward its target — also when returning to 0.
  final double virtualTiltRampPerSec;

  /// Silence from the phone gyroscope longer than this (strictly) means the
  /// device has no usable motion sensor — input falls back to virtual for
  /// the rest of the session (D-021).
  final int gyroSampleTimeoutMs;

  /// Accelerometer axis of the BLE controller that drives tilt (the device's
  /// own axes, before any mapping).
  final ImuAxis bleTiltAxis;

  /// Flips the sign of [bleTiltAxis], for a controller held the other way.
  final bool bleTiltInverted;

  /// A cooldown shorter than the Anti-Cheat minimum interval would let an
  /// honest player exceed `maxPushCadenceHz` and get flagged.
  void _checkAgainst(AntiCheatConfig antiCheat, JsonSection s) {
    s.requireThat(
      pushCooldownMs >= 1000 / antiCheat.maxPushCadenceHz,
      'pushCooldownMs',
      pushCooldownMs,
      '>= 1000 / antiCheat.maxPushCadenceHz',
    );
  }
}
