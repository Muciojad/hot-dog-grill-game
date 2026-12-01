part of 'game_config.dart';

/// Forge2D parameters of the sausage on the grill.
final class PhysicsConfig {
  const PhysicsConfig({
    required this.tiltForce,
    required this.wallRestitution,
    required this.sausageHalfWidthNorm,
    required this.grillWidthM,
    required this.maxFrameDtSec,
  });

  factory PhysicsConfig._read(JsonSection s) => PhysicsConfig(
    tiltForce: s.doubleWhere('tiltForce', _positive, '> 0'),
    wallRestitution: s.doubleWhere('wallRestitution', _unit, 'in [0, 1]'),
    // 0.5 = sausage spans the whole grill, no room to roll.
    sausageHalfWidthNorm: s.doubleWhere(
      'sausageHalfWidthNorm',
      (v) => v > 0 && v < 0.5,
      'in (0, 0.5)',
    ),
    grillWidthM: s.doubleWhere('grillWidthM', _positive, '> 0'),
    maxFrameDtSec: s.doubleWhere(
      'maxFrameDtSec',
      (v) => v > 0 && v <= _maxFrameDtLimitSec,
      'in (0, $_maxFrameDtLimitSec]',
    ),
  );

  // A longer frame step makes Forge2D tunnel and skips simulation phases (D-017).
  static const double _maxFrameDtLimitSec = 0.25;

  /// Acceleration (m/s²) at full tilt — the sausage body has a mass of 1 kg.
  final double tiltForce;
  final double wallRestitution;
  final double sausageHalfWidthNorm;

  /// Distance between the grill walls in Forge2D world units (metres).
  final double grillWidthM;

  /// Upper clamp of the frame `dt` fed to the simulation and physics (D-019).
  final double maxFrameDtSec;
}
