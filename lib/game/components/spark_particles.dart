import 'dart:math' as math;
import 'dart:ui';

import '../../config/game_config.dart';
import '../juice/particle_pool.dart';
import '../juice/spark_motion.dart';

/// Colours of a hot spark from birth to death; drawn additively.
enum SparkTone {
  fire(
    core: Color(0xFFFFFBE6),
    hot: Color(0xFFFFC53D),
    cool: Color(0xFFFF4A12),
  ),
  gold(
    core: Color(0xFFFFFFFF),
    hot: Color(0xFFFFE07A),
    cool: Color(0xFFFFA000),
  );

  const SparkTone({required this.core, required this.hot, required this.cool});

  final Color core;
  final Color hot;
  final Color cool;
}

/// Procedural sparks (D-033): additive streaks with a white-hot core
/// following [SparkMotion], spawned into the [ParticlePool] (R-037).
final class SparkParticles {
  SparkParticles({required this._juice, required this._random});

  /// Speed decay per second; sparks travel about `speed / drag` metres.
  static const double drag = 4.5;

  /// The slowest spark flies at this share of the configured top speed.
  static const double _minSpeedShare = 0.45;

  /// Flashes fade in this share of the spark lifetime.
  static const double _flashLifeShare = 0.5;

  final JuiceConfig _juice;
  final math.Random _random;

  /// Up to [count] streaks from a box `±halfWidth × ±halfHeight` around
  /// ([x], [y]), fired sideways (left/right cones) or in all directions,
  /// the fastest at [topSpeedMps].
  void burst(
    ParticlePool pool, {
    required double x,
    required double y,
    required int count,
    required double halfWidth,
    required double halfHeight,
    required double topSpeedMps,
    required bool sideways,
    SparkTone tone = SparkTone.fire,
    int layer = 0,
  }) {
    for (var n = 0; n < count && pool.hasRoom(); n++) {
      final unit = _random.nextDouble();
      final angle = sideways
          ? SparkAim.sideways(
              right: _random.nextBool(),
              spread: _juice.sparkSideSpreadRad,
              unit: unit,
            )
          : SparkAim.anyDirection(unit);
      final speed =
          topSpeedMps *
          (_minSpeedShare + (1 - _minSpeedShare) * _random.nextDouble());
      pool.spawn(
        kind: ParticleKind.spark,
        x: x + _signed(halfWidth),
        y: y + _signed(halfHeight),
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        lifeSec: _juice.sparkLifetimeSec,
        size: _juice.sparkWidthM,
        drag: drag,
        style: tone.index,
        layer: layer,
      );
    }
  }

  /// One soft additive flash of [size] metres at ([x], [y]).
  void flash(
    ParticlePool pool, {
    required double x,
    required double y,
    required double size,
  }) {
    pool.spawn(
      kind: ParticleKind.flash,
      x: x,
      y: y,
      vx: 0,
      vy: 0,
      lifeSec: _juice.sparkLifetimeSec * _flashLifeShare,
      size: size,
    );
  }

  double _signed(double half) => (2 * _random.nextDouble() - 1) * half;
}
