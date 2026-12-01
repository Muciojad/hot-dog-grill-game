part of 'game_config.dart';

/// Forge2D parameters of the sausage on the grill.
final class PhysicsConfig {
  const PhysicsConfig({
    required this.tiltForce,
    required this.wallRestitution,
    required this.sausageHalfWidthNorm,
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
  );

  final double tiltForce;
  final double wallRestitution;
  final double sausageHalfWidthNorm;
}
