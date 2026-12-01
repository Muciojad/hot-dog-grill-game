part of 'game_config.dart';

/// Parametry Forge2D parówki na ruszcie.
final class PhysicsConfig {
  const PhysicsConfig({
    required this.tiltForce,
    required this.wallRestitution,
    required this.sausageHalfWidthNorm,
  });

  factory PhysicsConfig._read(JsonSection s) => PhysicsConfig(
    tiltForce: s.doubleWhere('tiltForce', _positive, '> 0'),
    wallRestitution: s.doubleWhere('wallRestitution', _unit, 'in [0, 1]'),
    // 0.5 = parówka szeroka na cały ruszt, nie ma gdzie się turlać.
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
