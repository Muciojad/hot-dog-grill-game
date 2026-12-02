import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/particles.dart';

import '../../config/game_config.dart';
import '../juice/spark_motion.dart';

/// Colours of a hot spark from birth to death; drawn additively.
typedef SparkPalette = ({Color core, Color hot, Color cool});

/// Procedural sparks (D-033): additive streaks with a white-hot core, no
/// sprite. Each spark is one [ComputedParticle] following [SparkMotion].
final class SparkParticles {
  SparkParticles({required this._juice, required this._random});

  static const SparkPalette fire = (
    core: Color(0xFFFFFBE6),
    hot: Color(0xFFFFC53D),
    cool: Color(0xFFFF4A12),
  );
  static const SparkPalette gold = (
    core: Color(0xFFFFFFFF),
    hot: Color(0xFFFFE07A),
    cool: Color(0xFFFFA000),
  );

  /// Speed decay per second; sparks travel about `speed / drag` metres.
  static const double _drag = 4.5;

  /// The slowest spark flies at this share of the configured top speed.
  static const double _minSpeedShare = 0.45;

  /// Outer glow is this many times wider than the core.
  static const double _glowWidth = 3.2;

  final JuiceConfig _juice;
  final math.Random _random;

  /// [count] streaks from a box `±halfWidth × ±halfHeight`, fired sideways
  /// (left/right cones) or in all directions, the fastest at [topSpeedMps].
  Particle burst({
    required int count,
    required double halfWidth,
    required double halfHeight,
    required double topSpeedMps,
    required bool sideways,
    SparkPalette palette = fire,
  }) => Particle.generate(
    count: count,
    lifespan: _juice.sparkLifetimeSec,
    generator: (_) {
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
      return _streak(
        SparkMotion.launch(angle, speed, _drag),
        Offset(_signed(halfWidth), _signed(halfHeight)),
        palette,
      );
    },
  );

  /// One soft additive flash of [size] metres, gone in a fraction of the
  /// spark lifetime.
  Particle flash(double size) {
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..shader = _flashShader;
    return ComputedParticle(
      lifespan: _juice.sparkLifetimeSec * 0.5,
      renderer: (canvas, particle) {
        final t = particle.progress;
        final radius = size / 2 * (0.6 + 0.6 * t);
        paint.color = Color.from(
          alpha: 0.9 * (1 - t),
          red: 1,
          green: 1,
          blue: 1,
        );
        canvas
          ..save()
          ..scale(radius)
          ..drawCircle(Offset.zero, 1, paint)
          ..restore();
      },
    );
  }

  /// Unit-radius flash gradient, built once (alpha comes from the paint).
  static final Shader _flashShader = Gradient.radial(Offset.zero, 1, const [
    Color(0xFFFFD27A),
    Color(0x00FFD27A),
  ]);

  ComputedParticle _streak(SparkMotion m, Offset from, SparkPalette p) {
    final glow = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    final core = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    final life = _juice.sparkLifetimeSec;
    final width = _juice.sparkWidthM;
    return ComputedParticle(
      renderer: (canvas, particle) {
        final t = particle.progress;
        final sec = t * life;
        final (hx, hy) = m.offsetAt(sec);
        final (tx, ty) = m.tailAt(sec, _juice.sparkStreakSec);
        final head = from.translate(hx, hy);
        final tail = from.translate(tx, ty);
        final fade = 1 - t * t;
        final shrink = 1 - 0.6 * t;
        glow
          ..color = Color.lerp(p.hot, p.cool, t)!.withValues(alpha: 0.45 * fade)
          ..strokeWidth = width * _glowWidth * shrink;
        core
          ..color = Color.lerp(p.core, p.hot, t)!.withValues(alpha: fade)
          ..strokeWidth = width * shrink;
        canvas
          ..drawLine(tail, head, glow)
          ..drawLine(tail, head, core);
      },
    );
  }

  double _signed(double half) => (2 * _random.nextDouble() - 1) * half;
}
