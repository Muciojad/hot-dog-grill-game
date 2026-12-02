import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/particles.dart';

import '../../config/game_config.dart';

/// Look of the puff and flame effects; sizes in metres.
abstract final class VfxLook {
  static const Color steam = Color(0xB3FFFFFF);
  static const Color smoke = Color(0xE0201A18);

  static const double puffStartSize = 1.0;
  static const double puffEndSize = 2.6;
  static const double steamRiseMps = 1.6;
  static const double smokeRiseMps = 1.1;

  /// Flames lick upwards (screen up) and shrink as they cool.
  static const double flameRiseMps = 3.2;
  static const Color flameCore = Color(0xFFFFF2B0);
  static const Color flameMid = Color(0xFFFF9A1F);
  static const Color flameEdge = Color(0xFFE5340B);

  /// Flames reach a bit past the sausage ends.
  static const double flameSpreadShare = 1.6;

  /// Flare-Up sparks start from the hottest middle of the zone.
  static const double sparkZoneShare = 0.5;

  /// The burst star grows from this scale to full size.
  static const double starStartScale = 0.3;
}

/// Smoke/steam puffs from the white `smoke_puff` sprite, tinted (D-009),
/// and procedural flames on a burnt sausage.
final class VfxParticles {
  VfxParticles({
    required this._juice,
    required Image puff,
    required this._random,
  }) : _puff = Sprite(puff);

  final JuiceConfig _juice;
  final Sprite _puff;
  final math.Random _random;

  /// Rising puffs spread along a vertical segment of [halfHeight] around
  /// the emitter (the sausage is vertical).
  Particle puffs({
    required int count,
    required Color color,
    required double lifetimeSec,
    required double riseMps,
    required double halfHeight,
    double spreadMps = 0.4,
  }) => Particle.generate(
    count: count,
    lifespan: lifetimeSec,
    generator: (_) => AcceleratedParticle(
      position: Vector2(_signed(spreadMps), _signed(halfHeight)),
      speed: Vector2(_signed(spreadMps), -riseMps * (0.7 + 0.6 * _unit())),
      child: _fadingPuff(color),
    ),
  );

  /// Flame tongues along the sausage: additive radial blobs that rise,
  /// flicker sideways and cool from white-yellow to red.
  Particle flames({required int count, required double halfHeight}) =>
      Particle.generate(
        count: count,
        lifespan: _juice.burnFlameLifetimeSec,
        generator: (_) => AcceleratedParticle(
          position: Vector2(_signed(0.35), _signed(halfHeight)),
          speed: Vector2(
            _signed(0.8),
            -VfxLook.flameRiseMps * (0.6 + 0.8 * _unit()),
          ),
          child: _flame(),
        ),
      );

  /// One unit-radius gradient shared by every flame; per frame only the
  /// canvas scale and the paint alpha change (no shader churn on mobile).
  static final Shader _flameShader = Gradient.radial(
    Offset.zero,
    1,
    [
      VfxLook.flameCore,
      VfxLook.flameMid.withValues(alpha: 0.75),
      VfxLook.flameEdge.withValues(alpha: 0),
    ],
    const [0, 0.45, 1],
  );

  ComputedParticle _flame() {
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..shader = _flameShader;
    final size = _juice.burnFlameSizeM * (0.6 + 0.6 * _unit());
    final flicker = _unit() * 2 * math.pi;
    return ComputedParticle(
      renderer: (canvas, particle) {
        final t = particle.progress;
        final radius = size / 2 * (1 - 0.7 * t);
        final alpha = (1 - t) * (0.75 + 0.25 * math.sin(flicker + t * 20));
        paint.color = Color.from(alpha: alpha, red: 1, green: 1, blue: 1);
        // Taller than wide, like a tongue of fire.
        canvas
          ..save()
          ..scale(0.7 * radius, 1.25 * radius)
          ..drawCircle(Offset.zero, 1, paint)
          ..restore();
      },
    );
  }

  ComputedParticle _fadingPuff(Color color) {
    // Alpha goes through the paint colour, so the tint stays opaque.
    final paint = Paint()
      ..colorFilter = ColorFilter.mode(
        color.withValues(alpha: 1),
        BlendMode.modulate,
      );
    final baseAlpha = color.a;
    final size = Vector2.zero();
    final spin = _unit() * math.pi;
    return ComputedParticle(
      renderer: (canvas, particle) {
        final t = particle.progress;
        size.setAll(
          VfxLook.puffStartSize +
              (VfxLook.puffEndSize - VfxLook.puffStartSize) * t,
        );
        paint.color = Color.from(
          alpha: baseAlpha * (1 - t),
          red: 1,
          green: 1,
          blue: 1,
        );
        canvas
          ..save()
          ..rotate(spin + t);
        _puff.render(
          canvas,
          size: size,
          anchor: Anchor.center,
          overridePaint: paint,
        );
        canvas.restore();
      },
    );
  }

  double _unit() => _random.nextDouble();
  double _signed(double half) => (2 * _unit() - 1) * half;
}
